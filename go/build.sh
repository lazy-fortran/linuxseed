#!/bin/sh
# Go without C, with the programs that grew from the seed: build.sh
# goseed goes from the seed to its own Go compiler, from there to Go 1.5.4, the first version in Go, and on to the present one, which
# builds itself once more and is compared with the official distribution. Its archive contains fortseed and the seed. gcc is not called.
# Sources lie in /sources, the result is /usr/lib/go-1.27.5
set -e
goseed=goseed-1.0.2
cd /sources
grep -v '^#' "${0%/*}/sources.sha256" | sha256sum -c -
rm -rf "/work/$goseed"
tar -xzf "$goseed.tar.gz" -C /work
cd "/work/$goseed"
mkdir -p build
ln -s /sources/go1.*.src.tar.gz build
mv build/go1.5.4.src.tar.gz build/go1.5.4.tar.gz
make -j "${JOBS:-$(nproc)}" present
rm -rf /usr/lib/go-1.27.5
mv build/later/again/go /usr/lib/go-1.27.5
