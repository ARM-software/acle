# SPDX-FileCopyrightText: Copyright 2021-2026 Arm Limited and/or its affiliates <open-source-office@arm.com>
# SPDX-License-Identifier: Apache-2.0
# syntax=docker/dockerfile:1

# We use an Ubuntu Long Term Support (LTS) release to limit major updates
# in the tools used to build the specification to avoid changes in the
# appearance of the PDFs.
ARG UBUNTU_BASE=ubuntu:26.04

FROM ${UBUNTU_BASE} AS gems
RUN apt-get update \
    && DEBIAN_FRONTEND="noninteractive" \
	apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    libffi-dev \
    libgmp-dev \
    libssl-dev \
    libyaml-dev \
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

FROM ${UBUNTU_BASE}
# The option --no-install-recommends is used to prevent apt from
# installing the texlive-*-doc packages.
RUN apt-get update \
    && DEBIAN_FRONTEND="noninteractive" \
	apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    libffi8 \
    librsvg2-bin \
    libstdc++6 \
    lmodern \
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
    && rm -rf /var/lib/apt/lists/*

ENV BUNDLE_GEMFILE=/opt/acle/Gemfile \
    BUNDLE_PATH=/opt/acle/bundle \
    BUNDLE_FROZEN=true
COPY --from=gems /opt/acle /opt/acle
COPY entrypoint.sh /entrypoint.sh

WORKDIR /src
USER ubuntu
CMD ["bash"]
