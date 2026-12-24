# Languages

The rules are those of CLDR 49.1. A language has a **tag** and one or more
**kinds** of order.

## Tags

A tag is one of [BCP 47](https://www.rfc-editor.org/info/bcp47): a language,
then a script and a region if they matter, such as `fr`, `zh-Hant` or `de-AT`.
Case does not matter, and `_` is the same as `-`.

```smalltalk
#( 'öl' 'zu' 'ol' ) sorted: (Collator forLanguage: 'de'). "#('ol' 'öl' 'zu')"
#( 'öl' 'zu' 'ol' ) sorted: (Collator forLanguage: 'tr'). "#('ol' 'öl' 'zu')"
#( 'öl' 'zu' 'ol' ) sorted: (Collator forLanguage: 'sv-FI'). "#('ol' 'zu' 'öl')"
```

A tag can also give the kind and the options, after `-u-`:

| Key | Option of the collator | Example |
| --- | --- | --- |
| `co` | the kind | `de-u-co-phonebk` |
| `ks` | `strength:` | `fr-u-ks-level1` |
| `ka` | `shifted:` | `fr-u-ka-shifted` |
| `kv` | `maxVariable:` | `fr-u-ka-shifted-kv-symbol` |
| `kf` | `caseFirst:` | `da-u-kf-lower` |
| `kc` | `caseLevel:` | `fr-u-ks-level1-kc-true` |
| `kb` | `backwards:` | `fr-u-kb-true` |
| `kn` | `numeric:` | `fr-u-kn-true` |
| `kr` | `scriptOrder:` | `en-u-kr-grek-latn` |

Other keys say nothing about the order of strings, and they are ignored.
What is not a tag at all is a `CollationLanguageError`.

## Kinds

```smalltalk
#( 'Azur' 'Ärger' 'Adler' ) sorted: (Collator forLanguage: 'de'). "#('Adler' 'Ärger' 'Azur')"
#( 'Afrika' 'Ärger' 'Adler' ) sorted: (Collator forLanguage: 'de' kind: 'phonebook'). "#('Adler' 'Ärger' 'Afrika')"
#( 'cosa' 'chico' 'dama' ) sorted: (Collator forLanguage: 'es' kind: 'traditional'). "#('cosa' 'chico' 'dama')"
```

Among the kinds of CLDR are:

| Kind | Languages | Order |
| --- | --- | --- |
| `standard` | most | the usual order |
| `phonebook` | German | `ä` as `ae`, as in a phone book |
| `traditional` | Spanish, Swedish, Vietnamese and others | an older order, such as `ch` after `c` |
| `dictionary` | Sinhala | the order of dictionaries |
| `pinyin`, `zhuyin` | Chinese | by the sound |
| `stroke` | Chinese | by the number of strokes |
| `unihan` | Chinese, Japanese, Korean | by the radical |
| `search`, `searchjl` | many | to [search a text](usage.md#searching), not to sort |
| `emoji` | all | emoji in groups, as on a keyboard |
| `eor` | all | the European Ordering Rules |

An image lists what it has:

```smalltalk
CollationLanguages default languages includes: 'sv'. "true"
CollationLanguages default kindsOf: 'de'. "#('emoji' 'eor' 'phonebook' 'search' 'standard')"
```

The short names of BCP 47, `phonebk`, `trad`, `dict` and `gb2312`, are also
names of kinds.

## When there are no rules

A collator says which rules it has taken:

```smalltalk
(Collator forLanguage: 'fr') printString. "'a Collator of root standard'"
(Collator forLanguage: 'nb') printString. "'a Collator of no standard'"
(Collator forLanguage: 'zh-TW') printString. "'a Collator of zh stroke'"
```

The search goes in this order, as part 5 of
[UTS #35](https://www.unicode.org/reports/tr35/tr35-collation.html) says:

1. An old code becomes the code of today: `iw` is Hebrew, `he`.
2. For each kind to try, the language comes first, then its parents. The parent
   of `de_AT` is `de`. CLDR names a few other parents: that of `nb` is `no`.
   The last parent is `root`.
3. The kinds to try are the one that was asked for, `search` if it was a kind of
   search, the usual kind of the language, then `standard`.

The usual kind is `standard`, except for Chinese: `pinyin`, and `stroke` when
the script is traditional. A region that uses another script than the usual one
of the language says the script: `zh-TW` is `zh-Hant-TW`.

**A language that CLDR does not know has the root order, without an error.**
CLDR asks for this, and French shows why: the root order is right for it, so it
has no rules. But the name of a kind that no language has is an error,
because it is most often a spelling mistake. A kind that exists, but not for
this language, gives the usual order of the language.

## Choices of this project

- The Chinese kinds `pinyin`, `stroke` and `zhuyin` have the full rules of CLDR,
  with the rare characters. The short rules are the kinds `pinyin-short`,
  `stroke-short` and `zhuyin-short`.
- Rules that CLDR marks as proposed are not in the package. The tests read them.
- Rules with a name that begins with `private-` are only for other rules to
  import.
- The old kinds `big5han`, `direct`, `ducet`, `gb2312han` and `reformed` have no
  rules in CLDR any more. To ask for one is not an error, and it gives the usual
  order.
