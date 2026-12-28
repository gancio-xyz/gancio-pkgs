#!/bin/sh
# build.sh NAME...   compila i pacchetti in out/ (in un container Alpine aarch64).
# Ogni pacchetto: pkgs/NAME/recipe. Le librerie comuni (zlib, ncurses, OpenSSL...)
# restano in out/prefix tra un build e l'altro.
set -eu
cd "$(dirname "$0")"; ROOT=$PWD
if [ "${INSIDE:-}" != 1 ]; then
	exec docker run --rm -e INSIDE=1 -v "$ROOT":/w -w /w alpine:3.21 /w/build.sh "$@"
fi
apk add -q build-base linux-headers perl pkgconf bison flex autoconf automake libtool \
	cmake samurai python3 xz bzip2 file curl git gettext-dev unzip >/dev/null
. lib/common.sh
for n in "$@"; do build_pkg "$n"; done
