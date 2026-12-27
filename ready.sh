#!/bin/sh
# Writes the archive of the finished system: ready.sh OUTPUT ROOT. ROOT is the tree after linux/build.sh. The older compilers and the sources stay out.
set -e
here=$(cd "$(dirname "$0")" && pwd)
output=$1 root=$(cd "$2" && pwd)
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
mkdir "$work/root" "$work/dev" "$work/tmp" "$work/proc"
cp "$here/linux/shell" "$work/init"
chmod 755 "$work/init"
printf '#include <stdio.h>\n\nint main(void)\n{\n    puts("Hello from a compiler that began with 107 bytes.");\n    return 0;\n}\n' > "$work/root/hello.c"
tar -cf "$output" --format=ustar --owner=0 --group=0 --mtime=@0 --sort=name -C "$work" init root dev tmp proc -C "$root" bin lib etc linux \
    --exclude='usr/lib*/gcc/x86_64-unknown-linux-gnu' --exclude='usr/lib*/gcc/x86_64-linux-musl/10.5.0' --exclude='usr/bin/x86_64-*' \
    --exclude='usr/x86_64-*' --exclude='usr/include/c++/4.7.4' --exclude='usr/include/c++/10.5.0' --exclude=usr/share/doc --exclude=usr/share/info --exclude=usr/share/man usr
