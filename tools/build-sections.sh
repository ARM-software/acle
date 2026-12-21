#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright 2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0

# Source in a build script to time each section, including the last one on failure.
section_name=
section_start=0

finish_section() {
    if [[ -n $section_name ]]; then
        if [[ ${GITHUB_ACTIONS:-} == true ]]; then
            printf '::endgroup::\n'
        fi
        printf '%s took %ds\n' "$section_name" "$((SECONDS - section_start))"
    fi
}

start_section() {
    finish_section
    section_name=$1
    section_start=$SECONDS
    if [[ ${GITHUB_ACTIONS:-} == true ]]; then
        printf '::group::%s\n' "$section_name"
    else
        printf '%s\n' "$section_name"
    fi
}

trap finish_section EXIT
