#!/bin/bash
# Copyright 2026 The sundial contributors
# SPDX-License-Identifier: Apache-2.0

# Compares sundial with Node.js on every zone of IANA's Time Zone Database.
#
#   conformance/run.sh
#
# It downloads release 2026c, which is the one that Node.js 24 with ICU 78 has, and compiles it with the `zic` of this computer. DATA
# names a folder for that, by default conformance/data, which git leaves alone.

set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
[ $# = 0 ] || { echo "usage: $0" >&2; exit 2; }
data=${DATA:-$PWD/data}
mkdir -p "$data"
zic=$(PATH=$PATH:/usr/sbin command -v zic) || { echo "error: there is no zic, which comes with glibc and with the database's code" >&2; exit 1; }
archive=$data/tzdata2026c.tar.gz
[ -f "$archive" ] || curl --fail --silent --show-error --location --output "$archive" \
  https://data.iana.org/time-zones/releases/tzdata2026c.tar.gz
echo "e4a178a4477f3d0ea77cc31828ff72aa38feff8d61aa13e7e99e142e9d902be4  $archive" | sha256sum --check --quiet
../tools/bazel.sh build //:conformance
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
mkdir "$work/source" "$work/zones"
tar --extract --gzip --file "$archive" --directory "$work/source"
(cd "$work/source" && "$zic" -b slim -d "$work/zones" africa antarctica asia australasia europe northamerica southamerica etcetera backward)
(cd "$work/zones" && find . -type f -printf '%P\n' | sort) > "$work/names"
node record/record.js "$work/names" > "$work/recorded"
bazel-bin/conformance "$work/zones" "$work/recorded"
