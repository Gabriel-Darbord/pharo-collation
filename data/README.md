# The data of Unicode and CLDR

These files come from the Unicode Consortium. They are copies: nothing in them was changed.
The [Unicode License V3](https://www.unicode.org/license.txt) covers them, and not the MIT licence of this repository.
The licence is beside the files, in `unicode/LICENSE.txt` and `cldr/LICENSE.txt`.
It also covers the data that the generator makes from them, in the packages `Collation` and `Collation-Languages`.

`scripts/fetch-data.sh` downloads all of them:

```bash
scripts/fetch-data.sh 18.0.0 49.1
```

## `unicode/18.0.0`

The files of `ucd` come from `https://www.unicode.org/Public/18.0.0/ucd/`, those of `uca` from `https://www.unicode.org/Public/18.0.0/uca/`.

| File | What it gives |
| --- | --- |
| `ucd/UnicodeData.txt` | the decompositions, the combining classes, the decimal digits and the assigned characters |
| `ucd/PropList.txt` | the characters that are unified ideographs |
| `ucd/Blocks.txt` | the two blocks of ideographs that come first in the table of Unicode |
| `ucd/NormalizationTest.txt` | the test of the normalization forms |
| `uca/allkeys.txt` | the Default Unicode Collation Element Table |
| `uca/CollationTest_NON_IGNORABLE_SHORT.txt`, `uca/CollationTest_SHIFTED_SHORT.txt` | the test of the algorithm, from `CollationTest.zip` |

The archive of the test has each file twice, with comments and without. Both have the same strings in the same order. The files without comments are here.

## `cldr/49.1`

These files come from the repository [unicode-org/cldr](https://github.com/unicode-org/cldr), at the tag `release-49-1`.

| File | Where it is in CLDR | What it gives |
| --- | --- | --- |
| `collation/*.xml` | `common/collation` | the rules of the languages |
| `uca/allkeys_CLDR.txt` | `common/uca` | the root order: the generator checks that its weights are those of `allkeys.txt` |
| `uca/FractionalUCA_SHORT.txt` | `common/uca` | the groups of characters that can change places, the characters that need a text before them, and the Han characters by radical and stroke |
| `uca/CollationTest_CLDR_NON_IGNORABLE_SHORT.txt`, `uca/CollationTest_CLDR_SHIFTED_SHORT.txt` | `common/uca` | the test of the root order |
| `supplemental/supplementalMetadata.xml` | `common/supplemental` | the other names of a language |
| `supplemental/supplementalData.xml` | `common/supplemental` | the parents of a language |
| `supplemental/likelySubtags.xml` | `common/supplemental` | the script that a language and a region usually have |
| `bcp47/collation.xml` | `common/bcp47` | the short names of the kinds and of the options |

## `icu/79.1`

These are not files of Unicode. They hold strings that [ICU](https://icu.unicode.org) 79.1 has put in order: see `docs/testing.md`.
