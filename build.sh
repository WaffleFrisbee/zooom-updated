#!/bin/sh
# Builds dist/<name>_<version>.zip from HEAD (commit first). Only the listed files ship.
set -eu
cd "$(dirname "$0")"
n=$(jq -r .name info.json)
v=$(jq -r .version info.json)
mkdir -p dist
git archive --prefix="${n}_${v}/" -o "dist/${n}_${v}.zip" HEAD -- info.json control.lua changelog.txt README.md LICENSE thumbnail.png locale
echo "dist/${n}_${v}.zip"
