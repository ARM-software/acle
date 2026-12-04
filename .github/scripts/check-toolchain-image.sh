#!/usr/bin/env bash
# Build, test, and scan one native image. Push it only from upstream main.
# SPDX-FileCopyrightText: Copyright 2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

# Prepare the report directory and keep the registry token out of child processes.
report=$RUNNER_TEMP/toolchain-report
candidate=acle-toolchain
mkdir -p "$report"
publish_token=${GH_TOKEN:-}
unset GH_TOKEN

# Pin the Ubuntu base for this build and build the candidate image.
base=$(sed -n 's/^ARG UBUNTU_BASE=//p' tools/docker/Dockerfile)
digest=$(docker buildx imagetools inspect "$base" | awk '/^Digest:/ {print $2}')
[[ $digest =~ ^sha256:[0-9a-f]{64}$ ]]
base="$base@$digest"
echo "Ubuntu base: $base" >> "$GITHUB_STEP_SUMMARY"
# Use the runner's preferred Ubuntu mirror when it has one.
apt_mirror=$(awk '$2 == "priority:1" { print $1; exit }' /etc/apt/apt-mirrors.txt 2>/dev/null || true)
docker build --pull --no-cache --build-arg "UBUNTU_BASE=$base" -t "$candidate" \
    --build-arg "APT_MIRROR=$apt_mirror" \
    --label "org.opencontainers.image.source=https://github.com/$GITHUB_REPOSITORY" \
    --label "org.opencontainers.image.revision=$GITHUB_SHA" tools/docker

# Scan the candidate before running it.
docker save -o "$RUNNER_TEMP/candidate.tar" "$candidate"
bash .github/scripts/scan-toolchain.sh --gate "$report/scan.json" --input "$RUNNER_TEMP/candidate.tar"
rm "$RUNNER_TEMP/candidate.tar"

# Build the website and check that both entry pages exist.
# Run builds as the runner user to avoid root-owned output files.
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/src" -w /src \
    "$candidate" bundle exec jekyll build
test -s _site/index.html
test -s _site/main/acle.html

# Generate PDFs and check their internal links.
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/src" -w /src \
    --entrypoint /entrypoint.sh "$candidate" --finalversion --commithash "$GITHUB_SHA" --cleanrepo \
    > "$RUNNER_TEMP/pdfs.log" 2>&1 || { tail -n 100 "$RUNNER_TEMP/pdfs.log"; exit 1; }

# Only the upstream publishing jobs have a registry token.
if [[ -n $publish_token ]]; then
    printf '%s' "$publish_token" | docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
    tag="$IMAGE:candidate-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT-${RUNNER_ARCH,,}"
    docker tag "$candidate" "$tag"
    docker push "$tag"
    digest=$(docker buildx imagetools inspect "$tag" | awk '/^Digest:/ {print $2}')
    [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]]
    echo "digest=$digest" >> "$GITHUB_OUTPUT"
fi
