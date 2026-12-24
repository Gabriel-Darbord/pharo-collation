"
I am a place in the order that the rules of a language make. All the nodes that follow a primary weight of the root order are linked in a list, in their order. A node differs from the one before it at a level: one primary difference can have several secondary ones after it, and so on.

A `CollationTailoring` makes me. It gives weights to the nodes when it has read all the rules.

index: my number among all the nodes, which stands for my weights until they are known.
level: 1 to 4.
weight: the weight at this level, for a node of the root order.
isTailored: whether a rule made me. The others are weights of the root order.
hasSecondaryBefore: whether a node with a secondary weight below the common one follows me. The common weight then has a node too, after that one.
hasTertiaryBefore: the same for the tertiary weight.
place: where the rules have the relation that made me, or nil.
element: my collation element, once it is known.
"
Class {
	#name : 'CollationNode',
	#superclass : 'Object',
	#instVars : [
		'index',
		'level',
		'weight',
		'isTailored',
		'hasSecondaryBefore',
		'hasTertiaryBefore',
		'previous',
		'next',
		'place',
		'element'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'instance creation' }
CollationNode class >> level: aNumber weight: aWeight [

	^ self basicNew setLevel: aNumber weight: aWeight isTailored: false
]

{ #category : 'instance creation' }
CollationNode class >> tailoredAt: aNumber [

	^ self basicNew setLevel: aNumber weight: nil isTailored: true
]

{ #category : 'enumerating' }
CollationNode >> countAt: aLevel [
	"Answer how many nodes of this level the rules have put in a row, from me on. Weaker nodes between them do not count, and a node of the root order ends the row."

	| count node |
	count := 1.
	node := next.
	[ node isNil or: [ node level < aLevel ] ] whileFalse: [
			node level = aLevel ifTrue: [
					node isTailored ifFalse: [ ^ count ].
					count := count + 1 ].
			node := node next ].
	^ count
]

{ #category : 'accessing' }
CollationNode >> element [

	^ element
]

{ #category : 'accessing' }
CollationNode >> element: anInteger [

	element := anInteger
]

{ #category : 'testing' }
CollationNode >> hasAnyBefore [

	^ hasSecondaryBefore or: [ hasTertiaryBefore ]
]

{ #category : 'accessing' }
CollationNode >> hasSecondaryBefore: aBoolean [

	hasSecondaryBefore := aBoolean
]

{ #category : 'accessing' }
CollationNode >> hasTertiaryBefore [

	^ hasTertiaryBefore
]

{ #category : 'accessing' }
CollationNode >> hasTertiaryBefore: aBoolean [

	hasTertiaryBefore := aBoolean
]

{ #category : 'accessing' }
CollationNode >> hasWeightBeforeAt: aLevel [

	^ aLevel = 2
		  ifTrue: [ hasSecondaryBefore ]
		  ifFalse: [ hasTertiaryBefore ]
]

{ #category : 'accessing' }
CollationNode >> index [

	^ index
]

{ #category : 'accessing' }
CollationNode >> index: anInteger [

	index := anInteger
]

{ #category : 'linking' }
CollationNode >> insertAfter: aNode [

	previous := aNode.
	next := aNode next.
	aNode next: self.
	next ifNotNil: [ next previous: self ]
]

{ #category : 'testing' }
CollationNode >> isTailored [

	^ isTailored
]

{ #category : 'accessing' }
CollationNode >> level [

	^ level
]

{ #category : 'accessing' }
CollationNode >> next [

	^ next
]

{ #category : 'accessing' }
CollationNode >> next: aNode [

	next := aNode
]

{ #category : 'enumerating' }
CollationNode >> nextNodesDo: aBlock [

	| node |
	node := next.
	[ node isNil ] whileFalse: [
			aBlock value: node.
			node := node next ]
]

{ #category : 'accessing' }
CollationNode >> place [

	^ place
]

{ #category : 'accessing' }
CollationNode >> place: aRulePlace [

	place := aRulePlace
]

{ #category : 'accessing' }
CollationNode >> previous [

	^ previous
]

{ #category : 'accessing' }
CollationNode >> previous: aNode [

	previous := aNode
]

{ #category : 'initialization' }
CollationNode >> setLevel: aNumber weight: aWeight isTailored: aBoolean [

	level := aNumber.
	weight := aWeight.
	isTailored := aBoolean.
	hasSecondaryBefore := false.
	hasTertiaryBefore := false
]

{ #category : 'linking' }
CollationNode >> skipWeakerThan: aLevel [
	"Answer the last node after me, or myself, before the next one of this level or a stronger one."

	| node |
	node := self.
	[ node next isNotNil and: [ node next level > aLevel ] ] whileTrue: [ node := node next ].
	^ node
]

{ #category : 'accessing' }
CollationNode >> weight [

	^ weight
]
