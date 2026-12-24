# Tests

```smalltalk
Metacello new
	baseline: 'Collation';
	repository: 'github://Gabriel-Darbord/pharo-collation:main/src';
	load: 'Tests'
```

The package `Collation-Tests` reads the files in `data/`. It finds them beside
the source that Iceberg or Metacello loaded. When they are elsewhere, say where:
see the comment of `CollationDataFiles`.

## Official files

`CollationOfficialFilesTest` runs four files, two of Unicode and two of CLDR.
Each has more than 200,000 strings in their order, and each string must sort at
or after the one before it.

| File | Collator |
| --- | --- |
| `CollationTest_NON_IGNORABLE` | `ducet`, punctuation kept |
| `CollationTest_SHIFTED` | `ducet`, punctuation shifted |
| `CollationTest_CLDR_NON_IGNORABLE` | `root`, punctuation kept |
| `CollationTest_CLDR_SHIFTED` | `root`, punctuation shifted |

No line is left out. The [page of the tests](https://www.unicode.org/reports/tr10/#Test)
lets a program skip the lines with a lone surrogate. Pharo can hold one in a
string, so these lines run too. The strength is `identical`: the code points, in
the form D, decide between strings that are equal at the four levels.

`CollationNormalizerTest` runs `NormalizationTest.txt` for the form D, the one
that collation uses.

Other tests read all the rules of CLDR, with those that are only proposed, and
check that the data in the image is that of the files.

## Comparison with ICU

[ICU](https://icu.unicode.org) is the library that most browsers and systems use
to sort text. The official files say nothing about languages, so
`CollationIcuTest` compares with ICU 79.1:

- each kind of each language: strings made from the letters of its rules, and
  random strings of the scripts of these letters;
- the options, alone and together;
- the rules that ICU chooses for the name of a language.

The test compares the order, and also the level of each difference: that two
strings differ by an accent and not by a letter. It checks that the sort keys
give the same answer.

**The version matters.** ICU 79.1 names its data CLDR 49.0. The files of
collation are the same in the releases 49 and 49.1 of CLDR: Git has the same
hash for `common/collation`, `common/uca`, `common/supplemental` and
`common/bcp47`. `scripts/compare/icu/make.sh` refuses any other version of ICU.
The ICU in a browser, in Node.js or in a system often has other data.

The lists in `data/icu/79.1` are short, to keep the repository small. This makes
long ones, with 6,000 strings for each language and for each set of options:

```bash
scripts/compare/icu/make.sh <directory of ICU 79.1> /tmp/lists 6000 6000
```

The program sorts strings with ICU and writes neighbours, so 6,000 strings are
5,999 pairs. The environment variable `COLLATION_ICU_LISTS` tells the test to
read these lists. The workflow `optional.yml` does all this.

### How the lists are made

- ICU leaves a few kinds out of its data, and has the short rules of Chinese
  only. For these, ICU reads the rules of the files of CLDR.
- Strings are sorted by the sort keys of ICU, and not by its function that
  compares two strings. For some strings the two do not agree in ICU itself.
- ICU gets each string in the normalization form D. UTS #10 says to decompose
  first (section 7.1, step S1.1). For a few strings of the lists, ICU gives another key
  to the composed form than to the decomposed one, even with its normalization
  on.

### Differences

There is no difference in the order. The choice of the rules for a name differs
in three cases:

| Name | Here | ICU 79.1 | Why |
| --- | --- | --- | --- |
| `aa`, `bal`, `cu`, `dz`, `sgs`, `ssy`, `vo`, `wae`, and the kinds `de` `eor` and `cs` `digits-after` | the rules of CLDR | the root order | ICU leaves these rules out of its data |
| `tl`, `cmn`, `ji` | the rules of `fil`, `zh`, `yi` | the root order | CLDR lists these as other names of a language, and ICU does not follow them here |
| `ja_JP_JP` | an error | the rules of `ja` | it is no tag of BCP 47 |

Numbers of more than 254 digits, with `numeric:`, compare by their value here.
ICU cuts them in pieces of 254 digits.

## Examples

`CollationExamplesTest` runs the examples of the class comments, of the README
and of these pages. A line that ends with a comment is checked against the
result.
