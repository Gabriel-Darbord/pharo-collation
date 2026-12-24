#!/usr/bin/env bash
# Writes the lists that the class CollationIcuTest reads, sorted by ICU.
#
#   scripts/compare/icu/make.sh <directory of ICU 79.1> <directory to write> [<languages>] [<options>]
#
# The directory of ICU has include/ and lib/, as `make install` leaves them.
# The two numbers say how many strings each list has: 100 and 300 when nothing
# is said, as in data/icu/79.1. The files are languages.txt, options.txt and
# locales.txt.
set -euo pipefail

icu=$(cd "$1" && pwd)
mkdir -p "$2"
target=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT

for program in icu-order locales; do
	"${CC:-cc}" -O2 -Wno-format-security -I"$icu/include" "$here/$program.c" \
		-L"$icu/lib" -Wl,-rpath,"$icu/lib" -licui18n -licuuc -licudata -o "$work/$program"
done
export DYLD_LIBRARY_PATH="$icu/lib" LD_LIBRARY_PATH="$icu/lib"

version=$("$work/icu-order" --version)
echo "$version"
case "$version" in
	'ICU 79.1, CLDR 49'*) ;;
	*) echo 'The rules of this ICU are not those of CLDR 49.1' >&2; exit 1 ;;
esac

# The names of the files of rules go in the lists: they are relative to here.
cd "$work"
mkdir rules
python3 "$here/make-lists.py" languages "${3:-100}" rules | ./icu-order > "$target/languages.txt"
python3 "$here/make-lists.py" options "${4:-300}" | ./icu-order > "$target/options.txt"
# Languages with an old name, a region that says the script, or no rules.
./locales de_CH_1996 in iw kk_CN mo no_NO nor sh sh_BA sr_BA sr_ME sr_RS xx xx_YY \
	yue_CN yue_HK zh_HK zh_Latn zh_SG zh_TW > "$target/locales.txt"
