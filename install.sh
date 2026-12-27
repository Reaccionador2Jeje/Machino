#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh build.sh
mkdir -p "$HOME/.local/bin"
install -m 755 bin/machino "$HOME/.local/bin/machino"
