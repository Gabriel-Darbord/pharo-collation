# Speed and size

The numbers of this page were measured on Pharo 14, on an arm64 laptop with
macOS, in December 2026. Each time is the best of five runs. This measures them
again, in an image that has the group `Tests`:

```smalltalk
CollationBenchmark new report.
CollationBenchmark new sizes
```

## Sorting 100,000 names

Times in milliseconds. The names are made of syllables: plain ASCII, the same
with an accent in many of them, and Korean names of three characters.

| | ASCII | With accents | Korean |
| --- | --- | --- | --- |
| `sorted`, by code point | 33 | 99 | 88 |
| `sorted: Collator root` | 90 | 357 | 3,770 |
| `sorted: (Collator forLanguage: 'fr')` | 92 | 341 | 3,764 |
| `sorted: (Collator forLanguage: 'sv')` | 100 | 171 | 3,781 |
| `Collator root sorted: names`, with keys | 222 | 279 | 273 |
| ICU 79.1, root, comparing | 24 | 27 | 48 |
| ICU 79.1, root, with keys | 34 | 40 | 29 |

ICU is written in C++ and runs outside of Pharo. Its numbers are here for scale.
`scripts/compare/icu/sort-names.c` measures them.

**Take `sorted: aCollator` for most text, and `aCollator sorted: aCollection` for
long lists of text in Korean, or with a strength or an option that needs more
than the letters.**

## Why it is so

- A first comparison goes through both strings while their characters are
  ordinary: one letter, one weight. ASCII letters, most letters with an accent,
  Cyrillic, Greek, kana and Han are ordinary. It makes no object, and most pairs
  of strings differ in one of the first letters.
- When a character is not ordinary, the full comparison starts. It decomposes
  the strings and looks for contractions and expansions. It takes a few
  microseconds. A Korean syllable is not ordinary, because it decomposes into
  two or three letters. `œ`, `ß` and `æ` are not either in the root order. In
  Swedish some of them are letters, so Swedish is faster here.
- A key costs one pass over the string, and then two keys compare with a
  primitive of the virtual machine.

## Size in the image

| Object | Bytes |
| --- | --- |
| Packed data of the two root orders | 149,352 |
| Packed rules of all the languages | 962,816 |
| Tables of a root order, once in use | 1,565,584 |
| Swedish, added to the root order | 116,216 |
| Chinese by pinyin, added | 2,266,512 |
| Chinese by stroke, added | 3,879,968 |

An image that loads the project and sorts nothing holds only the packed data. The
group `Core` leaves the rules of the languages out.

## Time to load the tables

They are read once, at the first use. An image that is saved keeps them.

| Table | Milliseconds |
| --- | --- |
| Root order | 30 |
| Root order and Swedish | 44 |
| Root order and Chinese by pinyin | 142 |
| Root order and Chinese by stroke | 261 |

`Collator resetTables` forgets them. The next collator reads them again.
