# Using a collator

## Which one to take

| Message to `Collator` | Order |
| --- | --- |
| `forLanguage: 'fr'` | the order of a language, see [Languages](languages.md) |
| `forLanguage: 'de' kind: 'phonebook'` | another order of the same language |
| `root` | the root order of CLDR, for strings of no language in particular |
| `ducet` | the default table of Unicode, with the punctuation shifted |
| `forRules: '&a < b'` | the root order with [your own rules](rules.md) |

`root` and `ducet` give letters the same order. They differ in the treatment
of punctuation and symbols: `root` keeps them as characters that count, before
the digits.

Each message answers a new collator, and its options are its own. The tables
are shared, so to ask again for the same language costs little.

## Sorting

A collator is a `SortFunction`. It goes where Pharo takes a sort block, and it
combines with other sort functions:

```smalltalk
| swedish |
swedish := Collator forLanguage: 'sv'.
#( 'Örjan' 'Zara' 'Åsa' ) sorted: swedish. "#('Zara' 'Åsa' 'Örjan')"
#( 'Örjan' 'Zara' 'Åsa' ) sorted: swedish reversed. "#('Örjan' 'Åsa' 'Zara')"
#( 'Örjan' nil 'Åsa' ) sorted: swedish undefinedFirst. "#(nil 'Åsa' 'Örjan')"
```

`sorted:` compares the strings two at a time. `Collator>>sorted:` first makes a
key for each string and sorts the keys. The result is the same. It is faster
for text such as Korean, and slower for plain ASCII:
see [Speed and size](performance.md). `sorted:by:` sorts any objects by a
string that a block gives.

```smalltalk
| collator |
collator := Collator forLanguage: 'de'.
collator sorted: #( 'Zug' 'Äpfel' 'Apfel' ). "#('Apfel' 'Äpfel' 'Zug')"
collator sorted: { 2 -> 'Öl'. 1 -> 'Obst' } by: [ :each | each value ]. "{1->'Obst'. 2->'Öl'}"
```

## Comparing

`collate:with:` answers -1, 0 or 1. `is:equalTo:` answers whether nothing that
counts is different.

```smalltalk
| collator |
collator := Collator root.
collator collate: 'resume' with: 'résumé'. "-1"
collator strength: #primary.
collator is: 'resume' equalTo: 'Résumé'. "true"
```

Two strings that Unicode calls equivalent are equal: `é` as one character, and
`e` with the mark after it.

Zero does not mean the same string. To give a fixed order to strings that differ
only in characters without a weight, take the strength `identical`.

## Options

Send an option to the collator before its first use. Do not change the options
of a collator while a collection is sorted with it.

| Option | Values | What it does |
| --- | --- | --- |
| `strength:` | `primary`, `secondary`, `tertiary`, `quaternary`, `identical` | the last difference that counts: the letter, the accent, the case and the variant, the shifted punctuation, the code points |
| `shifted:` | Boolean | `true` ignores punctuation and spaces, or lets them count only at the strength `quaternary` |
| `maxVariable:` | `space`, `punct`, `symbol`, `currency` | the last group that `shifted:` changes |
| `caseFirst:` | `off`, `lower`, `upper` | the case that comes first |
| `caseLevel:` | Boolean | `true` lets the case count by itself, also at the strength `primary` |
| `backwards:` | Boolean | `true` compares accents from the end, as in the French of Canada |
| `numeric:` | Boolean | `true` compares numbers by their value |
| `scriptOrder:` | names of scripts and groups | the scripts that come first |

```smalltalk
#( 'b' 'A' 'a' 'B' ) sorted: (Collator root caseFirst: #upper; yourself). "#('A' 'a' 'B' 'b')"
#( 'v1.10' 'v1.9' ) sorted: (Collator root numeric: true; yourself). "#('v1.9' 'v1.10')"
#( 'coop' 'co-op' 'cop' ) sorted: (Collator root shifted: true; strength: #quaternary; yourself). "#('co-op' 'coop' 'cop')"
#( 'alpha' 'бета' 'γάμμα' ) sorted: (Collator root scriptOrder: #( 'Cyrl' 'Grek' ); yourself). "#('бета' 'γάμμα' 'alpha')"
```

A script has its code of four letters from ISO 15924. The groups are `space`,
`punct`, `symbol`, `currency` and `digit`. `others` stands for all the scripts
that the list does not name.

`numeric:` looks at whole numbers of any length. It knows the decimal digits of
all scripts. It does not know signs, decimals or thousands: `1.10` is a 1, a
full stop and a 10.

## Sort keys

`keyOf:` answers a `CollationKey`, which holds bytes. Two keys compare as the
strings do. A program can store the bytes and let a database sort by them.

```smalltalk
| collator key |
collator := Collator forLanguage: 'fr'.
key := collator keyOf: 'été'.
key < (collator keyOf: 'étude'). "true"
key = (CollationKey fromBytes: key bytes). "true"
```

Only keys of the same rules and the same options sort together. Store the two
versions beside the keys, and make the keys again when they change:

```smalltalk
CollationRootData unicodeVersion. "'18.0.0'"
CollationRootData cldrVersion. "'49.1'"
```

The keys of this project are not those of ICU: they give the same order with
other bytes.

## Searching

`intervalOf:in:` answers the first place of a string in a text, or nil.
`intervalsOf:in:` answers all of them. The places are those of the text as it
was given, so `copyFrom:to:` takes them.

```smalltalk
| collator text place |
collator := (Collator forLanguage: 'fr') strength: #primary; yourself.
text := 'Les ÉTÉS et les hivers'.
place := collator intervalOf: 'été' in: text.
text copyFrom: place first to: place last. "'ÉTÉ'"
(collator intervalsOf: 'les' in: text) size. "2"
```

A place never cuts a letter from its accents, or from any other mark without a
primary weight, such as the anusvara of Devanagari. It does not cut what the
language takes as one letter: in Slovak, `h` is not found in `ch`.

Some marks have the primary weight of a letter: most vowel signs of the scripts
of India, for example. A place can end before such a mark, as in ICU. A place
begins with a mark only where the text begins with it.

Each call reads the text from its beginning. To find all the places, use
`intervalsOf:in:`.

To look for the same string in many texts, keep the search:

```smalltalk
| search |
search := (Collator root strength: #primary; yourself) searchFor: 'cafe'.
#( 'Un café' 'Un thé' 'CAFES' ) select: [ :each | (search intervalIn: each) isNotNil ]. "#('Un café' 'CAFES')"
```

Many languages have a kind `search`, made for this use. It is not taken unless
a program asks for it: `Collator forLanguage: 'de' kind: 'search'`.
