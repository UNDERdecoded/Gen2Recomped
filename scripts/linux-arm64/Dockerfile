# Build environment for the aarch64 Linux AppImage.
#
# Debian bullseye on purpose: it ships glibc 2.31, the oldest runtime we
# promise to support. Everything linked here therefore runs on bullseye and
# every later distro (glibc is backward compatible, not forward), which is
# what makes the resulting AppImage portable across Raspberry Pi OS, Armbian,
# Ubuntu 20.04+, and the aarch64 handheld distros.
#
# This image is arch-native: build it on an aarch64 host (Raspberry Pi 5,
# ubuntu-24.04-arm runner, Apple Silicon Docker) — no qemu emulation.
FROM debian:bullseye

ENV DEBIAN_FRONTEND=noninteractive

# build-essential/autoconf: LÖVE 11.5's linux-src tarball is autotools.
# squashfs-tools: packs the AppDir into the AppImage payload.
#
# Note what is deliberately ABSENT: libsdl2-dev, libtheora-dev and
# libopenal-dev. All three are built from source instead (see common.sh for
# why), and having Debian's copies installed would let pkg-config hand LÖVE's
# configure the system ones and silently undo it.
#
# The remaining lib*-dev set is LÖVE's optional-module surface. A missing one
# does not fail configure, it silently drops a module (love.sound decoders,
# love.font, love.video), so they are pinned here deliberately and asserted
# after the build.
#
# The X11/Wayland/audio -dev packages are here for SDL2's *build*, not for
# runtime linkage: SDL detects each backend at compile time and then dlopens
# it, so these headers decide which backends exist at all while adding no
# DT_NEEDED entry to the shipped library.
# Bullseye is past its end-of-life date, so the Release files it serves now
# carry an expired Valid-Until stamp. apt treats that as fatal rather than as
# a warning -- `apt-get update` leaves the package lists empty and the install
# below dies with exit 100 -- which is what broke this image on a date, with
# no change on our side. Acquire::Check-Valid-Until=false is the standard
# workaround for a pinned EOL base: it waives only the freshness deadline,
# and the GPG signature on every Release file is still verified.
#
# Bullseye retired in September 2026.  deb.debian.org still serves its package
# lists, but the files they name are being deleted (98 of the 300 this image
# needs answered 404 on 2026-12-30), so `update` succeeded and `install` died.
# archive.debian.org keeps retired suites for good and has every one of them,
# so the image installs from there and nowhere else.  bullseye-updates is not
# needed: the final point release and the security suite carry everything.
RUN set -eu; \
    apt_opts='-o Acquire::Check-Valid-Until=false -o Acquire::Retries=5'; \
    rm -f /etc/apt/sources.list.d/*; \
    printf '%s\n' \
      'deb http://archive.debian.org/debian bullseye main' \
      'deb http://archive.debian.org/debian-security bullseye-security main' \
      > /etc/apt/sources.list; \
    apt-get $apt_opts update -qq; \
    apt-get $apt_opts install -y --no-install-recommends \
      build-essential pkg-config autoconf automake libtool cmake \
      ca-certificates curl file xz-utils bzip2 zip unzip squashfs-tools \
      libogg-dev libvorbis-dev \
      libmodplug-dev libmpg123-dev libfreetype6-dev libluajit-5.1-dev \
      zlib1g-dev libgl1-mesa-dev libgles2-mesa-dev libegl1-mesa-dev \
      libasound2-dev libpulse-dev libudev-dev libdbus-1-dev \
      libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxi-dev \
      libxinerama-dev libxss-dev libxkbcommon-dev \
      libwayland-dev wayland-protocols libdrm-dev libgbm-dev; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /work
