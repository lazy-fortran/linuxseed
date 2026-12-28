#!/bin/sh
# From GCC 4.0.4 to a Linux kernel, inside Linux or the Linux layer of FortOS: build.sh [NAMES...]
# It starts from the programs that ../steps builds, and from the unchanged archives of the sources in /sources, see sources.sha256.
# Every program is linked statically with musl. JOBS programs run at the same time.
set -e
sources=/sources work=/work JOBS=${JOBS:-$(/usr/bin/busybox nproc)}
first=/usr/lib/gcc/x86_64-unknown-linux-gnu/4.0.4     # the compiler of the steps
export LC_ALL=C MAKEINFO=true PATH=/usr/bin:/bin

package() {                                  # NAME OPTIONS OF CONFIGURE...: unpacks, configures, builds and installs
    unpack "$1"
    shift
    ./configure --prefix=/usr --disable-nls "$@"
    make -j$JOBS MAKEINFO=true
    make install MAKEINFO=true
}

unpack() {                                   # NAME PATTERNS..., afterwards the present folder. In FortOS all files are in memory, so these files are left out
    unpacked=$1
    shift
    for pattern; do set -- "$@" --exclude="$unpacked/$pattern"; shift; done
    set +f                                   # callers with patterns begin with set -f
    rm -rf $work/build && mkdir -p $work/build && cd $work/build
    for archive in $sources/$unpacked.tar.*; do :; done
    case $archive in
        *.xz) unpacker=xz ;;
        *.bz2) unpacker=bzip2 ;;
        *) unpacker=gzip ;;
    esac
    $unpacker -dc "$archive" | tar -xf - --exclude="$unpacked/*/testsuite/*/*" "$@"
    cd *
}

build_make() {                               # has a script for systems without make
    unpack make-4.4.1
    ./configure --prefix=/usr --disable-nls --disable-dependency-tracking
    sh build.sh
    ./make install-binPROGRAMS
}

build_m4() { package m4-1.4.19; }

build_binutils() {                           # GCC contains a checksum of its archives, which must not depend on the time
    package binutils-2.30 --enable-deterministic-archives --disable-gdb --disable-gold --disable-werror --disable-shared --disable-multilib
    objcopy -D /usr/lib/libbfd.a             # made by the ar of the steps, which always writes the time
    objcopy -D /usr/lib/libopcodes.a
    objcopy -D /usr/lib/libc.a
    [ ! -e $first/libgcc.a ] || objcopy -D $first/libgcc.a
}

build_gmp() { package gmp-6.1.0 --disable-shared; }
build_mpfr() { package mpfr-3.1.4 --disable-shared; }
build_mpc() { package mpc-1.0.3 --disable-shared; }

compiler() {                                 # NAME OPTIONS...: C and C++, without what static programs do not need
    name=$1
    shift
    set -f                                   # languages and libraries that are not built
    unpack $name gcc/ada/* gcc/brig/* gcc/cobol/* gcc/d/*/* gcc/fortran/* gcc/go/* gcc/java/* gcc/jit/*/* gcc/m2/* gcc/objc/* gcc/objcp/* gcc/rust/[!b]*/* \
        boehm-gc/* gnattools/* gotools/* libada/* libffi/* libgcobol/* libgfortran/* libgm2/* libgo/* libgomp/* libgrust/* libhsail-rt/* libitm/* \
        libjava/* libobjc/* liboffloadmic/* libphobos/* libsanitizer/* libvtv/*
    if [ $name = gcc-4.7.4 ]; then           # it knows no musl and expects the tables of glibc in ctype.h
        sed -i 's,os_include_dir="os/gnu-linux",os_include_dir="os/generic",' libstdc++-v3/configure.host
    fi
    mkdir -p made gcc/testsuite/selftests && cd made      # the Makefile of GCC 10 asks for this folder
    ../configure --prefix=/usr --enable-languages=c,c++ --disable-bootstrap --disable-multilib --disable-shared --disable-nls --disable-libssp \
        --disable-libgomp --disable-libquadmath --disable-libitm --disable-lto --disable-plugin --disable-werror LDFLAGS=-static \
        --disable-libstdcxx-pch CFLAGS=-O2 CXXFLAGS=-O2 CFLAGS_FOR_TARGET=-O2 CXXFLAGS_FOR_TARGET=-O2 "$@"
    make -j$JOBS MAKEINFO=true
    make install MAKEINFO=true
}

build_gcc4() { compiler gcc-4.7.4 --disable-threads --disable-libmudflap --disable-decimal-float; }
build_gcc10() { compiler gcc-10.5.0 --build=x86_64-linux-musl --disable-libsanitizer --disable-libvtv --disable-libatomic; }
build_gcc15() { compiler gcc-15.3.0 --build=x86_64-linux-musl --disable-libsanitizer --disable-libvtv --disable-libatomic; }
build_gcc16() { compiler gcc-16.2.0 --build=x86_64-linux-musl --disable-libsanitizer --disable-libvtv --disable-libatomic; }

build_flex() { package flex-2.6.4 --disable-shared; }
build_bison() { package bison-3.8.2; }
build_bash() {                               # its test for strtoimax has yes and no exchanged. The layer has no /dev/fd, Linux does
    package bash-5.2.21 --without-bash-malloc bash_cv_func_strtoimax=no bash_cv_dev_fd=absent bash_cv_dev_stdin=absent
}

build_zlib() {
    unpack zlib-1.3.1
    ./configure --prefix=/usr --static
    make -j$JOBS libz.a
    make install
}

build_libelf() {                             # for objtool of Linux. Only the other parts of elfutils use what musl does not have, and shared libraries
    unpack elfutils-0.191
    ./configure --prefix=/usr --disable-nls --disable-debuginfod --disable-libdebuginfod --disable-demangler ac_cv_tls=yes \
        ac_cv_search_argp_parse="none required" ac_cv_search_fts_close="none required" ac_cv_search__obstack_free="none required"
    make -C libelf -j$JOBS libelf.a
    cp libelf/libelf.a /usr/lib
    cp libelf/libelf.h libelf/gelf.h version.h /usr/include
}

code_in() {                                  # FOLDERS...: patterns for their C and assembly at each depth, because * does not match a / for the tar of BusyBox
    for folder; do
        for depth in '' '*/' '*/*/' '*/*/*/' '*/*/*/*/' '*/*/*/*/*/' '*/*/*/*/*/*/' '*/*/*/*/*/*/*/' '*/*/*/*/*/*/*/*/'; do echo "$folder/$depth*.[chS]"; done
    done
}

build_linux() {                              # small, with a serial console
    set -f                                   # drivers and processors that tinyconfig does not use. Kconfig and Makefile stay
    unpack linux-6.12.123 Documentation/*/* tools/testing/* arch/*/boot/dts/* \
        $(code_in sound drivers/gpu drivers/net drivers/media drivers/scsi drivers/staging drivers/infiniband drivers/clk \
            arch/arm arch/arm64 arch/powerpc arch/mips arch/riscv arch/s390 arch/sparc)
    export KBUILD_BUILD_TIMESTAMP=2026-01-01 KBUILD_BUILD_USER=u KBUILD_BUILD_HOST=h
    make headers                             # for objtool
    cp -r usr/include/. /usr/include
    make tinyconfig
    ./scripts/config -e 64BIT -e PRINTK -e TTY -e SERIAL_8250 -e SERIAL_8250_CONSOLE -e BINFMT_ELF -e BLK_DEV_INITRD -d KERNEL_XZ -e KERNEL_GZIP
    make olddefconfig
    make -j$JOBS bzImage LIBELF_LIBS="-lelf -lz"
    cp arch/x86/boot/bzImage /linux
}

build_clean() {                              # for rounds.sh: headers and libraries of the round before, except what the C++ compiler needs
    for name in /usr/include/*; do
        case $name in */c++) ;; *) rm -rf "$name" ;; esac
    done
    rm -f /usr/lib/libgmp.*a /usr/lib/libmpfr.*a /usr/lib/libmpc.*a /usr/lib/libz.*a /usr/lib/libelf.*a
}

build_musl() {
    unpack musl-1.2.5
    CC=gcc ./configure --prefix=/usr --syslibdir=/usr/lib --disable-shared
    make -j$JOBS
    make install
}

build_headers() {                            # of Linux, for the C++ library
    unpack linux-6.12.123
    make headers
    cp -r usr/include/. /usr/include
}

if [ "$1" = one ]; then                      # a shell of its own, because set -e has no effect behind if
    build_$2
    exit
fi
mkdir -p $work
[ $# -gt 0 ] || set -- make m4 bash binutils flex bison gmp mpfr mpc gcc4 gcc10 gcc15 zlib libelf linux
for name; do
    start=$(date +%s)
    if sh "$0" one $name > $work/$name.log 2>&1; then
        echo "$name: $(($(date +%s) - start)) s"
    else
        tail -30 $work/$name.log
        echo "$name: failed"
        exit 1
    fi
done
rm -rf $work/build
