"
I hold the options of a collator. They are those of UTS #35, part 5, section 3.3.

strength: the number of levels that count, 5 for all of them and then the code points.
shifted: whether variable elements, such as spaces and punctuation, count only at the fourth level.
maxVariable: the name of the last group of variable elements, or nil for that of the table.
caseFirst: `off`, `lower` or `upper`.
caseLevel: whether the case counts at a level of its own, between the second and the third one.
backwards: whether the second level is compared from the end of the string.
numeric: whether decimal digits stand for the value of the number that they write.
scriptOrder: the names of the groups of characters in the order that they have to take. The others follow.
"
Class {
	#name : 'CollationOptions',
	#superclass : 'Object',
	#instVars : [
		'strength',
		'shifted',
		'maxVariable',
		'caseFirst',
		'caseLevel',
		'backwards',
		'numeric',
		'scriptOrder'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'accessing' }
CollationOptions class >> strengths [

	^ #( #primary #secondary #tertiary #quaternary #identical )
]

{ #category : 'comparing' }
CollationOptions >> = anObject [

	^ self class = anObject class and: [ self values = anObject values ]
]

{ #category : 'accessing' }
CollationOptions >> backwards [

	^ backwards
]

{ #category : 'accessing' }
CollationOptions >> backwards: aBoolean [

	backwards := aBoolean
]

{ #category : 'accessing' }
CollationOptions >> caseFirst [

	^ caseFirst
]

{ #category : 'accessing' }
CollationOptions >> caseFirst: aSymbol [

	caseFirst := self check: aSymbol in: #( #off #lower #upper ) of: 'caseFirst'
]

{ #category : 'accessing' }
CollationOptions >> caseLevel [

	^ caseLevel
]

{ #category : 'accessing' }
CollationOptions >> caseLevel: aBoolean [

	caseLevel := aBoolean
]

{ #category : 'private' }
CollationOptions >> check: aValue in: values of: aName [

	^ (values anySatisfy: [ :each | each asSymbol = aValue asSymbol ])
		  ifTrue: [ aValue asSymbol ]
		  ifFalse: [
				  CollationOptionError signal: ('{1} is no value of the option {2}. The values are {3}.' format: {
							   aValue.
							   aName.
							   (', ' join: values) }) ]
]

{ #category : 'private' }
CollationOptions >> check: aValue in: values of: aName giving: results [

	self check: aValue in: values of: aName.
	^ results at: (values indexOf: aValue)
]

{ #category : 'comparing' }
CollationOptions >> hash [

	^ self values hash
]

{ #category : 'initialization' }
CollationOptions >> initialize [

	super initialize.
	strength := 3.
	shifted := false.
	caseFirst := #off.
	caseLevel := false.
	backwards := false.
	numeric := false.
	scriptOrder := #(  )
]

{ #category : 'accessing' }
CollationOptions >> maxVariable [

	^ maxVariable
]

{ #category : 'accessing' }
CollationOptions >> maxVariable: aName [

	maxVariable := self check: aName in: #( #space #punct #symbol #currency ) of: 'maxVariable'
]

{ #category : 'accessing' }
CollationOptions >> numeric [

	^ numeric
]

{ #category : 'accessing' }
CollationOptions >> numeric: aBoolean [

	numeric := aBoolean
]

{ #category : 'copying' }
CollationOptions >> postCopy [

	super postCopy.
	scriptOrder := scriptOrder copy
]

{ #category : 'rules' }
CollationOptions >> ruleOption: aName value: aString [
	"Set an option by the name and the value that it has in the rules of a language, UTS #35, part 5, section 3.3."

	aName
		caseOf: {
				([ 'strength' ] -> [
					 self strength: (self
							  check: aString
							  in: #( '1' '2' '3' '4' 'I' )
							  of: aName
							  giving: self class strengths) ]).
				([ 'alternate' ] -> [
					 self shifted: (self
							  check: aString
							  in: #( 'non-ignorable' 'shifted' )
							  of: aName
							  giving: #( false true )) ]).
				([ 'maxVariable' ] -> [ self maxVariable: aString ]).
				([ 'caseFirst' ] -> [ self caseFirst: aString ]).
				([ 'caseLevel' ] -> [
					 self caseLevel: (self
							  check: aString
							  in: #( 'off' 'on' )
							  of: aName
							  giving: #( false true )) ]).
				([ 'numericOrdering' ] -> [
					 self numeric: (self
							  check: aString
							  in: #( 'off' 'on' )
							  of: aName
							  giving: #( false true )) ]).
				([ 'backwards' ] -> [
					 self backwards: (self
							  check: aString
							  in: #( '2' )
							  of: aName
							  giving: #( true )) ]).
				([ 'normalization' ] -> [ self check: aString in: #( 'off' 'on' ) of: aName ]).
				([ 'hiraganaQ' ] -> [ self check: aString in: #( 'off' ) of: aName ]) }
		otherwise: [ CollationOptionError signal: ('There is no option named {1}.' format: { aName }) ]
]

{ #category : 'accessing' }
CollationOptions >> scriptOrder [

	^ scriptOrder
]

{ #category : 'accessing' }
CollationOptions >> scriptOrder: names [

	scriptOrder := names asArray collect: [ :each | each asString ]
]

{ #category : 'accessing' }
CollationOptions >> shifted [

	^ shifted
]

{ #category : 'accessing' }
CollationOptions >> shifted: aBoolean [

	shifted := aBoolean
]

{ #category : 'accessing' }
CollationOptions >> strength [

	^ strength
]

{ #category : 'accessing' }
CollationOptions >> strength: aSymbol [

	strength := self class strengths indexOf: (self check: aSymbol in: self class strengths of: 'strength')
]

{ #category : 'comparing' }
CollationOptions >> values [

	^ {
		  strength.
		  shifted.
		  maxVariable.
		  caseFirst.
		  caseLevel.
		  backwards.
		  numeric.
		  scriptOrder }
]
