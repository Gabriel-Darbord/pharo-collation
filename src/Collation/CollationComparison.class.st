"
I compare the elements of two strings level by level, as UTS #10 describes it. A `Collator` makes me when its quick comparison finds no answer.
"
Class {
	#name : 'CollationComparison',
	#superclass : 'Object',
	#instVars : [
		'options',
		'reordering',
		'left',
		'right'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationComparison class >> options: aCollationOptions reordering: aReordering left: aReader right: anotherReader [

	^ self basicNew
		  setOptions: aCollationOptions
		  reordering: aReordering
		  left: aReader
		  right: anotherReader
]

{ #category : 'private' }
CollationComparison >> compare: leftWeights withAll: rightWeights [

	1 to: (leftWeights size min: rightWeights size) do: [ :index |
			| difference |
			difference := (leftWeights at: index) - (rightWeights at: index).
			difference = 0 ifFalse: [ ^ difference sign ] ].
	^ (leftWeights size - rightWeights size) sign
]

{ #category : 'comparing levels' }
CollationComparison >> compareCases [
	"At the first level alone, the case of an accent would tell apart letters that only an accent tells apart."

	| onlyWithPrimary result |
	onlyWithPrimary := options strength = 1.
	result := self compareWeights: [ :reader | reader nextCase: onlyWithPrimary ].
	^ options caseFirst = #upper
		  ifTrue: [ result negated ]
		  ifFalse: [ result ]
]

{ #category : 'comparing levels' }
CollationComparison >> compareCodePoints [
	"U+FFFE is lower than all others."

	| leftText rightText |
	leftText := left text.
	rightText := right text.
	1 to: (leftText size min: rightText size) do: [ :index |
			| leftCode rightCode |
			leftCode := leftText basicAt: index.
			rightCode := rightText basicAt: index.
			leftCode = rightCode ifFalse: [
					leftCode = 16rFFFE ifTrue: [ ^ -1 ].
					rightCode = 16rFFFE ifTrue: [ ^ 1 ].
					^ leftCode < rightCode
						  ifTrue: [ -1 ]
						  ifFalse: [ 1 ] ] ].
	^ (leftText size - rightText size) sign
]

{ #category : 'comparing levels' }
CollationComparison >> comparePrimaries [
	"Scripts change places only here: two equal weights stay equal."

	| leftWeight rightWeight |
	[
		leftWeight := left nextPrimary.
		rightWeight := right nextPrimary.
		leftWeight = rightWeight ] whileTrue: [ leftWeight = 0 ifTrue: [ ^ 0 ] ].
	^ (reordering weightOf: leftWeight) < (reordering weightOf: rightWeight)
		  ifTrue: [ -1 ]
		  ifFalse: [ 1 ]
]

{ #category : 'comparing levels' }
CollationComparison >> compareQuaternaries [

	(left hasQuaternaries or: [ right hasQuaternaries ]) ifFalse: [ ^ 0 ].
	^ self compareWeights: [ :reader | reader nextQuaternary: reordering ]
]

{ #category : 'comparing levels' }
CollationComparison >> compareSecondaries [

	options backwards ifTrue: [ ^ self compare: left secondariesBackwards withAll: right secondariesBackwards ].
	^ self compareWeights: [ :reader | reader nextSecondary ]
]

{ #category : 'comparing levels' }
CollationComparison >> compareTertiaries [

	| withCase upperFirst |
	withCase := options caseFirst ~= #off and: [ options caseLevel not ].
	upperFirst := options caseFirst = #upper.
	^ self compareWeights: [ :reader | reader nextTertiary: upperFirst withCase: withCase ]
]

{ #category : 'private' }
CollationComparison >> compareWeights: aBlock [
	"aBlock answers the next weight of a reader, or 0 after the last one."

	| leftWeight rightWeight |
	left restart.
	right restart.
	[
		leftWeight := aBlock value: left.
		rightWeight := aBlock value: right.
		leftWeight = rightWeight ] whileTrue: [ leftWeight = 0 ifTrue: [ ^ 0 ] ].
	^ leftWeight < rightWeight
		  ifTrue: [ -1 ]
		  ifFalse: [ 1 ]
]

{ #category : 'comparing' }
CollationComparison >> result [
	"Answer -1, 0 or 1."

	| strength result |
	strength := options strength.
	(result := self comparePrimaries) = 0 ifFalse: [ ^ result ].
	(strength > 1 and: [ (result := self compareSecondaries) ~= 0 ]) ifTrue: [ ^ result ].
	(options caseLevel and: [ (result := self compareCases) ~= 0 ]) ifTrue: [ ^ result ].
	(strength > 2 and: [ (result := self compareTertiaries) ~= 0 ]) ifTrue: [ ^ result ].
	(strength > 3 and: [ (result := self compareQuaternaries) ~= 0 ]) ifTrue: [ ^ result ].
	^ strength > 4
		  ifTrue: [ self compareCodePoints ]
		  ifFalse: [ 0 ]
]

{ #category : 'initialization' }
CollationComparison >> setOptions: aCollationOptions reordering: aReordering left: aReader right: anotherReader [

	options := aCollationOptions.
	reordering := aReordering.
	left := aReader.
	right := anotherReader
]
