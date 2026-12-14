<!-- SPDX-FileCopyrightText: Copyright 2026 Arm Limited and/or its affiliates <open-source-office@arm.com> -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
<!-- Maintainer runbook for the shared PDF and Jekyll image. -->
# ACLE toolchain image

`ghcr.io/arm-software/acle-build:latest` is the published toolchain image.
It uses Ubuntu 26.04 and the versions of Jekyll and `markdown-link-check`
locked in `tools/docker/Gemfile.lock` and `tools/docker/package-lock.json`.
Dependabot checks weekly for updates to Ruby and npm dependencies and GitHub
Actions. Merging a lockfile update triggers an image rebuild.

## Publish

- **Updates:** Rebuilds run on Mondays and on toolchain merges. Run the
  workflow manually for urgent updates. Both platforms must build the site
  and PDFs, resolve PDF links, and pass the security gate.
- **Base image changes:** Before merging a base image update, build the same
  ACLE revision with both images and review the PDF layout. CI checks that
  PDFs build and links resolve, but does not compare layout.

## When the daily scan fails

Open **Scan the approved image on both platforms** in the failed run. Look
for the package name and fixed version. If the log says the scan could not
complete, choose **Re-run failed jobs**.

- **Ubuntu fix available:** In [Actions](https://github.com/ARM-software/acle/actions),
  open **Build ACLE toolchain image** and select **Run workflow** on **main**.
  Don't wait for Monday.
- **Ruby gem or npm package fix available:** Merge the relevant Dependabot PR
  or open a PR updating the affected dependency in the corresponding lockfile.
- **No fix listed:** Don't rebuild just for this finding. Open or update one
  issue with the CVE, affected package, and link to the scan run.
