#!/bin/sh
# Downloads the files of the Unicode Consortium that this repository keeps,
# for one version of Unicode and one release of CLDR, into
# data/unicode/<version>/ and data/cldr/<release>/. Only a change of version
# needs it.
#
#   scripts/fetch-data.sh 18.0.0 49.1
set -eu

usage="usage: $0 <Unicode version, such as 18.0.0> <CLDR release, such as 49.1>"
unicode=${1:?"$usage"}
cldr=${2:?"$usage"}
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fetch() {
	mkdir -p "$(dirname "$2")"
	curl --fail --silent --show-error --location --output "$2" "$1"
}

public=https://www.unicode.org/Public/$unicode
target=data/unicode/$unicode
for file in Blocks.txt NormalizationTest.txt PropList.txt UnicodeData.txt; do
	fetch "$public/ucd/$file" "$target/ucd/$file"
done
fetch "$public/uca/allkeys.txt" "$target/uca/allkeys.txt"
fetch "$public/uca/CollationTest.zip" "$work/CollationTest.zip"
# The files named SHORT hold the same lines as the others, without comments.
unzip -q -o -j "$work/CollationTest.zip" '*_SHORT.txt' -d "$target/uca"
fetch https://www.unicode.org/license.txt data/unicode/LICENSE.txt

# A tag of CLDR has the form release-49-1.
tag=release-$(echo "$cldr" | tr . -)
target=data/cldr/$cldr
fetch "https://github.com/unicode-org/cldr/archive/refs/tags/$tag.tar.gz" "$work/cldr.tar.gz"
mkdir "$work/cldr"
tar -xzf "$work/cldr.tar.gz" -C "$work/cldr" --strip-components 1
rm -rf "$target"
mkdir -p "$target/uca" "$target/supplemental" "$target/bcp47"
cp -R "$work/cldr/common/collation" "$target/collation"
for file in \
	uca/CollationTest_CLDR_NON_IGNORABLE_SHORT.txt \
	uca/CollationTest_CLDR_SHIFTED_SHORT.txt \
	uca/FractionalUCA_SHORT.txt \
	uca/allkeys_CLDR.txt \
	supplemental/likelySubtags.xml \
	supplemental/supplementalData.xml \
	supplemental/supplementalMetadata.xml \
	bcp47/collation.xml
do
	cp "$work/cldr/common/$file" "$target/$file"
done
cp "$work/cldr/LICENSE" data/cldr/LICENSE.txt
