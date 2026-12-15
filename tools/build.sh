#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright 2021-2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

usage() {
    cat <<'EOF'
Usage:
  tools/build.sh pdfs [--finalversion]  Check and build all five PDFs
  tools/build.sh site [--finalversion]  Build the website
  tools/build.sh serve [--finalversion] Build and serve the website on port 4000
  tools/build.sh links [FILE ...]       Check tracked Markdown or the given files
  tools/build.sh ci                    Run all pull request checks
EOF
}

prepare_build() {
    finalversion=false
    if [[ ${1:-} == --finalversion ]]; then
        finalversion=true
        shift
    fi
    if (( $# != 0 )); then
        usage >&2
        exit 2
    fi

    local status
    commit_hash=$(git rev-parse HEAD)
    status=$(git status --porcelain)
    cleanrepo=false
    if [[ -z $status ]]; then
        cleanrepo=true
    fi

    mkdir -p build/tmp
    work_dir=$(mktemp -d "build/tmp/$command.XXXXXX")
    trap 'rm -rf -- "$work_dir"' EXIT
}

build_pdfs() {
    local logo="$work_dir/Arm-logo-blue-RGB.pdf"
    local pdf_args=(--template=tools/acle_template.tex --top-level-division=chapter
                    -V "logo-path=$logo" -V "commithash=$commit_hash")
    if [[ $finalversion == true ]]; then
        pdf_args+=(-V finalversion)
    fi
    if [[ $cleanrepo == true ]]; then
        pdf_args+=(-V cleanrepo)
    fi

    export TMPDIR="$PWD/$work_dir"
    rsvg-convert --format=pdf --output="$logo" Arm_logo_blue_RGB.svg
    ./tools/hyperref-check.sh "$work_dir" "${pdf_args[@]}"
    ./tools/generate-intrinsics-specs.sh "$work_dir"
    ./tools/generate-pdfs.sh "$work_dir" "${pdf_args[@]}"

    mkdir -p build/pdfs
    mv -- "$work_dir/"{acle,advsimd,cmse,morello,mve}.pdf build/pdfs/
}

build_site() {
    local mode=$1
    local options=()
    if [[ $mode == serve ]]; then
        options=(--host 0.0.0.0 --port 4000)
    fi

    cat > "$work_dir/version.yml" <<EOF
commithash: "$commit_hash"
finalversion: $finalversion
cleanrepo: $cleanrepo
sass:
  cache_location: "$work_dir/sass"
EOF

    bundle exec ruby -r "$PWD/tools/jekyll-page-timing.rb" -S jekyll "$mode" \
        --config "_config.yml,$work_dir/version.yml" --destination build/site "${options[@]}"
}

check_links() {
    mkdir -p build/tmp
    export TMPDIR="$PWD/build/tmp"

    if (( $# == 0 )); then
        # The index still lists files deleted locally until the deletion is staged.
        git ls-files -z -- '*.md' |
            while IFS= read -r -d '' file; do
                if [[ -f $file ]]; then
                    printf '%s\0' "$file"
                fi
            done | xargs -0 -r -n 1 python3 .github/scripts/check_links.py
        return
    fi

    local file status=0
    for file; do
        if [[ $file != /* ]]; then
            file="$invocation_dir/$file"
        fi
        python3 .github/scripts/check_links.py "$file" || status=1
    done
    return "$status"
}

invocation_dir=$PWD
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

command=${1:-}
if (( $# )); then
    shift
fi

case $command in
    pdfs)
        prepare_build "$@"
        build_pdfs
        ;;
    site)
        prepare_build "$@"
        build_site build
        ;;
    serve)
        prepare_build "$@"
        build_site serve
        ;;
    links)
        check_links "$@"
        ;;
    ci)
        if (( $# != 0 )); then
            usage >&2
            exit 2
        fi
        status=0
        ./tools/build.sh pdfs --finalversion || status=1
        ./tools/build.sh site || status=1
        ./tools/build.sh links || status=1
        exit "$status"
        ;;
    -h|--help)
        usage
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac
