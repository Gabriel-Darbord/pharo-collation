"
I compare the order of strings with that of ICU 79.1, an implementation that others have written. `scripts/compare/icu/make.sh` makes the files that I read, and `docs/testing.md` describes them.

The files of the repository are short. To compare more strings, make longer lists, and give me their directory:

```smalltalk
CollationIcuTest directory: '/some/path/lists' asFileReference
```

The environment variable `COLLATION_ICU_LISTS` does the same.
"
Class {
	#name : 'CollationIcuTest',
	#superclass : 'TestCase',
	#classInstVars : [
		'directory'
	],
	#category : 'Collation-Tests-Conformance',
	#package : 'Collation-Tests',
	#tag : 'Conformance'
}

{ #category : 'accessing' }
CollationIcuTest class >> directory [

	^ directory ifNil: [
			  (OSEnvironment current at: 'COLLATION_ICU_LISTS' ifAbsent: [ '' ])
				  ifEmpty: [ CollationDataFiles directory / 'icu' / '79.1' ]
				  ifNotEmpty: [ :path | path asFileReference ] ]
]

{ #category : 'accessing' }
CollationIcuTest class >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'helpers' }
CollationIcuTest >> check: aName with: aBlock [
	"Each list has a line with its name, a source and options, then its strings in their order. A string follows the level at which it differs from the one before it. aBlock answers the collator for a name and options."

	| wrong collators previous list |
	wrong := OrderedCollection new.
	self linesOf: aName do: [ :line |
			line first = $@
				ifTrue: [
						| parts |
						parts := line allButFirst splitOn: $|.
						list := parts first.
						collators := self collatorsForEachLevelOf: (aBlock value: list value: parts last).
						previous := nil ]
				ifFalse: [
						| string level |
						level := line first digitValue.
						string := self stringFrom: (line allButFirst: 2).
						(previous isNil or: [
								 self
									 does: string
									 follow: previous
									 atLevel: level
									 with: collators ]) ifFalse: [ wrong add: list , ': ' , line ].
						previous := string ] ].
	self assertEmpty: wrong
]

{ #category : 'helpers' }
CollationIcuTest >> collatorsForEachLevelOf: aCollator [
	"Answer the collator, then the same for each lower strength and its own."

	| strength |
	strength := aCollator options strength.
	^ { aCollator } , ((CollationOptions strengths first: strength) collect: [ :each |
			   aCollator copy
				   strength: each;
				   yourself ])
]

{ #category : 'accessing' }
CollationIcuTest >> defaultTimeLimit [

	^ 20 minutes
]

{ #category : 'helpers' }
CollationIcuTest >> does: string follow: previous atLevel: level with: collators [
	"The level is the first one where the two differ. With a level for the case, the order at a lower strength can be the contrary."

	(self keysAgreeOn: previous and: string for: collators first) ifFalse: [ ^ false ].
	level = 0 ifTrue: [ ^ (collators first collate: previous with: string) = 0 ].
	^ (collators first collate: previous with: string) = -1 and: [
			  ((collators at: level + 1) collate: previous with: string) ~= 0 and: [
				  level = 1 or: [ ((collators at: level) collate: previous with: string) = 0 ] ] ]
]

{ #category : 'tests' }
CollationIcuTest >> is: aCollationLanguage at: aPlace [
	"ICU leaves out of its data the rules of a few languages. Then its place is `root`."

	| locale kind |
	locale := (aPlace copyUpTo: $@) ifEmpty: [ 'root' ].
	kind := (aPlace copyAfter: $=) ifEmpty: [ nil ].
	(aPlace = 'root' and: [ #( 'aa' 'bal' 'cu' 'dz' 'sgs' 'ssy' 'vo' 'wae' ) includes: aCollationLanguage tag language ]) ifTrue: [
		^ true ].
	^ aCollationLanguage locale = locale and: [
			  aCollationLanguage kind = (kind ifNil: [
					   locale = 'zh'
						   ifTrue: [ 'pinyin' ]
						   ifFalse: [ 'standard' ] ]) ]
]

{ #category : 'helpers' }
CollationIcuTest >> keysAgreeOn: aString and: anotherString for: aCollator [
	"Answer whether the keys say the same as the comparison."

	| key otherKey order |
	key := aCollator keyOf: aString.
	otherKey := aCollator keyOf: anotherString.
	order := aCollator collate: aString with: anotherString.
	^ key < otherKey = (order < 0) and: [ key = otherKey = (order = 0) and: [ key > otherKey = (order > 0) ] ]
]

{ #category : 'helpers' }
CollationIcuTest >> linesOf: aName do: aBlock [

	self class directory / aName readStreamDo: [ :stream | [ stream atEnd ] whileFalse: [ aBlock value: stream nextLine ] ]
]

{ #category : 'helpers' }
CollationIcuTest >> setOptions: aString of: aCollator [
	"The names are those of the attributes of ICU."

	| options |
	options := aCollator options copy.
	(aString splitOn: $;) do: [ :each |
			| name value |
			name := each copyUpTo: $=.
			value := each copyAfter: $=.
			name
				caseOf: {
						([ 'reorder' ] -> [ options scriptOrder: (value substrings: ' ') ]).
						([ 'numeric' ] -> [ options numeric: value = 'on' ]).
						([ 'backwards' ] -> [ options backwards: value = 'on' ]).
						([ 'strength' ] -> [
							 options strength: (value = 'identical'
									  ifTrue: [ #identical ]
									  ifFalse: [ CollationOptions strengths at: value asInteger ]) ]) }
				otherwise: [ options ruleOption: name value: value ] ].
	aCollator options: options
]

{ #category : 'helpers' }
CollationIcuTest >> stringFrom: aString [

	^ (aString substrings: ' ') collect: [ :each | Character value: (Integer readFrom: each base: 16) ] as: String
]

{ #category : 'tests' }
CollationIcuTest >> testLanguages [
	"The kinds that only rules import have no name for a user."

	self check: 'languages.txt' with: [ :name :options |
			| words collator |
			words := name substrings: ' '.
			collator := (words second beginsWith: 'private-')
				            ifTrue: [ (CollationLanguages default collatorOf: words first kind: words second) copy ]
				            ifFalse: [ Collator forLanguage: words first kind: words second ].
			self setOptions: options of: collator.
			collator ]
]

{ #category : 'tests' }
CollationIcuTest >> testLocales [
	"Each line has a locale, the place of its usual rules, and `kind=place` for the kinds that are elsewhere."

	| wrong |
	wrong := OrderedCollection new.
	self linesOf: 'locales.txt' do: [ :line |
			| words |
			words := line substrings: ' '.
			(words allButFirst collect: [ :each |
					 (each beginsWith: '@')
						 ifTrue: [ nil -> each ]
						 ifFalse: [
								 | name |
								 name := each copyUpTo: $=.
								 (name includes: $@) | (name size = each size)
									 ifTrue: [ nil -> each ]
									 ifFalse: [ name -> (each allButFirst: name size + 1) ] ] ]) do: [ :association |
					| language |
					language := CollationLanguages default languageFor: words first kind: association key.
					(self is: language at: association value) ifFalse: [ wrong add: words first -> association ] ] ].
	self assertEmpty: wrong
]

{ #category : 'tests' }
CollationIcuTest >> testOptions [

	self check: 'options.txt' with: [ :name :options |
			| collator |
			collator := Collator root.
			self setOptions: options of: collator.
			collator ]
]
