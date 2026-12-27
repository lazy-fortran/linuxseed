#!/bin/sh
# Writes the archive for the steps: archive.sh OUTPUT SOURCES [LIST]. Clones of fortos, ffc, fortrt and fortfront are found by FORTOS, FFC, FORTRT
# and FORTFRONT, the file commits names the state that is taken from them. SOURCES holds the unpacked gcc-4.0.4, binutils-2.17, musl-1.2.5 and busybox-1.36.1, and in the folder archives those of
# linux/sources.sha256. LIST replaces the file steps.
set -e
here=$(cd "$(dirname "$0")" && pwd)
output=$1 sources=$(cd "$2" && pwd) list=${3:-$here/steps}
FORTOS=${FORTOS:-$here/../fortos} FFC=${FFC:-$here/../lazy-fortran/ffc} FORTRT=${FORTRT:-$here/../lazy-fortran/fortrt} FORTFRONT=${FORTFRONT:-$here/../lazy-fortran/fortfront}
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
add() {                                  # FOLDER FROM NAMES...
    folder=$work/tree/$1 from=$2
    shift 2
    mkdir -p "$folder"
    (cd "$from" && tar -cf - --exclude=testsuite --exclude=doc --exclude=po --exclude='ChangeLog*' "$@") | tar -xf - -C "$folder"
}
add_commit() {                           # FOLDER CLONE NAME FROM NAMES...: the state that the file commits names, not the present files
    folder=$work/tree/$1 clone=$2 commit=$(sed -n "s/^$3 //p" "$here/commits") from=$4
    shift 4
    mkdir -p "$folder"
    git -C "$clone" archive "$commit:$from" "$@" | tar -xf - -C "$folder"
}
mkdir -p "$work/tree/bin"
cp "$list" "$work/tree/steps"
cp "$FORTOS/build/x86_64/seed" "$work/tree/bin"
add_commit fortos "$FORTOS" fortos "" chain linux steps kernel/hashes.f90 kernel/hardware/x86_64/hashing.a2
add_commit ffc "$FFC" ffc "" src steps
add_commit ffc/fortfront "$FORTFRONT" fortfront src
add_commit library "$FORTRT" fortrt c
for name in gcc-4.0.4 binutils-2.17 busybox-1.36.1 make-4.4.1; do [ ! -d "$here/$name" ] || add $name "$here/$name" .; done
add musl "$here/musl-1.2.5" .
add gcc-4.0.4 "$sources/gcc-4.0.4" gcc include libcpp libiberty
add binutils-2.17 "$sources/binutils-2.17" bfd opcodes gas ld binutils include libiberty
add musl "$sources/musl-1.2.5" arch include src crt ldso
add linux "$here/linux" init build.sh hashes
(cd "$sources/archives" && sha256sum --quiet -c "$here/linux/sources.sha256")
add sources "$sources/archives" $(sed 's/.* //' "$here/linux/sources.sha256")
add busybox-1.36.1 "$sources/busybox-1.36.1" include libbb archival coreutils editors findutils shell debianutils miscutils console-tools applets util-linux init procps libpwdgrp networking
cd "$work/tree"
{ echo steps; find . -type f ! -path ./steps | sed 's|^\./||' | LC_ALL=C sort; } > ../names
tar -cf "$work/archive" --format=ustar --owner=0 --group=0 --mtime=@0 --mode=644 --no-recursion -T ../names
mv "$work/archive" "$output"
