# Collation

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/Pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-collation/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-collation/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Collation compares, sorts and searches Pharo strings the way each language
does. `é` is beside `e` in French, `ä` is beside `a` in German, and `ä` is
after `z` in Swedish.

It follows the [Unicode Collation Algorithm](https://www.unicode.org/reports/tr10/)
at Unicode 18.0.0, with the orders of all the languages of
[CLDR](https://cldr.unicode.org) 49.1. It passes every line of the official
tests of both. It is written in Pharo only, and needs no other project, no
network and no data file.

## Example

A collator is a sort block:

```smalltalk
| names |
names := #( 'Zoé' 'cote' 'côte' 'Eric' 'zebra' 'été' 'coté' 'Ångström' ).
names sorted. "#('Eric' 'Zoé' 'cote' 'coté' 'côte' 'zebra' 'Ångström' 'été')"
names sorted: (Collator forLanguage: 'fr'). "#('Ångström' 'cote' 'coté' 'côte' 'Eric' 'été' 'zebra' 'Zoé')"
names sorted: (Collator forLanguage: 'sv'). "#('cote' 'coté' 'côte' 'Eric' 'été' 'zebra' 'Zoé' 'Ångström')"
```

It also compares two strings, sorts numbers by their value, and finds a word
without looking at accents or case:

```smalltalk
| french |
french := Collator forLanguage: 'fr'.
french collate: 'été' with: 'zebra'. "-1"
#( 'file10' 'file2' ) sorted: (Collator root numeric: true; yourself). "#('file2' 'file10')"
french strength: #primary.
(french intervalOf: 'ete' in: 'Un bel Été') asArray. "#(8 9 10)"
```

## Load

```smalltalk
Metacello new
	baseline: 'Collation';
	repository: 'github://Gabriel-Darbord/pharo-collation:main/src';
	load
```

To load the algorithm and the root order without the rules of the languages,
add `load: 'Core'` in place of `load`. A language is read when a program first
asks for it.

`String` keeps its own `<` and `sorted`: this project adds no method to the
classes of Pharo.

## What it does not cover

- It does not guess the language of a text. A program says which one it wants,
  or takes `Collator root`.
- It does not change `String`, `sorted` or the tools of Pharo.
- It does not know dictionaries. Japanese words sort by their characters, not
  by the way to read them, and Chinese by the one usual reading of each
  character.
- A sort key is right for one version of the data. Keys that a program stored
  must be made again after a change of version.
- It sorts and searches text only. It gives no names of languages and no
  formats of dates or numbers.

## Why not pharo-unicode

[pharo-unicode](https://github.com/pharo-contributions/pharo-unicode) already
has an implementation of the algorithm, so this work began there. At the commit
`90efb84`, on Pharo 14, with the table and the tests of Unicode 18.0.0:

| Official test | Lines | Out of order |
| --- | --- | --- |
| `CollationTest_NON_IGNORABLE` | 212,066 | 3 |
| `CollationTest_SHIFTED` | 212,066 | 54 |

The 3 lines are the places where the ideographs of a script begin. That code
makes weights for Han characters, but none for the other scripts that need
them, such as Tangut and Khitan. The other 51 have a punctuation character with
two or more marks after it.

Collation is new code, because the tables of pharo-unicode hold the weights of
the default table as they are. The rules of a language need room between two
weights, a text before a character, the case of a weight, and scripts that
change places. Each of these changes the table and all that reads it. No code
was copied.

## Documentation

- [Using a collator](docs/usage.md): comparing, options, sort keys, searching
- [Languages](docs/languages.md): names, kinds of order, and what happens when
  a language has no rules
- [Your own rules](docs/rules.md): the syntax and the errors
- [Unicode data](docs/unicode-data.md): the files, the tables, and how to move
  to another version
- [Speed and size](docs/performance.md): measures, and how to repeat them
- [Tests](docs/testing.md): the official files, and the comparison with ICU
- [Changelog](CHANGELOG.md)

## Licence

The code is under the [MIT licence](LICENSE). The files in `data/unicode` and
`data/cldr`, and the tables and rules made from them, are data of Unicode, Inc.
under the [Unicode License V3](data/unicode/LICENSE.txt). The page
[data/README.md](data/README.md) says where each file comes from.
