#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright 2021-2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0

set -exo pipefail

# tools/build.sh passes the work directory followed by common Pandoc options.
work_dir=${1:?Expected a working directory from tools/build.sh}
shift

# Check the internal links in the source Markdown using pdfTeX.
for file in ./main/acle.md ./morello/morello.md ./mve_intrinsics/mve.md ./neon_intrinsics/advsimd.md ./cmse/cmse.md; do
    echo "Checking $file..."
    filters=()
    if [[ $file == ./cmse/cmse.md ]]; then
        filters+=(--lua-filter=tools/cmse-pdf-figures.lua)
    fi

    pandoc "$@" --resource-path="$(dirname "$file")" \
        "${filters[@]}" "$file" --verbose -o "$work_dir/hyperref.pdf" 2>&1 | tee "$work_dir/hyperref.log"
    number_of_broken_refs=$(awk '
        index($0, "pdfTeX warning (dest): name") { count++ }
        END { print count + 0 }
    ' "$work_dir/hyperref.log")
    rm "$work_dir/hyperref.pdf" "$work_dir/hyperref.log"

    if [[ $number_of_broken_refs -gt 0 ]]; then
        echo "**** ERROR! There are $number_of_broken_refs unresolved internal references in $file."
        exit 1
    fi
done
