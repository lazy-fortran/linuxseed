#!/bin/sh
# Writes the archive for the steps: archive.sh OUTPUT SOURCES [LIST]. The clones of our own repositories stand beside this one
# or in the folder OURS, the file commits names the state that is taken from them. SOURCES holds the unpacked gcc-4.0.4, binutils-2.17, musl-1.2.5 and busybox-1.36.1, and in the folder archives those of
# linux/sources.sha256. LIST replaces the file steps.
set -e
here=$(cd "$(dirname "$0")" && pwd)
output=$1 sources=$(cd "$2" && pwd) list=${3:-$here/steps}
OURS=${OURS:-$here/..}
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
add() {                                  # FOLDER FROM NAMES...
    folder=$work/tree/$1 from=$2
    shift 2
    mkdir -p "$folder"
    (cd "$from" && tar -cf - --exclude=testsuite --exclude=doc --exclude=po --exclude='ChangeLog*' "$@") | tar -xf - -C "$folder"
}
add_commit() {                           # FOLDER NAME FROM NAMES...: the state that the file commits names, not the present files
    folder=$work/tree/$1 clone=$2 commit=$(sed -n "s/^$2 //p" "$here/commits") from=$3
    shift 3
    mkdir -p "$folder"
    git -C "$OURS/$clone" archive "$commit:$from" "$@" | tar -xf - -C "$folder"
}
mkdir -p "$work/tree/bin"
cp "$list" "$work/tree/steps"
add_commit fortseed fortseed "" .
add_commit fortos fortos "" kernel linux network ssh steps
add_commit ffc ffc "" chain
add_commit fortstore fortstore "" src
add_commit cseed cseed "" .
add_commit library fortrt c
sed 's/!.*//' "$work/tree/fortseed/x86_64/seed.hex" | xxd -r -p > "$work/tree/bin/seed"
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
