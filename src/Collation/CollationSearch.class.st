"
I find the places of a text that are equal to a string for a collator. A collator with the strength `primary` looks neither at accents nor at case.

```smalltalk
| collator search |
collator := (Collator forLanguage: 'fr') strength: #primary; yourself.
search := collator searchFor: 'ete'.
(search intervalIn: 'Un bel été') asArray. ""#(8 9 10)""
(search intervalsIn: 'Un bel été, des ÉTÉS') size. ""2""
```

I answer the place in the text as it was given, not in one of its normalization forms. A place never cuts a letter from its accents or from the other marks without a primary weight, and never cuts what the language takes as one letter: `h` is not in `ch` in Slovak.

string: the string to find.
mask: the bits of an element that count for the options of the collator.
pattern: the weights of the string to find.
"
Class {
	#name : 'CollationSearch',
	#superclass : 'Object',
	#instVars : [
		'collator',
		'string',
		'mask',
		'pattern'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationSearch class >> for: aString collator: aCollator [

	^ self basicNew setString: aString collator: aCollator
]

{ #category : 'searching' }
CollationSearch >> intervalIn: aString [
	"Answer the first place in aString, or nil."

	^ self intervalIn: aString startingAt: 1
]

{ #category : 'searching' }
CollationSearch >> intervalIn: aString startingAt: anIndex [
	"Answer the first place that begins at anIndex or after it, or nil. Each call reads aString from its beginning: `intervalsIn:` finds all the places in one reading."

	self intervalsIn: aString startingAt: anIndex do: [ :interval | ^ interval ].
	^ nil
]

{ #category : 'searching' }
CollationSearch >> intervalsIn: aString [
	"Answer all the places. None begins before the end of the one before it."

	^ Array streamContents: [ :stream | self intervalsIn: aString startingAt: 1 do: [ :interval | stream nextPut: interval ] ]
]

{ #category : 'searching' }
CollationSearch >> intervalsIn: aString startingAt: anIndex do: aBlock [
	"The whole text is normalized first. Then its weights are read only as far as aBlock lets me go. A string that has no weight is nowhere."

	| text place |
	pattern ifEmpty: [ ^ self ].
	text := self textOn: aString.
	place := 1.
	[ text hasWeights: place + pattern size - 1 ] whileTrue: [
			| interval |
			interval := (self isPatternIn: text at: place) ifTrue: [ text intervalFrom: place to: place + pattern size - 1 ].
			(interval isNotNil and: [
				 interval first >= anIndex and: [ self isEqual: (aString copyFrom: interval first to: interval last) ] ])
				ifTrue: [
						aBlock value: interval.
						place := place + pattern size ]
				ifFalse: [ place := place + 1 ] ]
]

{ #category : 'private' }
CollationSearch >> isEqual: aString [
	"The weights say all but the last level, that of the code points."

	^ collator options strength < 5 or: [ (collator collate: aString with: string) = 0 ]
]

{ #category : 'private' }
CollationSearch >> isPatternIn: text at: place [

	1 to: pattern size do: [ :index | (text weightAt: place + index - 1) = (pattern at: index) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'initialization' }
CollationSearch >> readMask [
	"The case counts by itself only when an option says so. If not, the tertiary weights know enough of it."

	| options strength bits |
	options := collator options.
	strength := options strength.
	bits := NonPrimaryMask bitInvert.
	strength > 1 ifTrue: [ bits := bits bitOr: SecondaryMask ].
	strength > 2 ifTrue: [ bits := bits bitOr: TertiaryMask ].
	strength > 3 ifTrue: [ bits := bits bitOr: QuaternaryMask ].
	(options caseLevel or: [ options caseFirst ~= #off and: [ strength > 2 ] ]) ifTrue: [ bits := bits bitOr: CaseMask ].
	^ bits
]

{ #category : 'initialization' }
CollationSearch >> setString: aString collator: aCollator [

	collator := aCollator.
	string := aString.
	mask := self readMask.
	pattern := (self textOn: aString) allWeights
]

{ #category : 'private' }
CollationSearch >> textOn: aString [

	^ (collator readerOn: aString class: CollationSearchText) mask: mask
]
