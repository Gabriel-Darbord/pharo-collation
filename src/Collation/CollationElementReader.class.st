"
I read the collation elements of a string, one character or contraction at a time, and I keep those that I have read. Two readers compare two strings: they first read only what they need to find a difference between primary weights. The elements of the whole text are there when the other levels need them.

```smalltalk
| reader |
reader := CollationElementReader on: 'ab' table: CollationTable root.
reader nextPrimary < reader nextPrimary. ""true""
```

text: the text, in the normalization form D.
string: the text, or a copy of it where some marks are at the place where I read them.
position: the index in string of the last character that I have read.
numeric: whether a run of decimal digits stands for its value.
variableTop: the last primary weight of the variable elements that I shift to the fourth level, or 0. A shifted element keeps only its primary weight.
isAfterVariable: whether marks have to disappear, because they follow a shifted element.
elements: the elements that I have read. Only the first ones count.
index: the index of the element that the last message about weights has answered.
"
Class {
	#name : 'CollationElementReader',
	#superclass : 'Object',
	#instVars : [
		'table',
		'normalizer',
		'string',
		'size',
		'position',
		'numeric',
		'variableTop',
		'isAfterVariable',
		'elements',
		'count',
		'index',
		'text'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationElementReader class >> on: aString table: aTable [

	^ self
		  on: aString
		  table: aTable
		  numeric: false
		  variableTop: 0
]

{ #category : 'instance creation' }
CollationElementReader class >> on: aString table: aTable numeric: aBoolean variableTop: aPrimary [

	^ self new
		  setString: aString
		  table: aTable
		  numeric: aBoolean
		  variableTop: aPrimary
]

{ #category : 'reading' }
CollationElementReader >> add: element [

	variableTop > 0 ifTrue: [
			| primary |
			primary := element bitShift: 0 - PrimaryShift.
			primary = 0
				ifTrue: [ isAfterVariable ifTrue: [ ^ self ] ]
				ifFalse: [
						isAfterVariable := primary <= variableTop and: [ primary > SeparatorPrimary ].
						isAfterVariable ifTrue: [ ^ self store: (primary bitShift: PrimaryShift) ] ] ].
	self store: element
]

{ #category : 'numbers' }
CollationElementReader >> addNumber: digits [
	"The first weight has the size and the first digit. A size of 255 or more has weights of its own, after one that is greater than those of all shorter numbers."

	| start length sizes |
	start := 1.
	[ start < digits size and: [ (digits at: start) = 0 ] ] whileTrue: [ start := start + 1 ].
	length := digits size - start + 1.
	length < 255
		ifTrue: [ self addNumericWeight: (length bitShift: 6) + (digits at: start) ]
		ifFalse: [
				sizes := OrderedCollection new.
				[ length > 0 ] whileTrue: [
						sizes addFirst: (length bitAnd: 16r1FFF).
						length := length bitShift: -13 ].
				self addNumericWeight: (255 bitShift: 6) + sizes size.
				sizes do: [ :each | self addNumericWeight: 1 + each ].
				start := start - 1 ].
	start + 1 to: digits size by: 4 do: [ :each | self addNumericWeight: 1 + (self valueOf: digits from: each upTo: digits size) ]
]

{ #category : 'numbers' }
CollationElementReader >> addNumberFrom: firstDigit [
	"Read all the digits of a number, without the zeros before it. Its elements hold its size first, so that 9 comes before 10."

	| digits |
	digits := OrderedCollection with: firstDigit.
	[ position < size ] whileTrue: [
			(normalizer digitValueOf: (string basicAt: position + 1)) ifNil: [ ^ self addNumber: digits ] ifNotNil: [ :digit |
					digits add: digit.
					position := position + 1 ] ].
	self addNumber: digits
]

{ #category : 'numbers' }
CollationElementReader >> addNumericWeight: anInteger [

	self add: (CollationWeights primary: table scripts numbers + anInteger)
]

{ #category : 'accessing' }
CollationElementReader >> allElements [

	[ self fetch ] whileTrue.
	^ elements first: count
]

{ #category : 'accessing' }
CollationElementReader >> count [

	^ count
]

{ #category : 'accessing' }
CollationElementReader >> elements [

	^ elements
]

{ #category : 'contractions' }
CollationElementReader >> elementsAfter: aContext from: firstMatch [
	"Go on as long as the text continues a contraction, and take the longest that has elements, or firstMatch. Marks further away can still continue it: UTS #10, section 7.2, rules S2.1 to S2.1.3. Answer nil when there is no match to continue."

	| context longest end |
	context := aContext.
	longest := firstMatch.
	end := position.
	end + 1 to: size do: [ :next |
			context := context nextAt: (string basicAt: next).
			context ifNil: [ ^ self elementsOf: longest upTo: end ].
			context elements ifNotNil: [
					longest := context.
					end := next ] ].
	^ self elementsOf: longest upTo: end
]

{ #category : 'contractions' }
CollationElementReader >> elementsInContext: context [
	"A character alone is always a match that marks further away can continue, even when it has no elements in the table. After a prefix, it is one only when the prefix and the character have elements. Answer nil when only a text that is not there has elements."

	context prefixes ifNotNil: [ :prefixes |
			prefixes do: [ :each |
					(self isAfter: each key) ifTrue: [
							| after |
							after := each value.
							(self elementsAfter: after from: (after elements ifNotNil: [ after ])) ifNotNil: [ :found | ^ found ] ] ] ].
	^ self elementsAfter: context from: context
]

{ #category : 'contractions' }
CollationElementReader >> elementsOf: context upTo: end [

	context ifNil: [ ^ nil ].
	position := end.
	^ (self extend: context) elements
]

{ #category : 'contractions' }
CollationElementReader >> extend: aContext [
	"Answer the context after the marks that continue the contraction, although other marks stand before them. Those others stay to be read."

	| context next lastClass class |
	context := aContext.
	next := position + 1.
	lastClass := 0.
	[ context next isNotNil and: [ next <= size and: [ (class := normalizer combiningClassOf: (string basicAt: next)) > 0 ] ] ]
		whileTrue: [
				| longer |
				longer := lastClass < class ifTrue: [ context nextAt: (string basicAt: next) ].
				(longer isNotNil and: [ longer elements isNotNil ])
					ifTrue: [
							context := longer.
							self moveToPosition: next ]
					ifFalse: [ lastClass := class ].
				next := next + 1 ].
	^ context
]

{ #category : 'reading' }
CollationElementReader >> fetch [
	"Read the elements of the next character or contraction. There can be none. Answer false at the end of the text."

	| codePoint entry |
	position < size ifFalse: [ ^ false ].
	position := position + 1.
	codePoint := string basicAt: position.
	numeric ifTrue: [
			(normalizer digitValueOf: codePoint) ifNotNil: [ :digit |
					self addNumberFrom: digit.
					^ true ] ].
	entry := table entryAt: codePoint.
	entry ifNil: [ self add: (table implicitElementOf: codePoint) ] ifNotNil: [
			entry >= 0
				ifTrue: [ self add: entry ]
				ifFalse: [
						entry := table complexEntryAt: entry.
						entry isArray ifFalse: [ entry := (self elementsInContext: entry) ifNil: [ { (table implicitElementOf: codePoint) } ] ].
						entry do: [ :each | self add: each ] ] ].
	^ true
]

{ #category : 'weights' }
CollationElementReader >> hasQuaternaries [
	"Answer whether an element was shifted, or has a weight at the fourth level."

	1 to: count do: [ :each |
			| element |
			element := elements at: each.
			((element bitAnd: QuaternaryMask) > 0 or: [ (element bitAnd: NonPrimaryMask) = 0 ]) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'contractions' }
CollationElementReader >> isAfter: prefix [
	"Answer whether prefix comes before the character that I am reading."

	| start |
	start := position - 1 - prefix size.
	start >= 0 ifFalse: [ ^ false ].
	1 to: prefix size do: [ :each | (string basicAt: start + each) = (prefix basicAt: each) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'contractions' }
CollationElementReader >> moveToPosition: markIndex [
	"Put a mark right after the contraction that it continues, and take it as read."

	| mark |
	string == text ifTrue: [ string := text asWideString copy ].
	mark := string basicAt: markIndex.
	markIndex to: position + 2 by: -1 do: [ :each | string basicAt: each put: (string basicAt: each - 1) ].
	position := position + 1.
	string basicAt: position put: mark
]

{ #category : 'weights' }
CollationElementReader >> nextCase: onlyWithPrimary [
	"Answer the case of the next element plus 1, or 0 after the last one. Only the elements that have a secondary weight count, or those with a primary weight too."

	[ index < count ] whileTrue: [
			| element |
			element := elements at: (index := index + 1).
			((element bitAnd: SecondaryMask) > 0 and: [ onlyWithPrimary not or: [ element > NonPrimaryMask ] ]) ifTrue: [
				^ ((element bitAnd: CaseMask) bitShift: 0 - CaseShift) + 1 ] ].
	^ 0
]

{ #category : 'weights' }
CollationElementReader >> nextPrimary [
	"Answer the next primary weight that counts at the first level, or 0 after the last one."

	[ index < count or: [ self fetch ] ] whileTrue: [
			index < count ifTrue: [
					| element |
					element := elements at: (index := index + 1).
					(element > NonPrimaryMask and: [ (element bitAnd: NonPrimaryMask) > 0 ]) ifTrue: [ ^ element bitShift: 0 - PrimaryShift ] ] ].
	^ 0
]

{ #category : 'weights' }
CollationElementReader >> nextQuaternary: aReordering [
	"Answer the primary weight of the next shifted element, a greater number for another element, or 0 after the last one."

	| element |
	index < count ifFalse: [ ^ 0 ].
	element := elements at: (index := index + 1).
	^ (element bitAnd: NonPrimaryMask) = 0
		  ifTrue: [ aReordering weightOf: (element bitShift: 0 - PrimaryShift) ]
		  ifFalse: [ UnshiftedWeight + (element bitAnd: QuaternaryMask) ]
]

{ #category : 'weights' }
CollationElementReader >> nextSecondary [
	"Answer the next secondary weight that is not 0, or 0 after the last one. All the elements have to be there."

	[ index < count ] whileTrue: [
			| weight |
			weight := (elements at: (index := index + 1)) bitAnd: SecondaryMask.
			weight > 0 ifTrue: [ ^ weight ] ].
	^ 0
]

{ #category : 'weights' }
CollationElementReader >> nextTertiary: upperFirst withCase: withCase [
	"Answer the next tertiary weight that is not 0, or 0 after the last one. The case can come before the weight. A mark that differs only at this level stays after the others when uppercase comes first."

	[ index < count ] whileTrue: [
			| element weight |
			element := elements at: (index := index + 1).
			(weight := element bitAnd: TertiaryMask) > 0 ifTrue: [
					withCase ifFalse: [ ^ weight ].
					weight := element bitAnd: CaseAndTertiaryMask.
					upperFirst ifFalse: [ ^ weight ].
					^ (element bitAnd: SecondaryMask) = 0
						  ifTrue: [ weight bitOr: CaseMask ]
						  ifFalse: [ weight bitXor: CaseMask ] ] ].
	^ 0
]

{ #category : 'initialization' }
CollationElementReader >> normalize: aString [

	^ normalizer normalize: aString
]

{ #category : 'accessing' }
CollationElementReader >> position [

	^ position
]

{ #category : 'accessing' }
CollationElementReader >> restart [
	"Read the elements again from the first one, for another level."

	index := 0
]

{ #category : 'weights' }
CollationElementReader >> secondariesBackwards [
	"Answer the secondary weights in the order of a collator that compares them from the end. Each part between two U+FFFE has its own weights, with 0 after them."

	| result part |
	result := OrderedCollection new.
	part := OrderedCollection new.
	1 to: count do: [ :each |
			| element |
			element := elements at: each.
			(element bitShift: 0 - PrimaryShift) = SeparatorPrimary
				ifTrue: [
						result
							addAll: part reversed;
							add: 0.
						part removeAll ]
				ifFalse: [ (element bitAnd: SecondaryMask) > 0 ifTrue: [ part add: (element bitAnd: SecondaryMask) ] ] ].
	^ result
		  addAll: part reversed;
		  yourself
]

{ #category : 'initialization' }
CollationElementReader >> setString: aString table: aTable numeric: aBoolean variableTop: aPrimary [

	table := aTable.
	normalizer := CollationNormalizer default.
	text := self normalize: aString.
	string := text.
	size := string size.
	position := 0.
	numeric := aBoolean.
	variableTop := aPrimary.
	isAfterVariable := false.
	elements := Array new: size + 8.
	count := 0.
	index := 0
]

{ #category : 'reading' }
CollationElementReader >> store: element [

	count = elements size ifTrue: [ elements := elements grownBy: count + 8 ].
	elements at: (count := count + 1) put: element
]

{ #category : 'accessing' }
CollationElementReader >> text [

	^ text
]

{ #category : 'numbers' }
CollationElementReader >> valueOf: digits from: start upTo: end [
	"Four digits. Numbers of the same size compare from the left, so zeros can fill the last piece."

	| value |
	value := 0.
	start to: start + 3 do: [ :each |
			value := value * 10 + (each <= end
				          ifTrue: [ digits at: each ]
				          ifFalse: [ 0 ]) ].
	^ value
]
