"
I compare two strings without their elements, when that is enough. Most often two strings differ by a letter of the alphabet, and all the characters before it are ordinary ones. Then the primary weights of the two letters give the answer.

A character is ordinary when it has one primary weight, is not a mark, and the characters around it do not change it. Some letters change only with a mark after them, such as `a` in Swedish: such a letter is ordinary when the next character is not a mark. I keep its weight as a negative number.

I read the weight of a character when I first meet it. All the copies of a collator use me.

firstWeights: the weights of the first characters: those of Latin, Greek, Cyrillic and Hebrew. A weight is 0 when the character is not ordinary, and nil when nobody has asked for it.
otherWeights: the weights of the others, in pages of 128.
"
Class {
	#name : 'CollationQuickComparison',
	#superclass : 'Object',
	#instVars : [
		'table',
		'reordering',
		'numeric',
		'variableTop',
		'firstWeights',
		'otherWeights'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationQuickComparison class >> table: aCollationTable reordering: aReordering numeric: aBoolean variableTop: aPrimary [

	^ self basicNew
		  setTable: aCollationTable
		  reordering: aReordering
		  numeric: aBoolean
		  variableTop: aPrimary
]

{ #category : 'comparing' }
CollationQuickComparison >> collate: aString with: anotherString [
	"Answer -1, 0, 1, or nil when only the complete comparison can tell."

	| weights limit size otherSize common |
	weights := firstWeights.
	limit := weights size.
	size := aString size.
	otherSize := anotherString size.
	common := size min: otherSize.
	1 to: common do: [ :index |
			| code otherCode weight otherWeight |
			code := aString basicAt: index.
			otherCode := anotherString basicAt: index.
			weight := (code < limit ifTrue: [ weights at: code + 1 ]) ifNil: [ self weightAt: code ].
			weight = 0 ifTrue: [ ^ nil ].
			code = otherCode ifFalse: [
					otherWeight := (otherCode < limit ifTrue: [ weights at: otherCode + 1 ]) ifNil: [ self weightAt: otherCode ].
					otherWeight = 0 ifTrue: [ ^ nil ].
					weight abs = otherWeight abs ifFalse: [
							((weight > 0 or: [ self isAlone: index in: aString ]) and: [ otherWeight > 0 or: [ self isAlone: index in: anotherString ] ])
								ifFalse: [ ^ nil ].
							^ weight abs < otherWeight abs
								  ifTrue: [ -1 ]
								  ifFalse: [ 1 ] ] ] ].
	size = otherSize ifTrue: [ ^ aString = anotherString ifTrue: [ 0 ] ].
	size > common ifTrue: [ ^ (self hasWeight: common + 1 in: aString) ifTrue: [ 1 ] ].
	^ (self hasWeight: common + 1 in: anotherString) ifTrue: [ -1 ]
]

{ #category : 'private' }
CollationQuickComparison >> hasWeight: index in: aString [

	| weight |
	weight := self weightAt: (aString basicAt: index).
	^ weight > 0 or: [ weight < 0 and: [ self isAlone: index in: aString ] ]
]

{ #category : 'private' }
CollationQuickComparison >> isAlone: index in: aString [
	"Answer whether no mark can come after the character. Marks begin at U+0300."

	^ index = aString size or: [ (aString basicAt: index + 1) < 16r300 ]
]

{ #category : 'private' }
CollationQuickComparison >> readWeightOf: codePoint [

	| normalizer string contexts elements primaries weight |
	normalizer := CollationNormalizer default.
	string := normalizer normalize: (String with: (Character value: codePoint)).
	(normalizer combiningClassOf: string first asInteger) > 0 ifTrue: [ ^ 0 ].
	(numeric and: [ string anySatisfy: [ :each | (normalizer digitValueOf: each asInteger) isNotNil ] ]) ifTrue: [ ^ 0 ].
	contexts := (string asArray collect: [ :each | table contextAt: each asInteger ]) select: #isNotNil.
	(contexts allSatisfy: [ :each | each changesOnlyWithMarks ]) ifFalse: [ ^ 0 ].
	elements := (CollationElementReader
		             on: string
		             table: table
		             numeric: numeric
		             variableTop: variableTop) allElements.
	primaries := elements collect: [ :each | each bitShift: 0 - PrimaryShift ] as: OrderedCollection.
	primaries removeAllSuchThat: [ :each | each = 0 ].
	(primaries size = 1 and: [ (elements first bitAnd: NonPrimaryMask) > 0 ]) ifFalse: [ ^ 0 ].
	weight := reordering weightOf: primaries first.
	^ contexts ifEmpty: [ weight ] ifNotEmpty: [ weight negated ]
]

{ #category : 'initialization' }
CollationQuickComparison >> setTable: aCollationTable reordering: aReordering numeric: aBoolean variableTop: aPrimary [

	table := aCollationTable.
	reordering := aReordering.
	numeric := aBoolean.
	variableTop := aPrimary.
	firstWeights := Array new: 16r600.
	otherWeights := Array new: 16r2200
]

{ #category : 'private' }
CollationQuickComparison >> weightAt: codePoint [

	| page index |
	codePoint < firstWeights size
		ifTrue: [
				page := firstWeights.
				index := codePoint + 1 ]
		ifFalse: [
				index := (codePoint bitShift: -7) + 1.
				page := (otherWeights at: index) ifNil: [ otherWeights at: index put: (Array new: 128) ].
				index := (codePoint bitAnd: 127) + 1 ].
	^ (page at: index) ifNil: [ page at: index put: (self readWeightOf: codePoint) ]
]
