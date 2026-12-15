#!/usr/bin/env bash
set -exo pipefail

# SPDX-FileCopyrightText: Copyright 2021-2022, 2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# tools/build.sh passes the work directory followed by common Pandoc options.
work_dir=${1:?Expected a working directory from tools/build.sh}
shift
pandoc_args=("$@")

generate_pdf_from_md() {
    local input=$1 output=$2
    shift 2
    local intrinsics_geometry='\\newgeometry{landscape,top=3.7cm,bottom=2.7cm,left=1cm,right=1cm,headsep=1.5cm,footskip=.5cm}'

    # Strip the Jekyll table of contents and set the landscape intrinsic tables.
    sed -u ':a;N;$!ba;s/\*\sTOC\n{*{:toc}}*//' "$input" | \
        sed -u "s/<!--latex_geometry_conf-->/$intrinsics_geometry/" | \
        pandoc "${pandoc_args[@]}" --verbose \
            --resource-path="$(dirname "$input")" -o "$output" "$@" 2>&1 | tee "$work_dir/pandoc.log"

    # pdfTeX reports missing destinations as warnings even when it writes a PDF.
    awk -v source="$input" '
        index($0, "pdfTeX warning (dest): name") {
            print source ": " $0
            broken = 1
        }
        END { if (broken) exit 1 }
    ' "$work_dir/pandoc.log" >&2
}

generate_pdf_from_md ./cmse/cmse.md "$work_dir/cmse.pdf" --lua-filter=tools/cmse-pdf-figures.lua
generate_pdf_from_md ./morello/morello.md "$work_dir/morello.pdf"
generate_pdf_from_md ./main/acle.md "$work_dir/acle.pdf"
generate_pdf_from_md "$work_dir/mve.for-pdf.md" "$work_dir/mve.pdf"
generate_pdf_from_md "$work_dir/advsimd.for-pdf.md" "$work_dir/advsimd.pdf"
