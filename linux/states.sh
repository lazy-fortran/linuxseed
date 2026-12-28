#!/bin/sh
# Repeats one step in FortOS without those before it. All programs are the same on Linux and in FortOS, so the fast build on Linux supplies the roots.
#   states.sh make ROOT STATES         builds in ROOT on Linux, as init does. ROOT holds the programs of ../steps, sources, init and build.sh.
#                                      STATES/NAME becomes the root after the step NAME. Needs bwrap and a file system that shares equal blocks
#   states.sh archive STATES NAME OUT  the input for the program linux of FortOS: the root before the step NAME, its sources and this step.
#                                      It prints the hashes of all installed files to the console
#   states.sh hashes STATES NAME       the hashes to expect
set -e
here=$(cd "$(dirname "$0")" && pwd)
names="make m4 bash binutils flex bison gmp mpfr mpc gcc4 gcc10 gcc16 zlib libelf linux"
hashes='find usr/bin usr/lib usr/lib64 usr/libexec linux -type f 2>/dev/null | LC_ALL=C sort | xargs sha256sum'
case $1 in
make)
    mkdir -p "$3"
    cp -a --reflink=auto "$2" "$3/start"
    for name in $names; do
        cp "$here/build.sh" "$2"
        bwrap --unshare-all --die-with-parent --uid 0 --gid 0 --bind "$2" / --dev /dev --proc /proc --tmpfs /dev/shm --clearenv \
            --setenv PATH /usr/bin --setenv HOME /root --setenv LC_ALL C --setenv JOBS "${JOBS:-8}" --chdir /work /init $name
        rm -rf "$2/work/build"
        cp -a --reflink=auto "$2" "$3/$name"
    done ;;
archive)
    states=$2 step=$3 before=start
    for name in $names; do [ $name != "$step" ] || break; before=$name; done
    work=$(mktemp -d -p "$states")
    trap 'rm -r "$work"' EXIT
    cp -a --reflink=auto "$states/$before" "$work/root"
    cd "$work/root"
    case $step in gcc4) source=gcc-4 ;; gcc10) source=gcc-10 ;; gcc16) source=gcc-16 ;; libelf) source=elfutils ;; *) source=$step ;; esac
    mkdir kept && mv sources/$source* kept && rm -r sources && mv kept sources
    rm -rf work dev proc && mkdir work
    cp "$here/build.sh" .
    { sed '/^pack() {/,$d' "$here/init"; echo "cd /work && /build.sh $step && cd / && $hashes"; } > init
    chmod 755 init build.sh
    { echo init; find . -mindepth 1 ! -path ./init | sed 's|^\./||' | LC_ALL=C sort; } > ../names
    tar --format=ustar --owner=0 --group=0 --no-recursion -cf "$4" -T ../names ;;
hashes)
    cd "$2/$3" && sh -c "$hashes" ;;
esac
