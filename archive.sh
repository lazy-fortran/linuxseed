#!/bin/sh
# Writes the archive for the steps: archive.sh OUTPUT SOURCES [LIST]. The repositories fortos, ffc and fortfront are found by FORTOS, FFC and
# FORTFRONT. SOURCES holds the unpacked gcc-4.0.4, binutils-2.17 and musl-1.2.5. LIST replaces the file steps.
set -e
here=$(cd "$(dirname "$0")" && pwd)
output=$1 sources=$(cd "$2" && pwd) list=${3:-$here/steps}
FORTOS=${FORTOS:-$here/../fortos} FFC=${FFC:-$here/../lazy-fortran/ffc} FORTFRONT=${FORTFRONT:-$here/../lazy-fortran/fortfront}
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
add() {                                  # FOLDER FROM NAMES...
    folder=$work/tree/$1 from=$2
    shift 2
    mkdir -p "$folder"
    (cd "$from" && tar -cf - --exclude=testsuite --exclude=doc --exclude=po --exclude='ChangeLog*' "$@") | tar -xf - -C "$folder"
}
mkdir -p "$work/tree/bin"
cp "$list" "$work/tree/steps"
cp "$FORTOS/build/x86_64/seed" "$work/tree/bin"
add fortos "$FORTOS" chain linux steps
add ffc "$FFC" compiler
add ffc/frontend "$FORTFRONT/frontend" .
add library "$FFC/compiler/c/library" .
for name in gcc-4.0.4 binutils-2.17 busybox-1.36.1 make-4.4.1; do [ ! -d "$here/$name" ] || add $name "$here/$name" .; done
add musl "$here/musl-1.2.5" .
add gcc-4.0.4 "$sources/gcc-4.0.4" gcc include libcpp libiberty
add binutils-2.17 "$sources/binutils-2.17" bfd opcodes gas ld binutils include libiberty
add musl "$sources/musl-1.2.5" arch include src crt ldso
add busybox-1.36.1 "$sources/busybox-1.36.1" include libbb archival coreutils editors findutils shell debianutils miscutils console-tools applets util-linux init procps libpwdgrp networking
cd "$work/tree"
{ echo steps; find . -type f ! -path ./steps | sed 's|^\./||' | LC_ALL=C sort; } > ../names
tar -cf "$work/archive" --format=ustar --owner=0 --group=0 --mtime=@0 --mode=644 --no-recursion -T ../names
mv "$work/archive" "$output"
