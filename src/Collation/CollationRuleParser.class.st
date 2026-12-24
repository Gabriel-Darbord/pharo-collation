"
I read the rules of a language, in the syntax of UTS #35, part 5, section 3, and I tell a `CollationTailoring` what each of them says. What I cannot read is a `CollationRuleError` with its place.

| Rule | Meaning |
| --- | --- |
| `&a` | go to the place of a |
| `&[before 1]a` | go right before a; 2 and 3 are the weaker differences |
| `&[first regular]` | go to a place that has a name |
| `< b`, `<< b`, `<<< b`, `<<<< b` | put b after the last place, with a difference at the level 1, 2, 3 or 4 |
| `= b` | give b the weights of the last place |
| `<* b-dx` | the same as `< b < c < d < x` |
| `ch` | several characters that count as one |
| `h | c` | c, when h is before it |
| `x / e` | x, with the weights of e after its own |
| `'x'`, `\-` | characters without their meaning in the syntax |
| `\u00E4`, `\U0001F600` | a character by its code point |
| `# text` | a comment, to the end of the line |
| `[import de-u-co-phonebk]` | the rules of another language |
| `[reorder Grek digit]`, `[caseFirst upper]`, ... | options |

```smalltalk
| tailoring collator |
tailoring := CollationTailoring new.
CollationRuleParser parse: '&c < č <<< Č' for: tailoring.
collator := Collator on: tailoring finish options: tailoring options.
collator collate: 'č' with: 'cz'. ""1""
```

rules: the text.
position: the index of the character that I read next.
start: where the rule that I read begins.
source: the language tag of the rules, when others import them.
tailoring: what I tell the rules to.
"
Class {
	#name : 'CollationRuleParser',
	#superclass : 'Object',
	#instVars : [
		'rules',
		'position',
		'start',
		'source',
		'tailoring'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'printing' }
CollationRuleParser class >> codePointName: anInteger [

	^ 'U+' , (anInteger printPaddedWith: $0 to: 4 base: 16)
]

{ #category : 'instance creation' }
CollationRuleParser class >> parse: aString for: aTailoring [

	self parse: aString for: aTailoring source: nil
]

{ #category : 'instance creation' }
CollationRuleParser class >> parse: aString for: aTailoring source: aTag [

	(self basicNew setRules: aString tailoring: aTailoring source: aTag) parse
]

{ #category : 'reading characters' }
CollationRuleParser >> atEnd [

	^ position > rules size
]

{ #category : 'reading characters' }
CollationRuleParser >> beginsWithMark: aString [

	^ (CollationNormalizer default combiningClassOf: (CollationNormalizer default normalize: aString) first asInteger) > 0
]

{ #category : 'reading rules' }
CollationRuleParser >> checkListed: codePoint from: first [
	"first is where the text with the character begins."

	| string |
	string := String with: (Character value: codePoint).
	((self isOutsideRules: codePoint) or: [
		 (CollationNormalizer default normalize: string) ~~ string or: [ self beginsWithMark: string ] ]) ifTrue: [
			self failAt: first with: ('A list cannot have {1}: it is a mark, or it can be decomposed, or no rule can move it' format:
					 { (self class codePointName: codePoint) }) ]
]

{ #category : 'errors' }
CollationRuleParser >> fail: aString [
	"The rule that begins at the current start is wrong."

	^ CollationRuleError signal: aString at: self place
]

{ #category : 'errors' }
CollationRuleParser >> fail: aString with: aValue [

	^ self fail: (aString format: { aValue })
]

{ #category : 'errors' }
CollationRuleParser >> failAt: anIndex with: aString [

	^ CollationRuleError signal: aString at: (CollationRulePlace rules: rules position: anIndex source: source)
]

{ #category : 'errors' }
CollationRuleParser >> failHere: aString [

	^ self failAt: position with: aString
]

{ #category : 'reading options' }
CollationRuleParser >> import: aTag [

	| imported |
	aTag ifEmpty: [ self fail: 'The name of the rules to import is missing' ].
	imported := [ CollationRuleSource current rulesForImport: aTag ifAbsent: [ self fail: 'No rules have the name {1}' with: aTag ] ]
		            on: CollationLanguageError
		            do: [ :error | self fail: error messageText ].
	self class parse: imported for: tailoring source: aTag.
	tailoring parser: self
]

{ #category : 'reading text' }
CollationRuleParser >> isAtCodePoint [
	"Answer whether the character \ begins \uXXXX or \UXXXXXXXX."

	^ 'uU' includes: (rules at: position + 1 ifAbsent: [ $  ])
]

{ #category : 'reading rules' }
CollationRuleParser >> isOutsideRules: codePoint [
	"Surrogates, U+FFFD, U+FFFE and U+FFFF have a place that no rule can change."

	^ (codePoint between: 16rD800 and: 16rDFFF) or: [ codePoint between: 16rFFFD and: 16rFFFF ]
]

{ #category : 'reading characters' }
CollationRuleParser >> isSpace: aCharacter [
	"The spaces of a syntax of Unicode, with the two marks that change the direction of the text."

	| codePoint |
	codePoint := aCharacter asInteger.
	^ codePoint = 32 or: [
		  (codePoint between: 9 and: 13) or: [
			  codePoint > 16r84 and: [ #( 16r85 16r200E 16r200F 16r2028 16r2029 ) includes: codePoint ] ] ]
]

{ #category : 'reading characters' }
CollationRuleParser >> isSyntax: aCharacter [
	"ASCII signs have a meaning, or keep the right to have one. Quotes and \ do not end a text."

	| codePoint |
	codePoint := aCharacter asInteger.
	^ (codePoint between: 16r21 and: 16r7E) and: [ aCharacter isAlphaNumeric not and: [ aCharacter ~= $' and: [ aCharacter ~= $\ ] ] ]
]

{ #category : 'reading characters' }
CollationRuleParser >> next [

	| character |
	character := rules at: position.
	position := position + 1.
	^ character
]

{ #category : 'reading rules' }
CollationRuleParser >> parse [

	tailoring parser: self.
	[
		self skipSpace.
		self atEnd ] whileFalse: [
			start := position.
			self peek
				caseOf: {
						([ $& ] -> [ self readChain ]).
						([ $[ ] -> [ self readSetting ]).
						([ $@ ] -> [
							 position := position + 1.
							 tailoring options backwards: true ]).
						([ $! ] -> [ position := position + 1 ]) }
				otherwise: [ self fail: 'A rule begins with a reset (&) or an option in brackets' ] ]
]

{ #category : 'reading characters' }
CollationRuleParser >> peek [
	"Answer nil at the end."

	^ rules at: position ifAbsent: nil
]

{ #category : 'reading text' }
CollationRuleParser >> peekWordsAfterBracket [
	"Answer the text up to the next bracket, with one space between words."

	| end words |
	end := (position + 1 to: rules size) detect: [ :index | '[]' includes: (rules at: index) ] ifNone: [ rules size + 1 ].
	words := (rules copyFrom: position + 1 to: end - 1) splitOn: [ :each | self isSpace: each ].
	^ ' ' join: (words reject: [ :each | each isEmpty ]) asArray
]

{ #category : 'accessing' }
CollationRuleParser >> place [
	"Where the current rule is."

	^ CollationRulePlace rules: rules position: start source: source
]

{ #category : 'reading text' }
CollationRuleParser >> readBracketWords [
	"Read [some words], and answer the words with one space between them."

	| words |
	words := self peekWordsAfterBracket.
	position := rules indexOf: $] startingAt: position ifAbsent: [ self failHere: 'The bracket ] is missing' ].
	(rules copyFrom: start + 1 to: position - 1) = '' ifTrue: [ self fail: 'The brackets are empty' ].
	position := position + 1.
	^ words
]

{ #category : 'reading rules' }
CollationRuleParser >> readChain [
	"Read a reset and the relations after it."

	| before isFirst level |
	before := self readReset.
	isFirst := true.
	[
		self skipSpace.
		start := position.
		(level := self readOperator) isNil ] whileFalse: [
			| isStarred |
			before ifNotNil: [
					(isFirst and: [ level ~= before ]) ifTrue: [
						self fail: 'The first relation after [before {1}] has another level' with: before ].
					level < before ifTrue: [ self fail: 'A relation after [before {1}] is stronger than it' with: before ] ].
			isStarred := level < 6 and: [ self peek = $* ].
			isStarred
				ifTrue: [
						position := position + 1.
						self readCharactersAt: level ]
				ifFalse: [ self readRelationAt: level ].
			isFirst := false ].
	isFirst ifTrue: [ self fail: 'No relation follows the reset' ]
]

{ #category : 'reading rules' }
CollationRuleParser >> readCharactersAt: level [
	"Read a list of characters, where a sign - stands for those between two others."

	| last |
	self skipSpace.
	[
		| characters first |
		first := position.
		characters := self readText.
		characters ifEmpty: [ self failHere: 'A list has no character here' ].
		characters do: [ :each | self checkListed: each asInteger from: first ].
		last ifNotNil: [
				| end |
				end := characters first asInteger.
				end < last ifTrue: [ self failAt: first with: 'A range ends before it starts' ].
				(characters size = 1 and: [ self peek = $- ]) ifTrue: [ self failHere: 'The end of a range cannot start another one' ].
				last + 1 to: end - 1 do: [ :each |
						self checkListed: each from: first.
						tailoring relate: each at: level ] ].
		characters do: [ :each | tailoring relate: each asInteger at: level ].
		last := characters last asInteger.
		self peek = $- ] whileTrue: [ position := position + 1 ]
]

{ #category : 'reading text' }
CollationRuleParser >> readEscape [

	| size digits |
	self isAtCodePoint ifFalse: [
			position := position + 1.
			self atEnd ifTrue: [ self failHere: 'A character is missing after \' ].
			^ self next ].
	size := (rules at: position + 1) = $u
		        ifTrue: [ 4 ]
		        ifFalse: [ 8 ].
	digits := rules copyFrom: position + 2 to: (position + 1 + size min: rules size).
	(digits size = size and: [
		 (digits allSatisfy: [ :each | each digitValue between: 0 and: 15 ]) and: [ (Integer readFrom: digits base: 16) <= 16r10FFFF ] ])
		ifFalse: [ self failHere: 'This is no code point' ].
	position := position + 2 + size.
	^ Character value: (Integer readFrom: digits base: 16)
]

{ #category : 'reading rules' }
CollationRuleParser >> readOperator [
	"Answer the level of the difference, 5 for none, or nil when no relation is here."

	| level |
	self peek = $< ifTrue: [
			level := 0.
			[ level < 4 and: [ self peek = $< ] ] whileTrue: [
					level := level + 1.
					position := position + 1 ].
			^ level ].
	level := #( $; 2 $, 3 $= 5 ) indexOf: self peek.
	level = 0 ifTrue: [ ^ nil ].
	position := position + 1.
	^ #( $; 2 $, 3 $= 5 ) at: level + 1
]

{ #category : 'reading text' }
CollationRuleParser >> readQuotedTextOn: aStream [
	"Two apostrophes stand for one, inside the quotes and outside."

	| first |
	first := position.
	position := position + 1.
	self peek = $' ifTrue: [
			aStream nextPut: self next.
			^ self ].
	[
		self atEnd ifTrue: [ self failAt: first with: 'The second quote is missing' ].
		self peek ~= $' or: [ (rules at: position + 1 ifAbsent: nil) = $' ] ] whileTrue: [
			self peek = $' ifTrue: [ position := position + 1 ].
			(self peek = $\ and: [ self isAtCodePoint ])
				ifTrue: [ aStream nextPut: self readEscape ]
				ifFalse: [ aStream nextPut: self next ] ].
	position := position + 1
]

{ #category : 'reading rules' }
CollationRuleParser >> readRelationAt: level [

	| prefix string extension |
	prefix := ''.
	extension := ''.
	string := self readString.
	self peek = $| ifTrue: [
			position := position + 1.
			prefix := string.
			string := self readString.
			{
				prefix.
				string } do: [ :each |
				(self beginsWithMark: each) ifTrue: [ self fail: 'The text before and after | cannot begin with a mark' ] ] ].
	self peek = $/ ifTrue: [
			position := position + 1.
			extension := self readString ].
	tailoring
		relateAt: level
		prefix: prefix
		string: string
		extension: extension
]

{ #category : 'reading rules' }
CollationRuleParser >> readReset [
	"Answer the level of a [before], or nil."

	| before |
	position := position + 1.
	self skipSpace.
	(self peek = $[ and: [ self peekWordsAfterBracket beginsWith: 'before' ]) ifTrue: [
			| words |
			words := self readBracketWords.
			before := #( 'before 1' 'before 2' 'before 3' ) indexOf: words.
			before = 0 ifTrue: [ self fail: 'The level after before is 1, 2 or 3' ].
			self skipSpace ].
	self atEnd ifTrue: [ self failHere: 'A reset has no place' ].
	self peek = $[
		ifTrue: [ tailoring resetToPosition: self readBracketWords ]
		ifFalse: [ tailoring resetTo: self readString ].
	before ifNotNil: [ tailoring before: before ].
	^ before
]

{ #category : 'reading options' }
CollationRuleParser >> readSet [
	"Read a set of characters, such as [abx-z]. A sign - at the start or at the end stands for itself. The other forms of a set in Unicode are an error."

	| result last |
	self peek = $[ ifFalse: [ self failHere: 'A set of characters begins with [' ].
	position := position + 1.
	result := OrderedCollection new.
	[
		self skipSpace.
		self peek = $] ] whileFalse: [
			self peek = $-
				ifTrue: [
						position := position + 1.
						self skipSpace.
						(result isEmpty or: [ self peek = $] ])
							ifTrue: [ result add: $- asInteger ]
							ifFalse: [ result addAll: (self readSetRangeAfter: last) ].
						last := nil ]
				ifFalse: [
						last := self readSetCharacter.
						result add: last ] ].
	position := position + 1.
	^ result
]

{ #category : 'reading options' }
CollationRuleParser >> readSetCharacter [

	self peek = $\ ifTrue: [ ^ self readEscape asInteger ].
	(self atEnd or: [ '[]&^:{}$-' includes: self peek ]) ifTrue: [ self failHere: 'This is not a character of a set' ].
	^ self next asInteger
]

{ #category : 'reading options' }
CollationRuleParser >> readSetRangeAfter: first [
	"Answer the characters of a range that come after its first one. first is nil after another range, or after a sign - that stands for itself."

	| place last |
	first ifNil: [ self failHere: 'No character starts this range' ].
	place := position.
	last := self readSetCharacter.
	last > first ifFalse: [ self failAt: place with: 'A range has to end after its start' ].
	^ first + 1 to: last
]

{ #category : 'reading options' }
CollationRuleParser >> readSetting [

	| words name value |
	words := self peekWordsAfterBracket.
	name := words copyUpTo: $ .
	(#( 'optimize' 'suppressContractions' ) includes: name) ifTrue: [ ^ self readSettingWithSet: name ].
	words := self readBracketWords.
	value := (words allButFirst: name size) trimBoth.
	name = 'import' ifTrue: [ ^ self import: value ].
	[
		name = 'reorder'
			ifTrue: [ tailoring reorder: (value substrings: ' ') ]
			ifFalse: [ tailoring options ruleOption: name value: value ] ]
		on: CollationOptionError
		do: [ :error | self fail: (error messageText trimRight: [ :each | each = $. ]) ]
]

{ #category : 'reading options' }
CollationRuleParser >> readSettingWithSet: aName [
	"The option optimize asks for no other order, so there is nothing to do."

	| set |
	self
		next;
		skipSpace.
	position := position + aName size.
	self skipSpace.
	set := self readSet.
	self skipSpace.
	self peek = $] ifFalse: [ self failHere: 'The bracket ] is missing' ].
	position := position + 1.
	aName = 'optimize' ifFalse: [ tailoring suppressContractionsOf: set ]
]

{ #category : 'reading text' }
CollationRuleParser >> readString [

	| string |
	self skipSpace.
	string := self readText.
	string ifEmpty: [ self failHere: 'Characters are missing' ].
	self skipSpace.
	^ string
]

{ #category : 'reading text' }
CollationRuleParser >> readText [
	"Read characters up to a space, or to a character that has a meaning in the syntax."

	| first result |
	first := position.
	result := WideString streamContents: [ :stream |
			          [ self atEnd or: [ (self isSyntax: self peek) or: [ self isSpace: self peek ] ] ] whileFalse: [
					          self peek
						          caseOf: {
								          ([ $' ] -> [ self readQuotedTextOn: stream ]).
								          ([ $\ ] -> [ stream nextPut: self readEscape ]) }
						          otherwise: [ stream nextPut: self next ] ] ].
	result
		detect: [ :each | self isOutsideRules: each asInteger ]
		ifFound: [ :each | self failAt: first with: ('No rule can move {1}' format: { (self class codePointName: each asInteger) }) ].
	^ result
]

{ #category : 'initialization' }
CollationRuleParser >> setRules: aString tailoring: aTailoring source: aTag [

	rules := aString.
	tailoring := aTailoring.
	source := aTag.
	position := 1.
	start := 1
]

{ #category : 'reading characters' }
CollationRuleParser >> skipComment [

	[ self atEnd or: [ #( 10 12 13 16r85 16r2028 16r2029 ) includes: self peek asInteger ] ] whileFalse: [ position := position + 1 ]
]

{ #category : 'reading characters' }
CollationRuleParser >> skipSpace [
	"Skip comments too."

	[ self atEnd ] whileFalse: [
			(self isSpace: self peek)
				ifTrue: [ position := position + 1 ]
				ifFalse: [
						self peek = $# ifFalse: [ ^ self ].
						self skipComment ] ]
]
