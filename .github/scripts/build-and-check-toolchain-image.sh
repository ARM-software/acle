#!/usr/bin/env bash
# Build, scan, and test one native image. Push it only from upstream main.
# SPDX-FileCopyrightText: Copyright 2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

section_name=
section_start=0

finish_section() {
    if [[ -n $section_name ]]; then
        printf '::endgroup::\n'
        printf '%s took %ds\n' "$section_name" "$((SECONDS - section_start))"
    fi
}

start_section() {
    finish_section
    section_name=$1
    section_start=$SECONDS
    printf '::group::%s\n' "$section_name"
}

trap finish_section EXIT

# Prepare the report directory and keep the registry token out of child processes.
report=$RUNNER_TEMP/toolchain-report
candidate=acle-toolchain
mkdir -p "$report"
publish_token=${GH_TOKEN:-}
unset GH_TOKEN

start_section 'Resolve the Ubuntu base image'
base=$(sed -n 's/^ARG UBUNTU_BASE=//p' tools/docker/Dockerfile)
digest=$(docker buildx imagetools inspect "$base" | awk '/^Digest:/ {print $2}')
[[ $digest =~ ^sha256:[0-9a-f]{64}$ ]]
base="$base@$digest"
printf 'Ubuntu base: %s\n' "$base" | tee -a "$GITHUB_STEP_SUMMARY"

start_section 'Build the candidate image'
# Use the runner's preferred Ubuntu mirror when it has one.
apt_mirror=$(awk '$2 == "priority:1" { print $1; exit }' /etc/apt/apt-mirrors.txt 2>/dev/null || true)
docker build --pull --no-cache --build-arg "UBUNTU_BASE=$base" -t "$candidate" \
    --build-arg "APT_MIRROR=$apt_mirror" \
    --label "org.opencontainers.image.source=https://github.com/$GITHUB_REPOSITORY" \
    --label "org.opencontainers.image.revision=$GITHUB_SHA" tools/docker

start_section 'Scan the candidate image'
docker save -o "$RUNNER_TEMP/candidate.tar" "$candidate"
bash .github/scripts/scan-toolchain.sh --gate "$report/scan.json" --input "$RUNNER_TEMP/candidate.tar"
rm "$RUNNER_TEMP/candidate.tar"

# Run builds as the runner user to avoid root-owned output files.
run_build() {
    docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/src" -w /src \
        "$candidate" ./tools/build.sh "$@"
}

start_section 'Build and check the website'
run_build site
test -s build/site/index.html
test -s build/site/main/acle.html

start_section 'Check a local Markdown link'
# Exercise the JUnit reporter and Python wrapper without contacting external sites.
printf '[License](../LICENSE.md)\n' > build/check-links.md
run_build links build/check-links.md

start_section 'Build the PDFs and check their links'
run_build pdfs --finalversion \
    > "$RUNNER_TEMP/pdfs.log" 2>&1 || { tail -n 100 "$RUNNER_TEMP/pdfs.log"; exit 1; }

# Only the upstream publishing jobs have a registry token.
if [[ -n $publish_token ]]; then
    start_section 'Push the candidate image'
    printf '%s' "$publish_token" | docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
    tag="$IMAGE:candidate-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT-${RUNNER_ARCH,,}"
    docker tag "$candidate" "$tag"
    docker push "$tag"
    digest=$(docker buildx imagetools inspect "$tag" | awk '/^Digest:/ {print $2}')
    [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]]
    echo "digest=$digest" >> "$GITHUB_OUTPUT"
fi
