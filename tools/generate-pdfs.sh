#!/usr/bin/env bash
set -euo pipefail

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

source ./tools/build-sections.sh

# tools/build.sh passes the work directory followed by common Pandoc options.
work_dir=${1:?Expected a working directory from tools/build.sh}
shift
pandoc_args=("$@")
mkdir -p build/tex

generate_pdf_from_md() {
    local input=$1 spec=$2
    shift 2
    export ACLE_TEX_SOURCE="$PWD/build/tex/$spec.tex"
    export ACLE_TEX_LOG="$PWD/$work_dir/$spec.log"
    local intrinsics_geometry='\\newgeometry{landscape,top=3.7cm,bottom=2.7cm,left=1cm,right=1cm,headsep=1.5cm,footskip=.5cm}'

    start_section "Build $spec.pdf and check internal links"
    # Strip the Jekyll table of contents and set the landscape intrinsic tables.
    sed -u ':a;N;$!ba;s/\*\sTOC\n{*{:toc}}*//' "$input" | \
        sed -u "s/<!--latex_geometry_conf-->/$intrinsics_geometry/" | \
        pandoc "${pandoc_args[@]}" --pdf-engine="$PWD/tools/pandoc/pdflatex" \
            --resource-path="$(dirname "$input")" -o "$work_dir/$spec.pdf" "$@"

    # pdfTeX reports missing destinations as warnings even when it writes a PDF.
    awk -v source="$spec.pdf" '
        /Warning:|warning / { print source ": " $0 }
        index($0, "pdfTeX warning (dest): name") {
            broken = 1
        }
        END { if (broken) exit 1 }
    ' "$ACLE_TEX_LOG" >&2
}

generate_pdf_from_md ./cmse/cmse.md cmse --lua-filter=tools/cmse-pdf-figures.lua
generate_pdf_from_md ./morello/morello.md morello
generate_pdf_from_md ./main/acle.md acle
generate_pdf_from_md "$work_dir/mve.for-pdf.md" mve
generate_pdf_from_md "$work_dir/advsimd.for-pdf.md" advsimd
