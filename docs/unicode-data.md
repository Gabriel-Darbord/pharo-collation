# Unicode data

## Versions

Unicode and CLDR go together: the root order of a release of CLDR is made for
one version of Unicode. The generator writes both versions in the class
`CollationRootData`, and no other class names them:

```smalltalk
CollationRootData unicodeVersion. "'18.0.0'"
CollationRootData cldrVersion. "'49.1'"
```

## Files

`data/` holds the files that the generator and the tests read, unchanged, in one
directory for each version. [data/README.md](../data/README.md) says where each
of them comes from and what it gives. They are under the Unicode License V3.

An image that uses this project needs none of them.

## What the generator writes

- `CollationDataGenerator` writes `CollationRootData`: the weights, the
  decompositions, the groups that can change places, the ranges of the
  characters that get a made weight, and the ranges of the marks.
- `CollationLanguagesGenerator` writes `CollationLanguageData`: the rules of
  each language and what is needed to find a language by its name.

The data is a string in a method: numbers written one after another,
compressed with gzip, in base64. Only the ranges of the marks are plain numbers.
[Speed and size](performance.md) gives the size in the image and the time to
load.

This makes all of it again, in an image that has the group `Generator`:

```smalltalk
(CollationDataGenerator on: 'data' asFileReference unicode: '18.0.0' cldr: '49.1') generate.
(CollationLanguagesGenerator on: 'data' asFileReference cldr: '49.1') generate.
Collator resetTables
```

A test reads the files again and compares them with the data in the image. The
compressed strings can differ from one version of Pharo to another, because
their gzip is not the same. The data inside them does not differ. The strings of
this repository were written with Pharo 14.

## One table for two orders

The table of Unicode and the root order of CLDR give the same weights to the
same characters. They differ in these points only:

- `shifted:` ignores spaces and punctuation in both. The table of Unicode also
  marks symbols such as `+` for this, and CLDR does not.
- The two have different contractions for the middle dot after `l`, and CLDR
  has weights that depend on the character before.
- In a few characters, CLDR joins two accents into one weight.

So the image has one packed table with these differences beside it. The
generator stops with an error when a new version brings another difference.

A weight is not the number of the file. Each primary weight becomes its rank,
with free room after it. The rules of a language put new letters in this room,
and the weights of the root order never change.

Characters without a line in the table get a weight from their code point, as
section 10.1 of UTS #10 says: Han, Tangut, Nushu, Khitan, and what is not
assigned.

## Moving to another version

1. Download the files: `scripts/fetch-data.sh <Unicode version> <CLDR release>`.
2. Run the two generators on the new versions, and export the packages.
3. Read the section "Modifications" of UTS #10 and of part 5 of UTS #35, and
   change the code where the rules have changed.
4. Change the paths in `CollationDataFiles` and in `scripts/compare/icu`. Make
   the lists of ICU again with a version of ICU that has the same data:
   see [Tests](testing.md).
5. Run the tests.
6. Remove the files of the old versions, and change the versions in the README,
   in these pages and in `data/README.md`.
