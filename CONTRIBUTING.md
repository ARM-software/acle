---
layout: default
title: Contribution Guidelines
---
<!-- SPDX-FileCopyrightText: Copyright 2021-2026 Arm Limited and/or its affiliates <open-source-office@arm.com> -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
<!-- See LICENSE.md file for details -->

# Thank you for considering contributing!

Contributions are always welcome. We accept bug fixes, proposals and new ideas,
or simply editorial improvements.

By submitting a pull request you are implicitly adhering to the
contribution agreement below.

## Bugs

You can report a bug by creating an
[issue](https://github.com/ARM-software/acle/issues). You can also fix
it yourself with a [pull
request](https://github.com/ARM-software/acle/pulls).

## Proposals for new content

We are open to any proposal, including the introduction of new sets of
intrinsics.

To add new intrinsics or preprocessor macros, Arm recommends that you
present them in a [pull
request](https://github.com/ARM-software/acle/pulls), along with the
following details:

1. A rationale in support of these intrinsics or macros.
2. A design document to keep track of the reasoning that made the
   proposal reach its current state.

Please note that this extra information is not a requirement for
submitting new content. Contributors are trusted to use their judgment
to decide whether or not the proposal needs this information. Arm
recommends that you add this information so that it is easier for new
ideas to be discussed and possibly accepted, especially for changes of
great impact.

## Editorial improvements

The dev container uses the same toolchain image and build script as CI. In VS
Code, install the Dev Containers extension, open this repository, and select
**Dev Containers: Reopen in Container** from the Command Palette.

When the published toolchain is updated, run
`docker pull ghcr.io/arm-software/acle-build:latest` on the host, then select
**Dev Containers: Rebuild Container** before comparing results with a new CI run.

Run these commands from the repository root.

| Command | Result |
| --- | --- |
| `./tools/build.sh ci` | Run the PDF, website, and Markdown link checks with the same options as pull request CI. |
| `./tools/build.sh pdfs` | Check the sources and write the PDFs to `build/pdfs/` and expanded LaTeX to `build/tex/`. |
| `./tools/build.sh site` | Build the website in `build/site/`. |
| `./tools/build.sh serve` | Build the website and preview it at `http://localhost:4000/acle/`. |
| `./tools/build.sh links` | Check links in tracked Markdown files. |
| `./tools/build.sh links path/to/file.md` | Check specific Markdown files, including new files you have yet to add to Git. |

The PDF and site commands produce development versions by default. Pass
`--finalversion` to use the release version label. Temporary build files are
created under `build/tmp/`, and Git ignores the entire `build/` directory.

## Build process improvements

### Run pull request jobs locally

Run [act](https://nektosact.com/installation/) from the repository root on
the host with Docker Engine running. If you use [rootless Podman](#rootless-podman),
start its API service first.

```sh
act pull_request -W .github/workflows/ci.yml --list
act pull_request -W .github/workflows/ci.yml -j build-github-pages \
    --container-daemon-socket - --container-options-policy allow
act pull_request -W .github/workflows/ci.yml -j markdown-link-check \
    --container-daemon-socket - --container-options-policy allow
```

These options keep the engine socket outside the job containers and let CI
set the container user.

### PDF artifacts

For the PDF job, select `-j build-pdfs` and add
`--artifact-server-path "$PWD/build/act-artifacts"` to enable local artifact
upload. With `act` 0.2.99 the PDFs build and are renamed, then
`actions/upload-artifact@v7` fails because the local server rejects its
`mime_type` field. To generate PDFs for local inspection, run
`./tools/build.sh pdfs --finalversion` in the dev container.

### Rootless Podman

With rootless Podman, start the API service in one terminal with
`podman system service --time=0 "unix://$XDG_RUNTIME_DIR/acle-act.sock"`.
In the terminal running `act`, set
`export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/acle-act.sock"`.

### Test a toolchain change

Follow the [local image instructions](tools/toolchain-image.md#test-a-local-image)
to run a job against your own image. The candidate image and scheduled scan
workflows require Docker Buildx.

# Continuous integration

Pull request CI runs the PDF build, website build, and Markdown link check in
separate jobs. Download the `pdfs` and `tex` artifacts from the workflow run
in the Actions tab. If PDF compilation fails, the `tex` artifact contains
the LaTeX sources generated up to that point.

Maintainers can find the toolchain publication and security procedures in the
[toolchain image runbook](tools/toolchain-image.md).

# Branches and pull requests

Use branch `main` for bug fixes, proposals, extensions, and other development
work. Submit all pull requests against `main`.

It is good practice to track changes. In section `Changelog for year 20xx`,
please list any changes that you have made to the document. As an example, see
[this PR](https://github.com/ARM-software/acle/pull/443/changes).

# Contribution agreement

Contributions to this project are licensed under an inbound=outbound
model such that any such contributions are licensed by the contributor
under the same terms as those in the [LICENSE](LICENSE.md) file.

We _do not_ require copyright assignment. The original contributor
will retain the copyright.
