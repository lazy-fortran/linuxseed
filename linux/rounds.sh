#!/bin/sh
# Compares two compilers by what they lead to: rounds.sh, in a root of its own with build.sh, /work and /sources.
# Two rounds build musl, binutils and GCC 16.2. The first compiler comes from the root, the second one from the first round. What the second
# writes depends only on the sources, unless one of the two origins adds something. /round2 lists the hashes.
#
# Origins compared in December 2026: the root of FortOS after build.sh, and Alpine Linux 3.25 with the packages gcc g++ make bash m4 flex bison
# musl-dev xz bzip2 gzip tar patch, whose gcc and g++ get -fno-pie -no-pie in the first round. TAR_OPTIONS=--no-same-owner if tar is that of GNU.
set -e
for round in 1 2; do
    /build.sh clean musl headers binutils
    CC='gcc -std=gnu17' /build.sh gmp mpfr mpc       # older than the C of 2023, which GCC 15 and later expect
    /build.sh gcc16
    find /usr/bin/as /usr/bin/ld /usr/bin/ar /usr/bin/gcc /usr/bin/g++ /usr/bin/cpp /usr/bin/objcopy /usr/bin/objdump /usr/lib/lib*.a /usr/lib/crt*.o \
        /usr/lib64/lib*.a /usr/lib/gcc/x86_64-linux-musl/16.2.0 /usr/libexec/gcc/x86_64-linux-musl/16.2.0 -type f | sort -u | xargs sha256sum > /round$round
    echo "round $round done"
done
