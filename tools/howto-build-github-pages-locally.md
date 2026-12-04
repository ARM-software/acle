<!-- SPDX-FileCopyrightText: Copyright 2023 Arm Limited and/or its affiliates <open-source-office@arm.com> -->
<!-- CC-BY-SA-4.0 AND Apache-Patent-License -->
<!-- See LICENSE.md file for details -->

# How to build GitHub Pages locally

This document describes one process to build the GitHub page locally.

## Script

The script `build-github-pages.sh` contained in this same directory automates
this process.

## Prerequisites

 - Docker.
 - Make.

Note: it has only been tested on Linux.

## Guide

 1. Clone [GitHub Pages Ruby Gem](https://github.com/github/pages-gem).
 2. Follow the first step on their
   [page](https://github.com/github/pages-gem#docker) to build the Docker
   image:
     - `make image`.
 3. Follow the second step on their
   [page](https://github.com/github/pages-gem#docker) to build the pages with
   Jekyll and run a web server:
     - `SITE=PATH_TO_ACLE_DIRECTORY make server`.
 4. On the terminal output, the IP and port of the web server will be shown.
   Just open it in a browser.

Incremental builds can be done by starting at step 3.
