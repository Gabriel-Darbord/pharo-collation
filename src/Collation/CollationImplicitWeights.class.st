"
I give a number to each character that the table of Unicode does not name, in the order of UTS #10, section 10.1.3: the characters of Tangut, Nushu, Khitan, Jurchen and Seal, then the Han characters, then everything else, unassigned characters and surrogates included. U+FFFD and U+FFFF come after all others. `CollationWeights` makes a primary weight of the number.

The two root orders sort Han characters in two ways. The table of Unicode takes them by code point, those of the oldest blocks first. CLDR takes them by radical and stroke.

```smalltalk
CollationImplicitWeights byCodePoint numberFor: 16r4E00. ""65536""
```

siniformRanges: arrays of a first code point, a last code point and the number of the first, sorted.
hanRanges: arrays of a first code point, a last code point and the number of the first, sorted. Used when the order is by code point.
hanPages: the numbers by radical and stroke, in pages of 128 code points, or nil when the order is by code point.
"
Class {
	#name : 'CollationImplicitWeights',
	#superclass : 'Object',
	#instVars : [
		'siniformRanges',
		'hanRanges',
		'hanPages'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
CollationImplicitWeights class >> byCodePoint [

	^ self new
]

{ #category : 'instance creation' }
CollationImplicitWeights class >> byRadical [

	^ self new
		  readRadicalOrder;
		  yourself
]

{ #category : 'accessing' }
CollationImplicitWeights >> hanNumberFor: codePoint [
	"Answer nil when the character is not a unified ideograph."

	| page number |
	codePoint < 16r3400 ifTrue: [ ^ nil ].
	hanPages ifNil: [ ^ self numberFor: codePoint in: hanRanges ].
	page := hanPages at: (codePoint bitShift: -7) + 1 ifAbsent: [ ^ nil ].
	page ifNil: [ ^ nil ].
	number := page at: (codePoint bitAnd: 127) + 1.
	^ number = 0 ifFalse: [ number ]
]

{ #category : 'initialization' }
CollationImplicitWeights >> hanNumberFor: codePoint put: number [

	| index page |
	index := (codePoint bitShift: -7) + 1.
	page := (hanPages at: index) ifNil: [ hanPages at: index put: (WordArray new: 128) ].
	page at: (codePoint bitAnd: 127) + 1 put: number
]

{ #category : 'initialization' }
CollationImplicitWeights >> initialize [

	| stream |
	super initialize.
	stream := CollationRootData implicitWeights.
	siniformRanges := self readRangesFrom: stream.
	hanRanges := self readRangesFrom: stream
]

{ #category : 'accessing' }
CollationImplicitWeights >> isUnassigned: codePoint [
	"Answer whether the character has the weight of an unassigned one, if the table does not name it."

	^ (self numberFor: codePoint) >= FirstUnassignedNumber
]

{ #category : 'accessing' }
CollationImplicitWeights >> numberFor: codePoint [

	codePoint = 16rFFFD ifTrue: [ ^ ReplacementNumber ].
	codePoint = 16rFFFF ifTrue: [ ^ LastNumber ].
	^ (self hanNumberFor: codePoint) ifNil: [
		  (self numberFor: codePoint in: siniformRanges) ifNil: [ FirstUnassignedNumber + codePoint ] ]
]

{ #category : 'private' }
CollationImplicitWeights >> numberFor: codePoint in: ranges [

	ranges do: [ :range | (codePoint between: range first and: range second) ifTrue: [ ^ codePoint - range first + range third ] ].
	^ nil
]

{ #category : 'initialization' }
CollationImplicitWeights >> readRadicalOrder [
	"The data has runs of characters. Each begins at a place counted from the end of the previous run of the same block, because most runs follow each other in their block."

	| stream blocks number |
	stream := CollationRootData radicalOrder.
	blocks := (1 to: stream next) collect: [ :each | stream next ].
	hanPages := Array new: 16r680.
	number := FirstHanNumber.
	[ stream atEnd ] whileFalse: [
			| code block first |
			code := stream next.
			block := code // 2 \\ blocks size + 1.
			first := (blocks at: block) + (code odd
				          ifTrue: [ stream nextSigned ]
				          ifFalse: [ 0 ]).
			first to: first + (code // 2 // blocks size) do: [ :codePoint |
					self hanNumberFor: codePoint put: number.
					number := number + 1 ].
			blocks at: block put: first + (code // 2 // blocks size) + 1 ]
]

{ #category : 'initialization' }
CollationImplicitWeights >> readRangesFrom: stream [

	^ (1 to: stream next) collect: [ :each |
			  {
				  stream next.
				  stream next.
				  stream next } ]
]
