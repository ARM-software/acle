#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright 2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0
# Scan an image; with --gate, reject fixable High or Critical findings.

set -euo pipefail

# Choose whether findings should block publishing.
gate=false
if [[ $1 == --gate ]]; then
    gate=true
    shift
fi

report=$1
shift

# Pin the scanner image by digest; its vulnerability database updates independently.
scanner=ghcr.io/aquasecurity/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb

# Mount the candidate archive for a local scan.
mounts=()
if [[ $1 == --input ]]; then
    mounts+=(-v "$(realpath "$2"):/candidate.tar:ro")
    shift 2
    set -- --input /candidate.tar "$@"
fi

# Run Trivy and save the High and Critical findings as JSON.
docker run --rm "${mounts[@]}" "$scanner" image \
    --scanners vuln --severity HIGH,CRITICAL --exit-on-eol 1 --no-progress \
    --format json "$@" > "$report" || exit 1

# Fail if the scan did not cover both Ubuntu packages and Ruby gems.
jq -e '.Metadata.OS.Family == "ubuntu" and any(.Results[]?; .Type == "gemspec")' \
    "$report" >/dev/null || {
    echo "Scan did not identify both Ubuntu packages and installed Ruby gems." >&2
    exit 1
}

# Print the affected packages and fixed versions in the CI log.
jq -r '.Results[]? | .Target as $target | .Vulnerabilities[]? |
    [$target, .Severity, .VulnerabilityID, .PkgName, .InstalledVersion, (.FixedVersion // "no fix listed")] |
    @tsv' "$report" || exit 1

# In gate mode, fail only on findings with an available fix.
if [[ $gate == true ]] &&
   ! jq -e 'all(.Results[]?.Vulnerabilities[]?; (.FixedVersion // "") == "")' "$report" >/dev/null; then
    echo "Candidate has fixable High or Critical vulnerabilities. See $report." >&2
    exit 1
fi
