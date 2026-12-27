#!/bin/sh
# Go's tools as WebAssembly modules for the page: modules.sh PATCH OUT. Runs beside the Go of build.sh, in the same system.
# modules.patch lets the command go start programs by the calls of FortOS. OUT/usr/lib/go is then the folder of Go without a library.
set -e
patch=$(realpath "$1") out=$2
rm -rf /usr/lib/go-modules
cp -r /usr/lib/go-1.27.5 /usr/lib/go-modules
(cd /usr/lib/go-modules && patch -p1 < "$patch" > /dev/null)
export GOROOT=/usr/lib/go-modules GOCACHE=/work/modules-cache HOME=/work GOOS=wasip1 GOARCH=wasm GOFLAGS=-trimpath GOTOOLCHAIN=local
place=$out/usr/lib/go
mkdir -p "$place/bin" "$place/pkg/tool/wasip1_wasm" "$out/usr/bin"
out=$(realpath "$out") place=$out/usr/lib/go
cd $GOROOT
build() { (cd src && bin="$GOROOT/bin/go" && "$bin" build -ldflags "-s -w $3" -o "$place/$2" "cmd/$1"); }
for tool in compile link asm vet; do build $tool pkg/tool/wasip1_wasm/$tool; done
build gofmt bin/gofmt
build go bin/go "-X runtime.defaultGOROOT=/usr/lib/go"
ln -sf ../lib/go/bin/go ../lib/go/bin/gofmt "$out/usr/bin/"
find src \( -name testdata -o -path src/cmd -o -name _asm -o -name fips140test -o -name jsontest \) -prune -o -type f \
    ! -name '*_test.go' ! -name '*.bash' ! -name '*.bat' ! -name '*.rc' -print | tar -cf - -T - VERSION go.env LICENSE PATENTS pkg/include | tar -xf - -C "$place"
