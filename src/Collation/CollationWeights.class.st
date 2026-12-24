"
I hold the layout of a collation element, and the weights that have a meaning of their own.

A collation element is one SmallInteger of 60 bits. From the highest bit to the lowest:

- 30 bits for the primary weight;
- 14 bits for the secondary weight;
- 2 bits for the case: 0 lowercase or no case, 1 mixed, 2 uppercase;
- 12 bits for the tertiary weight;
- 2 bits for the quaternary weight that a rule with `<<<<` gives.

There are two kinds of primary weights. A regular one is the rank of a weight of the table of Unicode, with 14 bits after it. An implicit one is for a character that the table does not name, such as a Han character: the highest bit, then a number of 21 bits, with 8 bits after it. The table of Unicode leaves the bits after the rank and the number at 0. The rules of a language put their characters there, between two weights of the table.

The secondary and tertiary weights of the table are spread for the same reason. A secondary weight of an element with a primary weight is always lower than that of an element without one, such as an accent.

The table of Unicode tells variants of a letter apart, such as ſ and s, with a second element that has no primary weight. In the root order of CLDR the two are one element, as in the file FractionalUCA.txt of CLDR: this changes no order, and it leaves more room to the rules.
"
Class {
	#name : 'CollationWeights',
	#superclass : 'SharedPool',
	#classVars : [
		'BeforeWeight',
		'CaseAndTertiaryMask',
		'CaseMask',
		'CaseShift',
		'CommonSecondary',
		'CommonTail',
		'CommonTertiary',
		'FirstHanNumber',
		'FirstSecondaryOfMarks',
		'FirstSecondaryOfVariants',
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
		'SecondaryOfVariants',
		'SecondaryShift',
		'SecondaryStep',
		'SeparatorPrimary',
		'TertiaryMask',
		'TertiaryOfIgnorables',
		'TertiaryOfOneIgnorable',
		'TertiaryShift',
		'TertiaryStep',
		'TrailingBoundaryNumber',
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

	PrimaryShift := 30.
	SecondaryShift := 16.
	CaseShift := 14.
	TertiaryShift := 2.
	NonPrimaryMask := (1 bitShift: PrimaryShift) - 1.
	SecondaryMask := 16383 bitShift: SecondaryShift.
	CaseMask := 3 bitShift: CaseShift.
	TertiaryMask := 4095 bitShift: TertiaryShift.
	CaseAndTertiaryMask := CaseMask + TertiaryMask.
	QuaternaryMask := 3.
	MixedCaseBits := 1.
	UppercaseBits := 2.
	UnshiftedWeight := 1 bitShift: 44.

	BeforeWeight := 1.
	CommonSecondary := 256.
	SecondaryOfVariants := 16r11F.
	FirstSecondaryOfVariants := 2600.
	SecondaryOfMarks := 3840.
	FirstSecondaryOfMarks := 4096.
	SecondaryStep := 45.
	LastSecondary := 16383.
	CommonTertiary := 128.
	TertiaryStep := 96.
	TertiaryOfIgnorables := 3072.
	TertiaryOfOneIgnorable := 3584.
	LastTertiary := 4095.
	CommonTail := (CommonSecondary bitShift: SecondaryShift) + (CommonTertiary bitShift: TertiaryShift).

	RankShift := 14.
	SeparatorPrimary := 1 bitShift: RankShift.
	ImplicitShift := 8.
	ImplicitFlag := 1 bitShift: 29.
	FirstSiniformNumber := 16.
	HaniBoundaryNumber := 16r8000.
	FirstHanNumber := 16r10000.
	UnassignedBoundaryNumber := 16r5FFF0.
	FirstUnassignedNumber := 16r60000.
	TrailingBoundaryNumber := 16r1FFF00.
	ReplacementNumber := 16r1FFFF0.
	LastNumber := 16r1FFFFF
]

{ #category : 'testing' }
CollationWeights class >> isUppercaseTertiary: tertiary [
	"Answer whether the table of Unicode gives this tertiary weight to uppercase letters, and to the kana that are not small."

	^ (tertiary between: 16r08 and: 16r0C) or: [ #( 16r0E 16r11 16r12 16r1D ) includes: tertiary ]
]

{ #category : 'class initialization' }
CollationWeights class >> isVariant: element [
	"Answer whether the table of Unicode uses this element only to tell apart two variants of a character. It follows an element with a primary weight."

	^ (element bitShift: 0 - SecondaryShift)
		  between: SecondaryOfVariants - 16r21 * SecondaryStep + FirstSecondaryOfMarks
		  and: LastSecondary
]

{ #category : 'class initialization' }
CollationWeights class >> merge: variant into: element [
	"Answer one element for a character and what makes it a variant."

	| secondary |
	secondary := (variant bitShift: 0 - SecondaryShift) - FirstSecondaryOfMarks // SecondaryStep + 16r21 - SecondaryOfVariants * 100
	             + FirstSecondaryOfVariants.
	^ (element bitAnd: SecondaryMask bitInvert) + (secondary bitShift: SecondaryShift)
]

{ #category : 'class initialization' }
CollationWeights class >> primary: primary [
	"Answer an element with this primary weight, and the weights that most characters have at the other levels."

	^ (primary bitShift: PrimaryShift) + CommonTail
]

{ #category : 'class initialization' }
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

{ #category : 'class initialization' }
CollationWeights class >> primary: primary unicodeSecondary: secondary tertiary: tertiary [
	"Answer the element for weights as the table of Unicode writes them. Its secondary weights go from 16r20 to 16r127, its tertiary weights from 2 to 16r1F."

	^ self
		  primary: primary
		  secondary: (primary = 0
				   ifTrue: [ secondary - 16r21 * SecondaryStep + FirstSecondaryOfMarks ]
				   ifFalse: [ CommonSecondary ])
		  case: ((self isUppercaseTertiary: tertiary)
				   ifTrue: [ UppercaseBits ]
				   ifFalse: [ 0 ])
		  tertiary: tertiary - 2 * TertiaryStep + CommonTertiary
		  quaternary: 0
]

{ #category : 'class initialization' }
CollationWeights class >> primaryOfRank: anInteger [

	^ anInteger bitShift: RankShift
]
