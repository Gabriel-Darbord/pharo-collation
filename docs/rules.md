# Your own rules

`Collator forRules:` starts from the root order and moves the characters that
the rules name. The syntax is the one of CLDR, in part 5, section 3 of
[UTS #35](https://www.unicode.org/reports/tr35/tr35-collation.html#Rules).

```smalltalk
#( 'S' 'XL' 'M' 'L' ) sorted: (Collator forRules: '&a < S < M < L < XL'). "#('S' 'M' 'L' 'XL')"
#( 'čaj' 'cukr' 'dub' ) sorted: (Collator forRules: '&c < č <<< Č'). "#('cukr' 'čaj' 'dub')"
```

To start from a language, import it first:

```smalltalk
#( 'zebra' 'ärlig' 'Ø' ) sorted: (Collator forRules: '[import sv] &z < Ø'). "#('zebra' 'Ø' 'ärlig')"
```

An import needs the package `Collation-Languages`, which the default group
loads.

## Syntax

| Rule | Meaning |
| --- | --- |
| `&a` | go to the place of `a` |
| `&[before 1]a` | go right before `a`. The numbers 2 and 3 are the weaker differences |
| `&[first regular]` | go to a place that has a name |
| `< b` | put `b` after the last place, as another letter |
| `<< b` | the same, as another accent |
| `<<< b` | the same, as another case or variant |
| `<<<< b` | the same, with a difference at the fourth level |
| `= b` | give `b` the weights of the last place |
| `<* bcd` | the same as `< b < c < d` |
| `<* b-d` | the same, with a range |
| `ch` | several characters that count as one |
| `h \| c` | `c`, when `h` is before it |
| `x / e` | `x`, with the weights of `e` after its own |
| `'<'`, `\<` | a character without its meaning in the syntax |
| `\u00E4`, `\U0001F600` | a character by its code point |
| `# text` | a comment, to the end of the line |

ASCII punctuation needs quotes or `\`. Spaces between the parts of a rule do
not count.

The places with a name are `first` or `last`, then `tertiary ignorable`,
`secondary ignorable`, `primary ignorable`, `variable`, `regular`, `implicit` or
`trailing`.

## Options

| Option | Same as |
| --- | --- |
| `[strength 1]` to `[strength 4]`, `[strength I]` | `strength:` |
| `[alternate shifted]`, `[alternate non-ignorable]` | `shifted:` |
| `[maxVariable punct]` | `maxVariable:` |
| `[caseFirst upper]` | `caseFirst:` |
| `[caseLevel on]` | `caseLevel:` |
| `[backwards 2]` | `backwards:` |
| `[numericOrdering on]` | `numeric:` |
| `[reorder Grek Cyrl]` | `scriptOrder:` |
| `[import de-u-co-phonebk]` | the rules of another language |
| `[suppressContractions [а-я]]` | forgets the contractions that begin with these characters |

`[normalization on]` and `[optimize [a-z]]` are read, and change nothing:
strings are always normalized, and `optimize` asks for speed and for no other
order.

## Errors

A rule that cannot be read or applied is a `CollationRuleError`. No rule is left
out. The text of the error says where the rule is, with `>>>` before the place:

```smalltalk
[ Collator forRules: '&a < b < [caseFirst uper]' ] on: CollationRuleError do: [ :error | error messageText ]. "'Characters are missing, at character 10 of the rules: &a < b < >>>[caseFirst uper]'"
[ Collator forRules: '&a < b' , ' &[before 2]c < d' ] on: CollationRuleError do: [ :error | error place position ]. "21"
```

When the rule is in a text that another one imports, the error names the
language of that text.
