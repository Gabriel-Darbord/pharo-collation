"
I read a text for a `CollationSearch`, and remember where each weight comes from.

I read the text in units: a character, a letter with the marks that change its weights, a contraction, or a number. A place in the text can begin or end between two units, if the second one does not begin with a mark.

mask: the bits of an element that count.
positions: for each character of the normalized text, its index in the text as it was given.
weights: the elements that count, with only the bits that count.
units: for each weight, the number of its unit.
starts: for each unit, the first index in the text as it was given.
ends: for each unit, the last index.
boundaries: for each unit, whether a place can begin there.
"
Class {
	#name : 'CollationSearchText',
	#superclass : 'CollationElementReader',
	#instVars : [
		'mask',
		'positions',
		'weights',
		'units',
		'starts',
		'ends',
		'boundaries'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'accessing' }
CollationSearchText >> allWeights [

	[ self readUnit ] whileTrue.
	^ weights asArray
]

{ #category : 'testing' }
CollationSearchText >> hasWeights: aNumber [
	"Read units until there are as many weights, or answer false."

	[ weights size < aNumber ] whileTrue: [ self readUnit ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'initialization' }
CollationSearchText >> initialize [

	super initialize.
	weights := OrderedCollection new.
	units := OrderedCollection new.
	starts := OrderedCollection new.
	ends := OrderedCollection new.
	boundaries := OrderedCollection new
]

{ #category : 'places' }
CollationSearchText >> intervalFrom: first to: last [
	"Answer the place of these weights in the text as it was given, with the marks that follow it, or nil when it would cut a unit, or a letter from a mark that counts."

	| firstUnit lastUnit |
	firstUnit := units at: first.
	((boundaries at: firstUnit) and: [ first = 1 or: [ (units at: first - 1) < firstUnit ] ]) ifFalse: [ ^ nil ].
	lastUnit := units at: last.
	[ self isBoundaryAfter: lastUnit ] whileFalse: [ lastUnit := lastUnit + 1 ].
	(weights size > last and: [ (units at: last + 1) <= lastUnit ]) ifTrue: [ ^ nil ].
	^ (starts at: firstUnit) to: ((firstUnit to: lastUnit) collect: [ :each | ends at: each ]) max
]

{ #category : 'places' }
CollationSearchText >> isBoundaryAfter: unit [

	^ (unit < boundaries size or: [ self readUnit ]) not or: [ boundaries at: unit + 1 ]
]

{ #category : 'reading' }
CollationSearchText >> isContinuation: codePoint [
	"Answer whether the character belongs to the one before it: a mark, a vowel or a final consonant of a Hangul syllable, a joiner or a variation selector."

	^ (normalizer combiningClassOf: codePoint) > 0 or: [
			  codePoint >= 16r1160 and: [
					  codePoint <= 16r11FF or: [
						  codePoint = 16r200D or: [ (codePoint between: 16rFE00 and: 16rFE0F) or: [ codePoint between: 16rE0100 and: 16rE01EF ] ] ] ] ]
]

{ #category : 'accessing' }
CollationSearchText >> mask: anInteger [

	mask := anInteger
]

{ #category : 'contractions' }
CollationSearchText >> moveToPosition: markIndex [

	| place |
	place := position + 1.
	super moveToPosition: markIndex.
	positions add: (positions removeAt: markIndex) beforeIndex: place
]

{ #category : 'initialization' }
CollationSearchText >> normalize: aString [

	positions := OrderedCollection new: aString size.
	^ normalizer normalize: aString positionsIn: positions
]

{ #category : 'reading' }
CollationSearchText >> readUnit [
	"Answer false at the end of the text."

	| start first last |
	start := position + 1.
	count := 0.
	self fetch ifFalse: [ ^ false ].
	first := last := positions at: start.
	start + 1 to: position do: [ :each |
			first := first min: (positions at: each).
			last := last max: (positions at: each) ].
	boundaries add: ((self isContinuation: (string basicAt: start)) not and: [ ends isEmpty or: [ first > ends last ] ]).
	starts add: first.
	ends add: last.
	1 to: count do: [ :each |
			| weight |
			weight := self weightOf: (elements at: each).
			weight = 0 ifFalse: [
					weights add: weight.
					units add: starts size ] ].
	^ true
]

{ #category : 'accessing' }
CollationSearchText >> weightAt: anIndex [

	^ weights at: anIndex
]

{ #category : 'reading' }
CollationSearchText >> weightOf: element [
	"Answer 0 for an element that does not count. The case alone never counts, and a shifted element counts only at the fourth level."

	((element bitAnd: NonPrimaryMask) = 0 and: [ (mask bitAnd: QuaternaryMask) = 0 ]) ifTrue: [ ^ 0 ].
	^ (element bitAnd: (mask bitAnd: CaseMask bitInvert)) = 0
		  ifTrue: [ 0 ]
		  ifFalse: [ element bitAnd: mask ]
]
