# FortOS GNU

Build lists for GNU programs, BusyBox, musl and Linux on [FortOS](https://github.com/lazy-fortran/fortos), starting from the seed. They are kept apart from FortOS,
which is under the MIT license and contains no code of these programs.

```sh
sh archive.sh OUTPUT SOURCES    # one archive with lists and sources, for a disk of the virtual machine
```

SOURCES holds the unpacked gcc-4.0.4, binutils-2.17, musl-1.2.5 and busybox-1.36.1, and in the folder `archives` the files named in
[linux/sources.sha256](linux/sources.sha256). In FortOS then:

```text
run steps < disk: > root        the seed, ffc, GCC 4.0.4, binutils, BusyBox and musl
run linux < root                GCC 10.5, GCC 15.3 and Linux 6.12, by linux/build.sh
```

| Folder | Content | License |
|---|---|---|
| `gcc-4.0.4`, `binutils-2.17` | lists of steps, configuration, files that the original programs generate | GPL 2 or later |
| `busybox-1.36.1` | the same | GPL 2 only, as BusyBox |
| `musl-1.2.5` | the same | MIT, as musl |
| everything else | lists and scripts | GPL 2 or later, see [LICENSE](LICENSE) |

The sources of these programs are not part of this repository. Whoever passes on a program built with it also has to offer its source and these lists.
`commits` names the states of our own repositories that the archive takes.
The image of FortOS that runs the lists has to come from the same commit, because its kernel and the Linux layer in the archive share the layout of the registers.
