"
I compare and sort strings.
"
Class {
	#name : 'Collator',
	#superclass : 'SortFunction',
	#instVars : [
		'table',
		'options',
		'variableTop',
		'reordering',
		'quickWeights',
		'language'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
Collator class >> ducet [
	"Answer a collator with the default table of the Unicode Collation Algorithm. Its punctuation is shifted, as UTS #10 recommends."

	^ self on: CollationTable ducet options: (CollationOptions new
			   shifted: true;
			   yourself)
]

{ #category : 'instance creation' }
Collator class >> forLanguage: aTag [
	"Answer a collator with the order of a language, such as 'fr', 'zh-Hant' or 'de-AT'. The tag is one of BCP 47. It can also give the kind of order and the options: 'de-u-co-phonebk', 'fr-u-kn-true'. A language that has no rules of its own takes those of its parent, and at the end the root order, as CLDR says."

	^ self forLanguage: aTag kind: nil
]

{ #category : 'instance creation' }
Collator class >> forLanguage: aTag kind: aKind [
	"Answer a collator with another order of a language, such as 'phonebook' for 'de' or 'stroke' for 'zh'. A language without this kind has its usual order."

	^ (CollationRuleSource current languageFor: aTag kind: aKind) collator
]

{ #category : 'instance creation' }
Collator class >> forRules: aString [
	"Answer a collator with the root order and the rules of aString, in the syntax that `CollationRuleParser` describes. A rule that cannot be read is a `CollationRuleError`."

	| tailoring |
	tailoring := CollationTailoring new.
	CollationRuleParser parse: aString for: tailoring.
	^ self on: tailoring finish options: tailoring options
]

{ #category : 'instance creation' }
Collator class >> on: aCollationTable options: aCollationOptions [

	^ self basicNew setTable: aCollationTable options: aCollationOptions
]

{ #category : 'accessing' }
Collator class >> resetTables [
	"Read the tables again when a collator next asks for them."

	CollationTable reset.
	CollationNormalizer reset.
	CollationRuleSource allSubclassesDo: [ :each | each reset ]
]

{ #category : 'instance creation' }
Collator class >> root [
	"Answer a collator with the root order of CLDR, the one to use when the language is not known."

	^ self on: CollationTable root options: CollationOptions new
]

{ #category : 'evaluating' }
Collator >> collate: aString with: anotherString [
	"Answer -1 when aString comes before anotherString, 1 when it comes after, and 0 when nothing that counts makes them different."

	^ (self quickCollate: aString with: anotherString) ifNil: [
			  (CollationComparison
				   options: options
				   reordering: reordering
				   left: (self readerOn: aString)
				   right: (self readerOn: anotherString)) result ]
]

{ #category : 'private' }
Collator >> hasQuickWeight: codePoint [

	^ codePoint < quickWeights size and: [ (quickWeights at: codePoint + 1) > 0 ]
]

{ #category : 'accessing' }
Collator >> language [
	"Answer the `CollationLanguage` whose rules I follow, or nil when I was not made for a language."

	^ language
]

{ #category : 'accessing' }
Collator >> language: aCollationLanguage [

	language := aCollationLanguage
]

{ #category : 'accessing' }
Collator >> options [

	^ options
]

{ #category : 'accessing' }
Collator >> options: aCollationOptions [

	options := aCollationOptions.
	self optionsChanged
]

{ #category : 'initialization' }
Collator >> optionsChanged [

	quickWeights := nil.
	variableTop := options shifted
		               ifFalse: [ 0 ]
		               ifTrue: [
		               options maxVariable ifNil: [ table variableTop ] ifNotNil: [ :name | table scripts lastPrimaryOf: name ] ].
	reordering := CollationReordering on: table scripts names: options scriptOrder
]

{ #category : 'copying' }
Collator >> postCopy [

	super postCopy.
	options := options copy
]

{ #category : 'printing' }
Collator >> printOn: aStream [

	super printOn: aStream.
	language ifNotNil: [
			aStream nextPutAll: ' of '.
			language printNameOn: aStream ]
]

{ #category : 'private' }
Collator >> quickCollate: aString with: anotherString [
	"Answer nil when only the complete comparison can tell. A difference between two frequent characters is enough when no character before them, nor themselves, has anything special."

	| weights limit sizes |
	weights := quickWeights ifNil: [ quickWeights := self readQuickWeights ].
	limit := weights size.
	sizes := aString size min: anotherString size.
	1 to: sizes do: [ :index |
			| code otherCode weight otherWeight |
			code := aString basicAt: index.
			otherCode := anotherString basicAt: index.
			(code < limit and: [ otherCode < limit ]) ifFalse: [ ^ nil ].
			weight := weights at: code + 1.
			otherWeight := weights at: otherCode + 1.
			(weight = 0 or: [ otherWeight = 0 ]) ifTrue: [ ^ nil ].
			weight = otherWeight ifFalse: [
					^ weight < otherWeight
						  ifTrue: [ -1 ]
						  ifFalse: [ 1 ] ] ].
	aString size = anotherString size ifTrue: [ ^ nil ].
	aString size > sizes
		ifTrue: [ (self hasQuickWeight: (aString basicAt: sizes + 1)) ifTrue: [ ^ 1 ] ]
		ifFalse: [ (self hasQuickWeight: (anotherString basicAt: sizes + 1)) ifTrue: [ ^ -1 ] ].
	^ nil
]

{ #category : 'private' }
Collator >> quickWeightOf: codePoint [

	| normalizer string elements primaries |
	normalizer := CollationNormalizer default.
	string := normalizer normalize: (String with: (Character value: codePoint)).
	(string anySatisfy: [ :each |
		 (table contextAt: each asInteger) isNotNil or: [ options numeric and: [ (normalizer digitValueOf: each asInteger) isNotNil ] ] ])
		ifTrue: [ ^ 0 ].
	elements := (self readerOn: string) allElements.
	primaries := elements collect: [ :each | each bitShift: 0 - PrimaryShift ] as: OrderedCollection.
	primaries removeAllSuchThat: [ :each | each = 0 ].
	(primaries size = 1 and: [ (elements first bitAnd: NonPrimaryMask) > 0 ]) ifFalse: [ ^ 0 ].
	^ reordering weightOf: primaries first
]

{ #category : 'private' }
Collator >> readQuickWeights [
	"Answer the primary weights of the first characters. A weight is 0 when the character has several or none, or when those around it change it."

	^ (0 to: 16r5FF) asArray collect: [ :codePoint | self quickWeightOf: codePoint ]
]

{ #category : 'evaluating' }
Collator >> readerOn: aString [

	^ CollationElementReader
		  on: aString
		  table: table
		  numeric: options numeric
		  variableTop: variableTop
]

{ #category : 'initialization' }
Collator >> setTable: aCollationTable options: aCollationOptions [

	table := aCollationTable.
	options := aCollationOptions.
	self optionsChanged
]

{ #category : 'options' }
Collator >> shifted: aBoolean [

	options shifted: aBoolean.
	self optionsChanged
]

{ #category : 'options' }
Collator >> strength: aSymbol [

	options strength: aSymbol.
	self optionsChanged
]

{ #category : 'accessing' }
Collator >> table [

	^ table
]
