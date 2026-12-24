"
I hold the layout of a collation element, and the weights that have a meaning of their own.

A collation element is one SmallInteger of 60 bits. From the highest bit to the lowest:

- 34 bits for the primary weight;
- 14 bits for the secondary weight;
- 2 bits for the case: 0 lowercase or no case, 1 mixed, 2 uppercase;
- 8 bits for the tertiary weight;
- 2 bits for the quaternary weight that a rule with `<<<<` gives.

There are two kinds of primary weights. A regular one is the rank of a weight of the table of Unicode, with 18 bits after it. An implicit one is for a character that the table does not name, such as a Han character: the highest bit, then a number of 21 bits, with 12 bits after it. The table of Unicode leaves the bits after the rank and the number at 0. The rules of a language put their characters there, between two weights of the table.

The secondary and tertiary weights of the table are spread for the same reason. A secondary weight of an element with a primary weight is always lower than that of an element without one, such as an accent.
"
Class {
	#name : 'CollationWeights',
	#superclass : 'SharedPool',
	#classVars : [
		'CaseAndTertiaryMask',
		'CaseMask',
		'CaseShift',
		'CommonSecondary',
		'CommonTail',
		'CommonTertiary',
		'FirstHanNumber',
		'FirstSiniformNumber',
		'FirstUnassignedNumber',
		'HaniBoundaryNumber',
		'ImplicitFlag',
		'ImplicitShift',
		'LastNumber',
		'LastSecondary',
		'LastTertiary',
		'MixedCaseBits',
		'NonPrimaryMask',
		'PrimaryShift',
		'QuaternaryMask',
		'RankShift',
		'ReplacementNumber',
		'SecondaryMask',
		'SecondaryOfMarks',
		'SecondaryShift',
		'SecondaryStep',
		'SeparatorPrimary',
		'TertiaryMask',
		'TertiaryOfConstructed',
		'TertiaryOfIgnorables',
		'TertiaryShift',
		'TertiaryStep',
		'UnassignedBoundaryNumber',
		'UnshiftedWeight',
		'UppercaseBits'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'weights' }
CollationWeights class >> implicitPrimary: aNumber [
	"Answer the primary weight of a character that has no weight in the table of Unicode."

	^ ImplicitFlag + (aNumber bitShift: ImplicitShift)
]

{ #category : 'class initialization' }
CollationWeights class >> initialize [
	"The first bits of a key follow from these numbers too: see `CollationKeyWriter`."

	PrimaryShift := 26.
	SecondaryShift := 12.
	CaseShift := 10.
	TertiaryShift := 2.
	NonPrimaryMask := (1 bitShift: PrimaryShift) - 1.
	CaseMask := 3 bitShift: CaseShift.
	TertiaryMask := 255 bitShift: TertiaryShift.
	CaseAndTertiaryMask := CaseMask + TertiaryMask.
	QuaternaryMask := 3.
	SecondaryMask := 16383 bitShift: SecondaryShift.
	UnshiftedWeight := 1 bitShift: 44.
	MixedCaseBits := 1.
	UppercaseBits := 2.

	CommonSecondary := 128.
	SecondaryOfMarks := 8192.
	SecondaryStep := 30.
	LastSecondary := 16383.
	CommonTertiary := 8.
	TertiaryStep := 7.
	TertiaryOfIgnorables := 216.
	TertiaryOfConstructed := 236.
	LastTertiary := 255.
	CommonTail := (CommonSecondary bitShift: SecondaryShift) + (CommonTertiary bitShift: TertiaryShift).

	RankShift := 18.
	SeparatorPrimary := 1 bitShift: RankShift.
	ImplicitShift := 12.
	ImplicitFlag := 1 bitShift: 33.
	FirstSiniformNumber := 16.
	HaniBoundaryNumber := 16rFF00.
	FirstHanNumber := 16r10000.
	UnassignedBoundaryNumber := 16r5FFF0.
	FirstUnassignedNumber := 16r60000.
	ReplacementNumber := 16r1FFFF0.
	LastNumber := 16r1FFFFF
]

{ #category : 'testing' }
CollationWeights class >> isUppercaseTertiary: tertiary [
	"Answer whether the table of Unicode gives this tertiary weight to uppercase letters, and to the kana that are not small."

	^ (tertiary between: 16r08 and: 16r0C) or: [ #( 16r0E 16r11 16r12 16r1D ) includes: tertiary ]
]

{ #category : 'weights' }
CollationWeights class >> primary: primary [
	"Answer an element with this primary weight, and the weights that most characters have at the other levels."

	^ (primary bitShift: PrimaryShift) + CommonTail
]

{ #category : 'weights' }
CollationWeights class >> primary: primary secondary: secondary case: case tertiary: tertiary quaternary: quaternary [

	^ (primary bitShift: PrimaryShift) + (secondary bitShift: SecondaryShift) + (case bitShift: CaseShift)
	  + (tertiary bitShift: TertiaryShift) + quaternary
]

{ #category : 'weights' }
CollationWeights class >> primary: primary secondary: secondary tertiary: tertiary [
	"The case follows from the tertiary weight, when the table of Unicode gives it."

	^ self
		  primary: primary
		  secondary: secondary
		  case: 0
		  tertiary: tertiary
		  quaternary: 0
]

{ #category : 'weights' }
CollationWeights class >> primary: primary unicodeSecondary: secondary tertiary: tertiary [
	"Answer the element for weights as the table of Unicode writes them. Its secondary weights go from 16r20 to 16r127, its tertiary weights from 2 to 16r1F."

	^ self
		  primary: primary
		  secondary: (primary = 0
				   ifTrue: [ secondary - 16r20 * SecondaryStep + SecondaryOfMarks ]
				   ifFalse: [ CommonSecondary ])
		  case: ((self isUppercaseTertiary: tertiary)
				   ifTrue: [ UppercaseBits ]
				   ifFalse: [ 0 ])
		  tertiary: tertiary - 2 * TertiaryStep + CommonTertiary
		  quaternary: 0
]

{ #category : 'weights' }
CollationWeights class >> primaryOfRank: anInteger [

	^ anInteger bitShift: RankShift
]
