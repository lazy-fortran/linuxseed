# linuxseed

A complete Linux that grows from the seed: GCC 16.2, binutils, musl, BusyBox and Linux 6.12, and Go without C. This repository holds the build lists. The first C compiler is C3 of
[cseed](https://github.com/lazy-fortran/cseed), and [FortOS](https://github.com/lazy-fortran/fortos) runs the lists until Linux runs itself.

The lists are kept apart from these projects, which are under the MIT licence and contain no code of the programs that are built here.

```sh
sh archive.sh OUTPUT SOURCES    # one archive with lists and sources, for a disk of the virtual machine
```

SOURCES holds the unpacked gcc-4.0.4, binutils-2.17, musl-1.2.5 and busybox-1.36.1, and in the folder `archives` the files named in
[linux/sources.sha256](linux/sources.sha256). In FortOS then:

```text
run steps < disk: > root        the seed, C1 to C3, GCC 4.0.4, binutils, BusyBox and musl
build guest.txt
run linux < root > computer     GCC 10.5, GCC 16.2 and Linux 6.12, by linux/build.sh. The hashes of all programs and libraries appear on the console
attach guest < computer         this Linux with BusyBox, as a guest in FortOS
```

[steps.sh](steps.sh) runs the lists up to GCC 4.0.4 under Linux too, without FortOS. `make gcc` in [cseed](https://github.com/lazy-fortran/cseed) calls it.
That takes six minutes, and `cc1` has the same bytes as in FortOS.

On a USB stick with a menu, `sh ready.sh OUTPUT ROOT` writes the archive of the finished system, and the archive above builds everything on the PC itself. It then compares
all 460 programs and libraries with [linux/hashes](linux/hashes), the hashes of the same steps on Linux. A run in FortOS 0.1.0 in a virtual machine with 8 processors and 16 GB of memory gave the same for all of
them, among them the kernel, in 25 minutes from the seed.

[linux/rounds.sh](linux/rounds.sh) compares the GCC from the seed with one that started from Alpine Linux. With GCC 15.3, after two rounds 195 of 199 files are the same byte for byte, among them
`cc1`, `cc1plus`, `as`, `ld`, `libc.a` and `libstdc++.a`. Of the other four, three are leftovers of the origins (`libfl.a`, `liby.a`, `libiberty.a`), and `fixincl` contains the
place of `sed`, which differs between both.

[go/build.sh](go/build.sh) builds Go 1.27.5 through [goseed](https://github.com/lazy-fortran/goseed): from the seed to its Go compiler G3, then Go 1.5.4, the first version written in Go, and from there
1.17.13, 1.20.14, 1.22.12, 1.24.13, 1.26.12 and 1.27.5, each with the one before, and 1.27.5 once more with itself. It calls no C compiler. It needs `/dev/null`, `/dev/zero` and `/dev/urandom`, and the
archives in [go/sources.sha256](go/sources.sha256) in `/sources`. In FortOS this takes 16 minutes on eight cores, and all ten programs of Go 1.27.5 have the bytes of the official distribution.

[go/modules.sh](go/modules.sh) makes the Go tools for the page as WebAssembly modules, with the changes in [go/modules.patch](go/modules.patch): the command `go` starts programs by the
calls of FortOS, since WASI has none. The library is then compiled by them in the Linux layer: `go build std`. Both together, with `go` and `gofmt` in
`usr/bin`, are the package of the page. [go/order](go/order) has the files that programs with the usual packages need, in the order of their use, and the other files follow:

```sh
{ cat go/order; (cd FOLDER && find usr root -type f | sort); } | awk '!seen[$0]++' | sh ../fortos/tools/package.sh FOLDER STORE go gofmt
```

| Folder | Content | Licence |
|---|---|---|
| `gcc-4.0.4`, `binutils-2.17` | lists of steps, configuration, files that the original programs generate | GPL 2 or later |
| `busybox-1.36.1` | the same | GPL 2 only, as BusyBox |
| `musl-1.2.5` | the same | MIT, as musl, see [COPYRIGHT](musl-1.2.5/COPYRIGHT) |
| `go/modules.patch` | changes to Go | BSD with 3 clauses, as Go, see [go/LICENSE](go/LICENSE) |
| everything else | lists and scripts | GPL 2 or later, see [LICENSE](LICENSE) |

The sources of these programs are not part of this repository. Whoever passes on a program built with it also has to offer its source and these lists.
`commits` names the states of our own repositories that the archive takes.
The image of FortOS that runs the lists has to come from the same commit, because its kernel and the Linux layer in the archive share the layout of the registers.

GNU, GCC, Linux, BusyBox, Go and other names belong to their owners. This repository is independent of them and not endorsed by them. The order of the versions of GCC follows
[live-bootstrap](https://github.com/fosslinux/live-bootstrap), see [origin and prior art](https://github.com/lazy-fortran/fortseed/blob/main/docs/origin.md).

## No warranty, no liability

This applies in addition to the terms of the licence:

- Everything here is provided free of charge and as it is, without warranty of any kind, whether express or implied. That includes fitness for a purpose, freedom from errors, security and the rights of others.
- As far as the law permits, the authors and contributors are not liable for any damage, direct or indirect, that arises from this software, from its use, from programs made with it, or from the fact that it
  cannot be used. That includes lost data, lost profit, interrupted work, damaged devices and gaps in security.
- Nobody is obliged to give support, corrections or updates.
- You use it at your own risk and check yourself whether it suits your purpose. It is not made for uses where an error could endanger people, property or the environment.
