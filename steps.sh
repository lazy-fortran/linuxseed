#!/bin/sh
# Runs lists of steps under Linux: sh steps.sh LIST, in the folder with the sources. gcc-4.0.4/steps explains the steps.
# A program of the chain reads an archive from the standard input, with its arguments and files, and writes one with its results.
# The programs that GCC and ld have made are usual programs of Linux and use the files here.
set -euf
export LC_ALL=C                                                             # the order of names is that of their bytes
JOBS=${JOBS:-$(getconf _NPROCESSORS_ONLN)}
fail() { echo "steps: $1" >&2; exit 1; }
is_for_linux() { [ "$(head -c 4 "$1" | tail -c 3)" = ELF ]; }
names() { set +f; for f in "$1"*; do echo "$f"; done; set -f; }              # of all files that begin so

# $1 = result for the standard output or -, $2 = program, $3 = its arguments, $4 = its files
start() {
    if is_for_linux "$2"; then
        a=${3#"${3%% *}"}
        if [ "$1" = - ]; then "$2" $a > /dev/null; else "$2" $a > "$1"; fi < /dev/null
        return
    fi
    t=$(mktemp -d ./tmp.XXXXXX)
    printf %s "$3" > "$t/arguments"
    tar --format=ustar -chf "$t/in" -C "$t" arguments -C "$PWD" $4
    bin/starter "$2" < "$t/in" > "$t/result" || fail "$3"
    if [ "$1" != - ]; then tar -xOf "$t/result" -- - > "$1"; fi
    # Beside, then moved one by one, because newer versions of tar do not write into a folder that is a link
    mkdir "$t/new"
    tar -xf "$t/result" -C "$t/new" --exclude=-
    tar -tf "$t/result" | while read -r name; do
        case $name in -|*/) ;; *) mv "$t/new/$name" "$name" || fail "$3" ;; esac
    done || exit 1
    rm -r "$t"
}

# $1 = source, $2 = object file, $3 = definition. FLAGS and FILES are those of the step
object() {
    s=${2%.o}.s
    case $1 in
    *.s) s=$1 ;;
    *.S) start - bin/cc1 "cc1 -quiet -E -lang-asm -D__ASSEMBLER__ $FLAGS $1 -o $s" "$FILES $LINUX" ;;
    *) start - bin/cc1 "cc1 -quiet $FLAGS${3:+ -DL$3} $1 -o $s" "$FILES $LINUX" ;;
    esac
    start - bin/as "as $s -o $2" "$s"
    [ "$s" = "$1" ] || rm "$s"
}
if [ "$1" = object ]; then                                                 # SOURCE OBJECT-FILE [DEFINITION]
    shift
    object "$@"
    exit
fi
flat() { f=${1%.?}; while case $f in */*) ;; *) false ;; esac; do f=${f%%/*}_${f#*/}; done; echo "$f"; }
at_once() { xargs -P "$JOBS" -L 1 sh "$SELF" object; }                       # lines of SOURCE OBJECT-FILE

objects() {                                                                # FOLDER FLAGS : FILES
    to=$1; shift
    FLAGS=
    while [ "$1" != : ]; do FLAGS="$FLAGS $1"; shift; done
    shift
    FLAGS=${FLAGS# }
    case $to in */) mkdir -p "$to" ;; esac
    for f; do
        case $f in *=*) echo "${f#*=} $to${f%%=*}.o ${f%%=*}" ;; *) echo "$f $to$(flat "$f").o" ;; esac
    done | at_once
}

compile() {                                                                # PROGRAM WORDS, by C3 and A2
    program=$1; shift
    t=$(mktemp -d ./tmp.XXXXXX)
    printf %s "$*" > "$t/commands"
    tar --format=ustar -chf "$t/in" -C "$t" commands -C "$PWD" $FILES
    bin/starter bin/c_to_a2 < "$t/in" > "$t/a2"
    cat bin/program_start.a2 "$t/a2" > "$t/program.a2"
    bin/starter bin/a2 < "$t/program.a2" > "bin/$program"
    rm -r "$t"
}

compile_for_linux() {                                                      # the same by cc1, as and ld
    program=$1; shift
    all='-w -O2 -nostdinc -fno-strict-aliasing -fno-asynchronous-unwind-tables' FLAGS=$all parts= n=0
    folder=objects/$program
    mkdir -p "$folder"
    while [ $# -gt 0 ]; do
        case $1 in
        -N) FLAGS=$all n=$((n + 1)) ;;
        -[ID])
            if [ "$2" = library/include ]; then for f in $LINUX; do FLAGS="$FLAGS -I$f"; done; else FLAGS="$FLAGS $1$2"; fi
            shift ;;
        -*) FLAGS="$FLAGS $1" ;;
        library/*) ;;
        *)  o=$folder/$n.$(flat "$1").o parts="$parts $folder/$n.$(flat "$1").o"
            echo "$FLAGS" > "${o%.o}.flags"
            echo "$1 $o" ;;
        esac
        shift
    done > "$folder/list"
    for f in $(cut -d' ' -f2 "$folder/list" | sed 's|.*/||; s|[.].*||' | sort -un); do
        FLAGS=$(cat "$(sed -n "s|^[^ ]* \($folder/$f[.].*\)[.]o$|\1.flags|p" "$folder/list" | tail -n 1)")
        grep " $folder/$f[.]" "$folder/list" | at_once
    done
    parts=$(cut -d' ' -f2 "$folder/list" | tr '\n' ' ')
    start - bin/ld "ld -static lib/crt1.o lib/crti.o $parts lib/libc.a lib/libgcc.a lib/libc.a lib/crtn.o -o new/$program" "lib/ $folder/"
    chmod +x "new/$program"
}

run_list() {
    while read -r line; do
        case $line in '' | '!'*) continue ;; esac
        words=
        for w in $line; do
            case $w in
            '$'*) eval "w=\$v_${w#?}" ;;
            @*) w=$(names "${w#?}") ;;
            esac
            words="$words $w"
        done
        set -- $words
        step=$1; shift
        case $step in
        set) name=$1; shift; eval "v_$name=\$*" ;;
        files) FILES="$*" ;;
        linux) LINUX="$*" ;;
        share) SHARED="$*" ;;
        do) echo "do $*"
            (cd "$1" && for f in $SHARED; do f=${f%/}; [ "$f" = "$1" ] || [ -e "$f" ] || ln -s "../$f" "$f"; done && run_list "$LISTS/$1/${2:-steps}") ;;
        compile) echo "  compile $1"; if [ "$LINUX" ]; then compile_for_linux "$@"; else compile "$@"; fi ;;
        objects) echo "  objects $1"; objects "$@" ;;
        run) echo "  run $*" | cut -c 1-70; to=$1 program=$2; f=bin/$program; [ ! -e "new/$program" ] || f=new/$program
            shift; start "$to" "$f" "$*" "$FILES" ;;
        move) for f in $(names "$1"); do mv "$f" "$2${f#"$1"}"; done ;;
        compare) for f in $(names "$1"); do cmp "$f" "$2${f#"$1"}" || fail "$f is different"; done; echo "  the same: $(names "$1" | tr '\n' ' ')" ;;
        *) fail "no such step: $step" ;;
        esac
    done < "$1"
}
SELF=$(cd "${0%/*}" && pwd)/${0##*/} LINUX= FILES= SHARED= FLAGS=
export SELF LINUX FILES SHARED FLAGS JOBS
LISTS=$(cd "${1%/*}" && pwd)
run_list "$1"
