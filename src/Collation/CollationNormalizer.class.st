"
I put strings in the normalization form D of Unicode: each character is decomposed, and the marks after a letter are in a fixed order. Two strings that look the same then have the same code points. I also know the combining class of a character, and the value of a decimal digit.

```smalltalk
(CollationNormalizer default normalize: 'é') size. ""2""
```

I do not make the other forms of normalization: collation needs only this one.

pages: one number for each code point, in pages of 128. 0 when there is nothing to say, a combining class below 256, 256 for a Hangul syllable, or 256 plus the index of a decomposition.
lastCodePoint: the last code point of the pages.
decompositions: strings, already decomposed to the end.
digits: the values of the decimal digits by code point.
"
Class {
	#name : 'CollationNormalizer',
	#superclass : 'Object',
	#instVars : [
		'pages',
		'lastCodePoint',
		'decompositions',
		'digits'
	],
	#classInstVars : [
		'default'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'accessing' }
CollationNormalizer class >> default [

	^ default ifNil: [ default := self basicNew readFrom: CollationRootData normalization ]
]

{ #category : 'class initialization' }
CollationNormalizer class >> reset [

	default := nil
]

{ #category : 'accessing' }
CollationNormalizer >> combiningClassOf: codePoint [
	"Answer 0 for a character that has a decomposition."

	| property |
	property := self propertyOf: codePoint.
	^ property < 256
		  ifTrue: [ property ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
CollationNormalizer >> decompose: aString positionsIn: positions [

	| result size |
	result := WideString new: (self decomposedSizeOf: aString).
	size := 0.
	1 to: aString size do: [ :index |
			| codePoint property |
			codePoint := aString basicAt: index.
			property := self propertyOf: codePoint.
			property > 255
				ifTrue: [
						(self decompositionOf: codePoint property: property) do: [ :each |
								self
									put: each asInteger
									in: result
									after: size
									from: index
									positions: positions.
								size := size + 1 ] ]
				ifFalse: [
						self
							put: codePoint
							in: result
							after: size
							from: index
							positions: positions.
						size := size + 1 ] ].
	^ result
]

{ #category : 'private' }
CollationNormalizer >> decomposedSizeOf: aString [

	| size |
	size := aString size.
	1 to: aString size do: [ :index |
			| codePoint property |
			codePoint := aString basicAt: index.
			property := self propertyOf: codePoint.
			property > 255 ifTrue: [ size := size + (self decompositionOf: codePoint property: property) size - 1 ] ].
	^ size
]

{ #category : 'private' }
CollationNormalizer >> decompositionOf: codePoint property: property [
	"The Unicode Standard, section 3.12, gives the arithmetic of the Hangul syllables."

	| syllable trailing |
	property = 256 ifFalse: [ ^ decompositions at: property - 256 ].
	syllable := codePoint - 16rAC00.
	trailing := syllable \\ 28.
	^ WideString streamContents: [ :stream |
			  stream
				  nextPut: (Character value: 16r1100 + (syllable // 588));
				  nextPut: (Character value: 16r1161 + (syllable \\ 588 // 28)).
			  trailing = 0 ifFalse: [ stream nextPut: (Character value: 16r11A7 + trailing) ] ]
]

{ #category : 'accessing' }
CollationNormalizer >> digitValueOf: codePoint [
	"Answer the value of a decimal digit of any script, or nil."

	^ digits at: codePoint ifAbsent: nil
]

{ #category : 'accessing' }
CollationNormalizer >> digits [

	^ digits
]

{ #category : 'normalizing' }
CollationNormalizer >> isNormalized: aString [

	| previous |
	previous := 0.
	1 to: aString size do: [ :index |
			| codePoint |
			codePoint := aString basicAt: index.
			codePoint < 16rC0
				ifTrue: [ previous := 0 ]
				ifFalse: [
						| property |
						property := self propertyOf: codePoint.
						(property > 0 and: [ property > 255 or: [ property < previous ] ]) ifTrue: [ ^ false ].
						previous := property ] ].
	^ true
]

{ #category : 'normalizing' }
CollationNormalizer >> normalize: aString [
	"Answer aString itself when it is already in the normalization form D."

	^ (self isNormalized: aString)
		  ifTrue: [ aString ]
		  ifFalse: [ self decompose: aString positionsIn: nil ]
]

{ #category : 'normalizing' }
CollationNormalizer >> normalize: aString positionsIn: aCollection [
	"Answer aString in the normalization form D, in a string of its own. Add to aCollection the index in aString that each character comes from."

	^ self decompose: aString positionsIn: aCollection
]

{ #category : 'private' }
CollationNormalizer >> propertyOf: codePoint [

	^ codePoint > lastCodePoint
		  ifTrue: [ 0 ]
		  ifFalse: [ (pages at: (codePoint bitShift: -7) + 1) at: (codePoint bitAnd: 127) + 1 ]
]

{ #category : 'initialization' }
CollationNormalizer >> propertyOf: codePoint put: aNumber sharing: emptyPage [

	| index page |
	index := (codePoint bitShift: -7) + 1.
	page := pages at: index.
	page == emptyPage ifTrue: [ pages at: index put: (page := WordArray new: 128) ].
	page at: (codePoint bitAnd: 127) + 1 put: aNumber
]

{ #category : 'private' }
CollationNormalizer >> put: codePoint in: aString after: size from: index positions: positions [
	"Put a mark before the marks of a greater combining class."

	| class place |
	class := self combiningClassOf: codePoint.
	place := size + 1.
	class = 0 ifFalse: [
			[ place > 1 and: [ (self combiningClassOf: (aString basicAt: place - 1)) > class ] ] whileTrue: [
					aString basicAt: place put: (aString basicAt: place - 1).
					place := place - 1 ] ].
	aString basicAt: place put: codePoint.
	positions ifNotNil: [
			positions add: index.
			size to: place by: -1 do: [ :each | positions at: each + 1 put: (positions at: each) ].
			positions at: place put: index ]
]

{ #category : 'initialization' }
CollationNormalizer >> readFrom: stream [

	| codePoint empty |
	empty := WordArray new: 128.
	pages := (Array new: 16r600)
		         atAllPut: empty;
		         yourself.
	lastCodePoint := pages size * 128 - 1.
	codePoint := 0.
	decompositions := (1 to: stream next) collect: [ :index |
			                  codePoint := codePoint + stream next.
			                  self propertyOf: codePoint put: 256 + index sharing: empty.
			                  stream nextCodePoints ].
	codePoint := 0.
	stream next timesRepeat: [
			| first last class |
			first := codePoint + stream next.
			last := first + stream next.
			class := stream next.
			first to: last do: [ :each | self propertyOf: each put: class sharing: empty ].
			codePoint := last ].
	16rAC00 to: 16rD7A3 do: [ :each | self propertyOf: each put: 256 sharing: empty ].
	digits := Dictionary new.
	codePoint := 0.
	stream next timesRepeat: [
			codePoint := codePoint + stream next.
			0 to: 9 do: [ :value | digits at: codePoint + value put: value ] ]
]
