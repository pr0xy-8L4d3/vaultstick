#!/bin/sh
# Vaultstick installer — copies the vaultstick CLI to a bin directory.
#
# Usage:
#   ./install.sh                     # install to ~/.local/bin
#   sudo ./install.sh --prefix /usr/local
#
# Copyright (c) 2026 Vaultstick contributors
# SPDX-License-Identifier: MIT

set -eu

APP=vaultstick
PREFIX="${PREFIX:-$HOME/.local}"

usage() {
    cat <<EOF
Usage: $0 [--prefix DIR]

Installs $APP into DIR/bin (default: \$HOME/.local/bin).

Examples:
  ./install.sh
  sudo ./install.sh --prefix /usr/local
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --prefix)
            [ $# -ge 2 ] || { echo "error: --prefix needs a value" >&2; exit 1; }
            PREFIX="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

SRC_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC="$SRC_DIR/bin/$APP"

[ -f "$SRC" ] || { echo "error: $SRC not found" >&2; exit 1; }

install -d "$PREFIX/bin"
install -m 755 "$SRC" "$PREFIX/bin/$APP"

echo "Installed: $PREFIX/bin/$APP"

case ":$PATH:" in
    *":$PREFIX/bin:"*)
        ;;
    *)
        echo
        echo "Note: $PREFIX/bin is not in your PATH. Add it, for example:"
        echo "  echo 'export PATH=\"$PREFIX/bin:\$PATH\"' >> ~/.profile"
        ;;
esac

echo
echo "Next step (replace /dev/sdX1 with your USB partition):"
echo "  sudo \"$PREFIX/bin/$APP\" setup /dev/sdX1"
