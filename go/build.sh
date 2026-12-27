#!/bin/sh
# Go from its C sources, with the programs that grew from the seed: build.sh [VERSION ...]
# Version 1.4 is the last one in C. Each later version is built by the one before it, and the last one builds itself once more.
# Sources lie in /sources, the results in /usr/lib/go-VERSION. No program of another origin takes part.
set -e
all="1.4 1.17.13 1.20.14 1.22.12 1.24.13 1.26.12 1.27.5 again"
versions=${*:-$all}
export CGO_ENABLED=0 GOTOOLCHAIN=local GOFLAGS= GOPROXY=off GOTELEMETRY=off GOCACHE=/work/go-cache HOME=/work TMPDIR=/work
last=1.27.5

place() { echo "/usr/lib/go-$1"; }

before() {                             # the version that builds this one
    for one in $all; do
        [ "$one" != "$1" ] || break
        last_one=$one
    done
    echo "$last_one"
}

unpack() {                             # unpack VERSION ARCHIVE
    rm -rf "$(place "$1")" /work/go
    tar -xzf "$2" -C /work
    mv /work/go "$(place "$1")"
}

for version in $versions; do
    echo "go $version"
    case $version in
    1.4)                               # its C is older than C23, which GCC 15 takes by default
        unpack 1.4 /sources/go1.4-bootstrap-20171003.tar.gz
        (cd "$(place 1.4)/src" && CC="gcc -std=gnu99 -w -fno-strict-aliasing -fcommon" GO_LDFLAGS= bash ./make.bash) ;;
    again)                             # the same version by itself. All programs have to be the same
        mv "$(place $last)" /work/first
        unpack $last /sources/go$last.src.tar.gz
        (cd "$(place $last)/src" && GOROOT_BOOTSTRAP=/work/first bash ./make.bash)
        for file in bin/go bin/gofmt pkg/tool/linux_amd64/compile pkg/tool/linux_amd64/link pkg/tool/linux_amd64/asm; do
            cmp "/work/first/$file" "$(place $last)/$file"
        done
        rm -rf /work/first ;;
    *)
        unpack "$version" "/sources/go$version.src.tar.gz"
        (cd "$(place "$version")/src" && GOROOT_BOOTSTRAP=$(place "$(before "$version")") bash ./make.bash) ;;
    esac
    rm -rf /work/go-cache
done
