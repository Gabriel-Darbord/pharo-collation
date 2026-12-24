"
I read a text for a `CollationSearch`, and remember where each weight comes from.

I read the text in units: a character, a letter with the marks that change its weights, a contraction, or a number. A place in the text begins and ends between two units.

A place does not end before a mark without a primary weight, such as an accent, or inside a Hangul syllable. It can end before a mark that has the primary weight of a letter, such as a vowel sign of Devanagari. It begins with no mark at all, except where the text begins.

source: the text as it was given.
mask: the bits of an element that count.
positions: for each character of the normalized text, its index in the source.
weights: the elements that count, with only the bits that count.
units: for each weight, the number of its unit.
starts: for each unit, the first index in the source.
ends: for each unit, the last index.
boundaries: for each unit, whether a place can end before it.
firstElement: the first element of the unit that I read, before the options change it, or nil.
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
		'boundaries',
		'firstElement',
		'source'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'reading' }
CollationSearchText >> add: element [

	firstElement ifNil: [ firstElement := element ].
	super add: element
]

{ #category : 'accessing' }
CollationSearchText >> allWeights [

	[ self readUnit ] whileTrue.
	^ weights asArray
]

{ #category : 'places' }
CollationSearchText >> canBeginAt: unit [

	^ unit = 1 or: [ (boundaries at: unit) and: [ (self isMark: (source at: (starts at: unit)) asInteger) not ] ]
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
	((first = 1 or: [ (units at: first - 1) < firstUnit ]) and: [ self canBeginAt: firstUnit ]) ifFalse: [ ^ nil ].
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
	"Answer whether the unit that I read, which begins with this character, belongs to the one before it: a mark without a primary weight, or a vowel or a final consonant of a Hangul syllable."

	((codePoint between: 16r1160 and: 16r11FF) or: [ codePoint between: 16rD7B0 and: 16rD7FF ]) ifTrue: [ ^ true ].
	^ firstElement ifNil: [ self isMark: codePoint ] ifNotNil: [ :element | element <= NonPrimaryMask ]
]

{ #category : 'testing' }
CollationSearchText >> isMark: codePoint [

	CollationRootData marks pairsDo: [ :first :last | codePoint <= last ifTrue: [ ^ codePoint >= first ] ].
	^ false
]

{ #category : 'accessing' }
CollationSearchText >> mask: anInteger [

	mask := anInteger
]

{ #category : 'contractions' }
CollationSearchText >> moveToPosition: markIndex [

	| place textIndex |
	place := position + 1.
	super moveToPosition: markIndex.
	textIndex := positions at: markIndex.
	markIndex to: place + 1 by: -1 do: [ :each | positions at: each put: (positions at: each - 1) ].
	positions at: place put: textIndex
]

{ #category : 'initialization' }
CollationSearchText >> normalize: aString [

	source := aString.
	positions := OrderedCollection new: aString size.
	^ normalizer normalize: aString positionsIn: positions
]

{ #category : 'reading' }
CollationSearchText >> readUnit [
	"Answer false at the end of the text."

	| start first last |
	start := position + 1.
	count := 0.
	firstElement := nil.
	self fetch ifFalse: [ ^ false ].
	first := last := positions at: start.
	start + 1 to: position do: [ :each |
			first := first min: (positions at: each).
			last := last max: (positions at: each) ].
	boundaries add: (ends isEmpty or: [ first > ends last and: [ (self isContinuation: (string basicAt: start)) not ] ]).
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
