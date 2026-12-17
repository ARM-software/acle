# SPDX-FileCopyrightText: Copyright 2021-2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0
# syntax=docker/dockerfile:1

# We use an Ubuntu Long Term Support (LTS) release to limit major updates
# in the tools used to build the specification to avoid changes in the
# appearance of the PDFs.
ARG UBUNTU_BASE=ubuntu:26.04

FROM ${UBUNTU_BASE} AS dependencies
RUN apt-get update \
    && DEBIAN_FRONTEND="noninteractive" \
	apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    libffi-dev \
    libgmp-dev \
    libssl-dev \
    libyaml-dev \
    npm \
    ruby \
    ruby-bundler \
    ruby-dev \
    && rm -rf /var/lib/apt/lists/*

ENV BUNDLE_GEMFILE=/opt/acle/Gemfile \
    BUNDLE_PATH=/opt/acle/bundle \
    BUNDLE_FROZEN=true
COPY Gemfile Gemfile.lock /opt/acle/
RUN sed -i '/^#/d' /opt/acle/Gemfile.lock \
    && bundle install \
    && bundle clean --force

COPY package.json package-lock.json /opt/acle/link-check/
RUN npm --prefix /opt/acle/link-check ci --ignore-scripts --no-audit --no-fund

FROM ${UBUNTU_BASE}
ARG APT_MIRROR
# Prefer the runner's mirror for the TeX Live download, with the Ubuntu archive as a fallback.
# Skip recommended packages to avoid installing the TeX Live documentation.
# Prune unused font files from texlive-fonts-extra while keeping Lato,
# Inconsolata, and the encodings and maps. Drop unused LaTeX bundles and keep
# pdflatex.fmt as the only prebuilt format. Rebuild the TeX and fontconfig indexes.
# Pruning in the apt installation layer keeps the deleted files out of the image.
# Upgrade packages already present in the base image too, so security fixes are included
# in the final build.
# Ubuntu bundles Pebble outside apt, so upgrades cannot patch its embedded Go
# runtime. The build tools run directly and need no service manager so we remove it.

RUN if [ -n "$APT_MIRROR" ]; then \
        printf '%s\tpriority:1\nhttp://archive.ubuntu.com/ubuntu/\tpriority:2\n' "$APT_MIRROR" > /tmp/acle-mirrors.txt \
        && sed 's|http://archive\.ubuntu\.com/ubuntu/|mirror+file:/tmp/acle-mirrors.txt|' \
            /etc/apt/sources.list.d/ubuntu.sources > /tmp/acle-ubuntu.sources \
        && printf '%s\n' 'Dir::Etc::sourcelist "/tmp/acle-ubuntu.sources";' 'Dir::Etc::sourceparts "-";' \
            'Acquire::http::Timeout "30";' 'Acquire::Retries "1";' > /tmp/acle-apt.conf \
        && export APT_CONFIG=/tmp/acle-apt.conf; \
    fi \
    && apt-get update \
    && DEBIAN_FRONTEND="noninteractive" apt-get upgrade -y \
    && DEBIAN_FRONTEND="noninteractive" \
	apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    libffi8 \
    librsvg2-bin \
    libstdc++6 \
    lmodern \
    nodejs \
    openssh-client \
    pandoc \
    python3 \
    python3-packaging \
    python3-tabulate \
    ruby \
    ruby-bundler \
    texlive-fonts-extra \
    texlive-fonts-recommended \
    texlive-latex-base \
    texlive-latex-extra \
    && dpkg-query -L texlive-fonts-extra > /tmp/acle-extra-font-files \
    && while IFS= read -r font_file; do \
        case "$font_file" in \
            */lato/*|*/inconsolata/*|*/fonts/enc/*|*/fonts/map/*) ;; \
            /usr/share/texlive/texmf-dist/fonts/*) \
                if [ -f "$font_file" ] || [ -L "$font_file" ]; then \
                    printf '%s\000' "$font_file"; \
                fi ;; \
        esac; \
    done < /tmp/acle-extra-font-files | xargs -0r rm -f -- \
    && rm -f /tmp/acle-extra-font-files \
    && latex_dir="$(kpsewhich -var-value=TEXMFDIST)/tex/latex" \
    && for bundle in circuitikz customenvs hwemoji openmoji tablericons twemojis utfsym vscodeicons worldflags; do \
        rm -rf -- "$latex_dir/$bundle" || exit 1; \
    done \
    && format_dir="$(kpsewhich -var-value=TEXMFSYSVAR)/web2c" \
    && pdflatex_format=$(kpsewhich -engine=pdftex -format=fmt pdflatex.fmt) \
    && test -f "$pdflatex_format" \
    && find "$format_dir" -type f -name '*.fmt' ! -samefile "$pdflatex_format" -delete \
    && mktexlsr \
    && updmap-sys --force \
    && fc-cache -f \
    && rm -rf /var/lib/apt/lists/* \
    && rm -f /tmp/acle-mirrors.txt /tmp/acle-ubuntu.sources /tmp/acle-apt.conf \
    && rm -f /usr/bin/pebble

ENV BUNDLE_GEMFILE=/opt/acle/Gemfile \
    BUNDLE_PATH=/opt/acle/bundle \
    BUNDLE_FROZEN=true \
    PATH=/opt/acle/link-check/node_modules/.bin:$PATH
COPY --from=dependencies /opt/acle /opt/acle

WORKDIR /src
USER ubuntu
CMD ["bash"]
