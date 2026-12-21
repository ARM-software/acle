#!/usr/bin/env bash
set -e

# SPDX-FileCopyrightText: Copyright 2021 Arm Limited and/or its affiliates <open-source-office@arm.com>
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
work_dir=${1:?Expected a working directory from tools/build.sh}

function check_changes() {
# Check if the new file created from the db is different from the one
# stored in the specs folder. This is needed to make sure that changes
# to the intrinsic_db are reflected in the md of the specs in the
# same submission.
    if ! diff "$1" "$2"; then
	echo "**** WARNING! Please check your changes in the specs."
	exit 1
    fi
}

# Function that invokes the script to generate the md out of the db
# of the specs.
function generate_specs() {
    ./tools/gen-intrinsics-specs.py --intrinsic-defs "$1" \
			    --classification "$2" \
			    --template "$3" --outfile "$4" \
			    --workflow "$5"
}

start_section 'Check AdvSIMD and MVE Markdown against the intrinsic databases'
generate_specs ./tools/intrinsic_db/advsimd.csv \
		   ./tools/intrinsic_db/advsimd_classification.csv \
		   ./neon_intrinsics/advsimd.template.md \
		   "$work_dir/advsimd.new.md" \
		   markdown

generate_specs ./tools/intrinsic_db/mve.csv \
		   ./tools/intrinsic_db/mve_classification.csv \
		   ./mve_intrinsics/mve.template.md \
		   "$work_dir/mve.new.md" \
		   markdown

# Check changes
check_changes "$work_dir/advsimd.new.md" ./neon_intrinsics/advsimd.md
check_changes "$work_dir/mve.new.md" ./mve_intrinsics/mve.md

start_section 'Generate AdvSIMD and MVE Markdown for PDF rendering'
generate_specs ./tools/intrinsic_db/mve.csv \
       ./tools/intrinsic_db/mve_classification.csv \
       ./mve_intrinsics/mve.template.md \
       "$work_dir/mve.for-pdf.md" \
       pdf

generate_specs ./tools/intrinsic_db/advsimd.csv \
       ./tools/intrinsic_db/advsimd_classification.csv \
       ./neon_intrinsics/advsimd.template.md \
       "$work_dir/advsimd.for-pdf.md" \
       pdf
