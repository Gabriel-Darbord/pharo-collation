"
I know which weights the root order uses, so that the rules of a language put their characters in the free space between them.

weights: for a primary weight, the arrays of a secondary and a tertiary weight that the root order uses with it, sorted. Those of the primary weight 0 belong to accents. A primary weight that only has the common weights is not there.
common: the array of the two common weights.
"
Class {
	#name : 'CollationRootWeights',
	#superclass : 'Object',
	#instVars : [
		'scripts',
		'weights',
		'common'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'instance creation' }
CollationRootWeights class >> on: aCollationTable [

	^ self basicNew setTable: aCollationTable
]

{ #category : 'private' }
CollationRootWeights >> elementOf: aMark [

	^ CollationWeights
		  primary: 0
		  secondary: aMark first
		  case: 0
		  tertiary: aMark second
		  quaternary: 0
]

{ #category : 'accessing' }
CollationRootWeights >> firstMark [

	^ self elementOf: (weights at: 0) first
]

{ #category : 'accessing' }
CollationRootWeights >> lastMark [

	^ self elementOf: (weights at: 0) last
]

{ #category : 'accessing' }
CollationRootWeights >> lastTertiaryOf: primary [

	^ (self tertiariesOf: primary) last
]

{ #category : 'private' }
CollationRootWeights >> mark: aBlock last: aBoolean [

	^ aBoolean
		  ifTrue: [ marks reversed detect: aBlock ifNone: nil ]
		  ifFalse: [ marks detect: aBlock ifNone: nil ]
]

{ #category : 'weights after' }
CollationRootWeights >> primaryAfter: primary [
	"Answer the next weight that a character can have."

	^ primary >= ImplicitFlag
		  ifTrue: [
				  | number |
				  number := primary - ImplicitFlag bitShift: 0 - ImplicitShift.
				  number := number = HaniBoundaryNumber
					            ifTrue: [ FirstHanNumber ]
					            ifFalse: [
							            number = TrailingBoundaryNumber
								            ifTrue: [ ReplacementNumber ]
								            ifFalse: [ number + 1 ] ].
				  CollationWeights implicitPrimary: number ]
		  ifFalse: [ (primary bitShift: 0 - RankShift) + 1 bitShift: RankShift ]
]

{ #category : 'weights before' }
CollationRootWeights >> primaryBefore: primary [
	"The weight kept for numbers is not a place for characters. Between the Han characters and what comes before them, only the boundary of their group has a weight."

	| result |
	primary >= ImplicitFlag ifTrue: [
			| number |
			number := primary - ImplicitFlag bitShift: 0 - ImplicitShift.
			number = FirstHanNumber ifTrue: [ ^ CollationWeights implicitPrimary: HaniBoundaryNumber ].
			number = HaniBoundaryNumber ifTrue: [ ^ primary - 1 ].
			^ primary - (1 bitShift: ImplicitShift) ].
	result := primary - (1 bitShift: RankShift).
	^ result = scripts numbers
		  ifTrue: [ result - (1 bitShift: RankShift) ]
		  ifFalse: [ result ]
]

{ #category : 'weights after' }
CollationRootWeights >> secondaryAfter: secondary withPrimary: primary [

	^ (self weightsOf: primary) detect: [ :each | each first > secondary ] ifFound: [ :each | each first ] ifNone: [
			  primary = 0
				  ifTrue: [ LastSecondary + 1 ]
				  ifFalse: [ SecondaryOfMarks ] ]
]

{ #category : 'weights before' }
CollationRootWeights >> secondaryBefore: secondary withPrimary: primary [
	"Answer 0 when a mark has none before it."

	^ (self weightsOf: primary) reversed detect: [ :each | each first < secondary ] ifFound: [ :each | each first ] ifNone: [
			  primary = 0
				  ifTrue: [ 0 ]
				  ifFalse: [ BeforeWeight ] ]
]

{ #category : 'private' }
CollationRootWeights >> secondaryOf: element [

	^ (element bitAnd: SecondaryMask) bitShift: 0 - SecondaryShift
]

{ #category : 'initialization' }
CollationRootWeights >> setTable: aCollationTable [

	scripts := aCollationTable scripts.
	common := {
		          CommonSecondary.
		          CommonTertiary }.
	weights := Dictionary new.
	aCollationTable elementsDo: [ :element |
			| pair primary |
			primary := element bitShift: 0 - PrimaryShift.
			pair := {
				        (self secondaryOf: element).
				        (self tertiaryOf: element) }.
			primary = 0
				ifTrue: [ (weights at: 0 ifAbsentPut: [ Set new ]) add: pair ]
				ifFalse: [ pair = common ifFalse: [ (weights at: primary ifAbsentPut: [ Set with: common ]) add: pair ] ] ].
	weights := weights collect: [ :each |
		           each asArray sort: [ :a :b | a first < b first or: [ a first = b first and: [ a second <= b second ] ] ] ]
]

{ #category : 'private' }
CollationRootWeights >> tertiariesOf: primary [

	^ tertiaries at: primary ifAbsent: [ { CommonTertiary } ]
]

{ #category : 'weights after' }
CollationRootWeights >> tertiaryAfter: tertiary withPrimary: primary secondary: secondary [

	secondary = 0 ifTrue: [
			^ tertiary < TertiaryOfOneIgnorable
				  ifTrue: [ TertiaryOfOneIgnorable ]
				  ifFalse: [ LastTertiary + 1 ] ].
	^ (self weightsOf: primary)
		  detect: [ :each | each first = secondary and: [ each second > tertiary ] ]
		  ifFound: [ :each | each second ]
		  ifNone: [ TertiaryOfIgnorables ]
]

{ #category : 'weights before' }
CollationRootWeights >> tertiaryBefore: tertiary withPrimary: primary secondary: secondary [

	secondary = 0 ifTrue: [ ^ 0 ].
	^ (self weightsOf: primary) reversed
		  detect: [ :each | each first = secondary and: [ each second < tertiary ] ]
		  ifFound: [ :each | each second ]
		  ifNone: [ BeforeWeight ]
]

{ #category : 'private' }
CollationRootWeights >> tertiaryOf: element [

	^ (element bitAnd: TertiaryMask) bitShift: 0 - TertiaryShift
]

{ #category : 'accessing' }
CollationRootWeights >> weightsOf: primary [
	"Answer arrays of a secondary and a tertiary weight, sorted."

	^ weights at: primary ifAbsent: [ { common } ]
]
