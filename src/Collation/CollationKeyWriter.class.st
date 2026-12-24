"
I write the sort key of a string: the weights of its elements, one level after the other. `CollationComparison` reads the same weights in the same order, so two keys compare as their strings do.

The byte 1 stands between two levels, and all others in a level are greater. This makes a shorter string come first.

A primary weight begins with two bytes, or three when the character has an implicit weight. With an order of scripts, one byte comes before them for the place of the group. When rules have put the character between two others, two more bytes follow, and the first of them is greater than the beginning of any weight.

At the other levels most characters have the same weight, the common one. I count how many of them follow each other, and write the count. When a lower weight or the end comes after them, more of them make a greater key. When a greater weight comes after them, more of them make a lower key. UTS #10, section 9.1.3, describes this.

runStart: the first byte for the counts of common weights at this level.
runLimit: the greatest count that one byte can say.
runSize: how many common weights I have not written yet.
"
Class {
	#name : 'CollationKeyWriter',
	#superclass : 'Object',
	#instVars : [
		'options',
		'reordering',
		'reader',
		'bytes',
		'runStart',
		'runLimit',
		'runSize'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationKeyWriter class >> options: aCollationOptions reordering: aReordering reader: aReader [

	^ self basicNew setOptions: aCollationOptions reordering: aReordering reader: aReader
]

{ #category : 'accessing' }
CollationKeyWriter >> key [

	| strength |
	strength := options strength.
	self writePrimaries.
	strength > 1 ifTrue: [ self writeSecondaries ].
	options caseLevel ifTrue: [ self writeCases ].
	strength > 2 ifTrue: [ self writeTertiaries ].
	strength > 3 ifTrue: [ self writeQuaternaries ].
	strength > 4 ifTrue: [ self writeCodePoints ].
	^ CollationKey fromBytes: bytes contents
]

{ #category : 'initialization' }
CollationKeyWriter >> setOptions: aCollationOptions reordering: aReordering reader: aReader [

	options := aCollationOptions.
	reordering := aReordering.
	reader := aReader.
	bytes := WriteStream on: (ByteArray new: 32)
]

{ #category : 'writing weights' }
CollationKeyWriter >> startLevel [

	bytes nextPut: 1
]

{ #category : 'writing runs' }
CollationKeyWriter >> startRunsAt: aByte limit: aNumber [

	runStart := aByte.
	runLimit := aNumber.
	runSize := 0
]

{ #category : 'writing weights' }
CollationKeyWriter >> write: weight common: common [
	"A weight has 14 bits."

	weight = common ifTrue: [
			runSize := runSize + 1.
			^ self ].
	self writeRunBeforeGreater: weight > common.
	bytes
		nextPut: (weight bitShift: -8) + (weight > common
					 ifTrue: [ 16r83 ]
					 ifFalse: [ 2 ]);
		nextPut: (weight bitAnd: 16rFF)
]

{ #category : 'writing levels' }
CollationKeyWriter >> writeCases [

	| upperFirst |
	upperFirst := options caseFirst = #upper.
	self
		startLevel;
		startRunsAt: 16r42 limit: 32.
	self
		writeWeights: [
				| case |
				case := reader nextCase: options strength = 1.
				(upperFirst and: [ case > 0 ])
					ifTrue: [ 4 - case ]
					ifFalse: [ case ] ]
		common: (upperFirst
				 ifTrue: [ 3 ]
				 ifFalse: [ 1 ])
]

{ #category : 'writing weights' }
CollationKeyWriter >> writeCodePoint: code [

	code < 16r80 ifTrue: [ ^ bytes nextPut: code ].
	code < 16r800
		ifTrue: [ bytes nextPut: 16rC0 + (code bitShift: -6) ]
		ifFalse: [
				code < 16r10000
					ifTrue: [ bytes nextPut: 16rE0 + (code bitShift: -12) ]
					ifFalse: [
							bytes
								nextPut: 16rF0 + (code bitShift: -18);
								nextPut: 16r80 + ((code bitShift: -12) bitAnd: 16r3F) ].
				bytes nextPut: 16r80 + ((code bitShift: -6) bitAnd: 16r3F) ].
	bytes nextPut: 16r80 + (code bitAnd: 16r3F)
]

{ #category : 'writing levels' }
CollationKeyWriter >> writeCodePoints [
	"The bytes are those of UTF-8 for the next code point, so that 0 is left for U+FFFE, the lowest of all."

	bytes nextPut: 1.
	reader text do: [ :each |
			| code |
			code := each asInteger.
			code = 16rFFFE
				ifTrue: [ bytes nextPut: 0 ]
				ifFalse: [ self writeCodePoint: code + 1 ] ]
]

{ #category : 'writing levels' }
CollationKeyWriter >> writePrimaries [

	| primary |
	[ (primary := reader nextPrimary) > 0 ] whileTrue: [ self writePrimary: primary ]
]

{ #category : 'writing weights' }
CollationKeyWriter >> writePrimary: primary [

	| tail |
	self writePrimaryStart: primary.
	tail := primary bitAnd: (primary < ImplicitFlag
			         ifTrue: [ 16r3FFF ]
			         ifFalse: [ 16rFF ]).
	tail = 0 ifFalse: [
			bytes
				nextPut: 16rC0 + (tail bitShift: -8);
				nextPut: (tail bitAnd: 16rFF) ]
]

{ #category : 'writing weights' }
CollationKeyWriter >> writePrimaryStart: primary [

	(reordering isNone or: [ primary <= SeparatorPrimary ]) ifFalse: [ bytes nextPut: (reordering positionOf: primary) + 2 ].
	primary < ImplicitFlag
		ifTrue: [ self writeTwoBytes: 16r200 + (primary bitShift: 0 - RankShift) ]
		ifFalse: [
				| number |
				number := primary - ImplicitFlag bitShift: 0 - ImplicitShift.
				bytes nextPut: 16r80 + (number bitShift: -16).
				self writeTwoBytes: (number bitAnd: 16rFFFF) ]
]

{ #category : 'writing levels' }
CollationKeyWriter >> writeQuaternaries [
	"A shifted element has its primary weight here. All others are greater."

	| weight |
	self
		startLevel;
		startRunsAt: 16rC0 limit: 16.
	reader restart.
	[ (weight := reader nextQuaternary: CollationReordering none) > 0 ] whileTrue: [
			weight = UnshiftedWeight
				ifTrue: [ runSize := runSize + 1 ]
				ifFalse: [
						self writeRunBeforeGreater: weight > UnshiftedWeight.
						weight > UnshiftedWeight
							ifTrue: [ bytes nextPut: 16rE0 + weight - UnshiftedWeight ]
							ifFalse: [ self writeShiftedPrimary: weight ] ] ].
	self writeRunBeforeGreater: false
]

{ #category : 'writing runs' }
CollationKeyWriter >> writeRunBeforeGreater: aBoolean [

	runSize = 0 ifTrue: [ ^ self ].
	[ runSize > runLimit ] whileTrue: [
			bytes nextPut: runStart + runLimit.
			runSize := runSize - runLimit ].
	bytes nextPut: (aBoolean
			 ifTrue: [ runStart + (2 * runLimit) + 1 - runSize ]
			 ifFalse: [ runStart + runSize - 1 ]).
	runSize := 0
]

{ #category : 'writing levels' }
CollationKeyWriter >> writeSecondaries [

	self
		startLevel;
		startRunsAt: 16r42 limit: 32.
	options backwards ifTrue: [
			reader secondariesBackwards do: [ :each | self write: (each bitShift: 0 - SecondaryShift) common: CommonSecondary ].
			^ self writeRunBeforeGreater: false ].
	self writeWeights: [ reader nextSecondary bitShift: 0 - SecondaryShift ] common: CommonSecondary
]

{ #category : 'writing weights' }
CollationKeyWriter >> writeShiftedPrimary: primary [
	"The weights of others begin with greater bytes here. So the last two bytes are always there."

	self writePrimaryStart: primary.
	self writeTwoBytes: (primary bitAnd: 16r3FFF)
]

{ #category : 'writing levels' }
CollationKeyWriter >> writeTertiaries [

	| withCase upperFirst common |
	withCase := options caseFirst ~= #off and: [ options caseLevel not ].
	upperFirst := options caseFirst = #upper.
	common := withCase & upperFirst
		          ifTrue: [ (CaseMask bitShift: 0 - TertiaryShift) + CommonTertiary ]
		          ifFalse: [ CommonTertiary ].
	self
		startLevel;
		startRunsAt: 16r42 limit: 32.
	self writeWeights: [ (reader nextTertiary: upperFirst withCase: withCase) bitShift: 0 - TertiaryShift ] common: common
]

{ #category : 'writing weights' }
CollationKeyWriter >> writeTwoBytes: anInteger [

	bytes
		nextPut: (anInteger bitShift: -8);
		nextPut: (anInteger bitAnd: 16rFF)
]

{ #category : 'writing weights' }
CollationKeyWriter >> writeWeights: aBlock common: common [
	"aBlock answers the next weight of the reader, or 0 after the last one."

	| weight |
	reader restart.
	[ (weight := aBlock value) > 0 ] whileTrue: [ self write: weight common: common ].
	self writeRunBeforeGreater: false
]
