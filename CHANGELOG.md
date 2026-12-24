# Changelog

## Unreleased

- The Unicode Collation Algorithm at Unicode 18.0.0, with the default table of
  Unicode (`Collator ducet`) and the root order of CLDR (`Collator root`).
- The orders of all the languages of CLDR 49.1, with their kinds
  (`Collator forLanguage:` and `forLanguage:kind:`).
- Your own rules, in the syntax of CLDR (`Collator forRules:`). A rule that
  cannot be read is an error with its place.
- The options: strength, shifted punctuation, case first, case level, accents
  from the end, numbers by value, order of the scripts.
- Sort keys (`keyOf:`), and the search of a string in a text without looking at
  accents or case (`intervalOf:in:`, `intervalsOf:in:`).
