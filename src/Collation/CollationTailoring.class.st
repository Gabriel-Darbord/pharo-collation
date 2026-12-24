"
I apply the rules of a language to the root order, and I make its table. A `CollationRuleParser` reads the rules and sends me one message for each of them.

I follow the way of ICU: a rule puts a character after or before another one, without a weight. I keep the characters in lists of `CollationNode`. Until all the rules are read, a negative number stands for the element of a node: its index, its level and its case. `finish` then gives weights to the nodes, evenly in the space that the root order leaves, and puts real elements in the table.

```smalltalk
| tailoring |
tailoring := CollationTailoring new.
tailoring resetTo: 'z'; relateAt: 1 prefix: '' string: 'ö' extension: ''.
(Collator on: tailoring finish options: tailoring options) collate: 'ö' with: 'z'. ""1""
```

root: the table of the root order.
table: the table that I make, a copy of root.
options: the options that the rules set.
nodes: all the nodes, by index.
primaryNodes: for each primary weight of the root order that I needed, the first node of its list.
elements: the elements of the place where the next relation goes.
parser: the reader of the rules, which knows their place, or nil.
tailoredArrays: the arrays of elements that I have put in the table.
tailoredCharacters: the code points whose entry in the table I have changed.
"
Class {
	#name : 'CollationTailoring',
	#superclass : 'Object',
	#instVars : [
		'root',
		'table',
		'options',
		'weights',
		'nodes',
		'primaryNodes',
		'elements',
		'parser',
		'tailoredArrays',
		'tailoredCharacters'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'nodes' }
CollationTailoring >> addNode: aNode [

	nodes add: aNode.
	aNode
		index: nodes size;
		place: self place.
	^ aNode
]

{ #category : 'rules' }
CollationTailoring >> before: level [
	"The next relation goes before the place of the last reset, with a difference at this level."

	| node lastElement |
	node := self nodeForElementsAt: level.
	lastElement := elements last.
	[ node level > level ] whileTrue: [ node := node previous ].
	node := (node level = level and: [ node isTailored ])
		        ifTrue: [ node previous ]
		        ifFalse: [
				        level = 1
					        ifTrue: [ self nodeBeforePrimary: node weight ]
					        ifFalse: [ self nodeBefore: node at: level ] ].
	elements at: elements size put: (self temporaryElementOf: node at: (self levelOf: lastElement))
]

{ #category : 'elements' }
CollationTailoring >> casesFor: aString count: count [

	| cases found |
	cases := Array new: count withAll: 0.
	found := 0.
	(root elementsFor: aString) do: [ :element |
			element > NonPrimaryMask ifTrue: [
					| case |
					case := (element bitAnd: CaseMask) bitShift: 0 - CaseShift.
					found := found + 1.
					found <= count
						ifTrue: [ cases at: found put: case ]
						ifFalse: [
								case = cases last ifFalse: [
										cases at: count put: MixedCaseBits.
										^ cases ] ] ] ].
	^ cases
]

{ #category : 'nodes' }
CollationTailoring >> commonNodeOf: aNode at: level [
	"A node stands for the common weight of the weaker levels, unless a lower weight has a node."

	| node |
	aNode level >= level ifTrue: [ ^ aNode ].
	(aNode hasWeightBeforeAt: level) ifFalse: [ ^ aNode ].
	node := aNode next.
	[ node isTailored or: [ node level > level or: [ node weight < (self commonWeightAt: level) ] ] ] whileTrue: [ node := node next ].
	^ node
]

{ #category : 'nodes' }
CollationTailoring >> commonWeightAt: level [

	^ level = 2
		  ifTrue: [ CommonSecondary ]
		  ifFalse: [ CommonTertiary ]
]

{ #category : 'elements' }
CollationTailoring >> element: element withCase: case [

	^ element < 0
		  ifTrue: [ ((element negated bitAnd: 3 bitInvert) + case) negated ]
		  ifFalse: [ (element bitAnd: CaseMask bitInvert) + (case bitShift: CaseShift) ]
]

{ #category : 'positions' }
CollationTailoring >> elementAtPosition: aName [

	| parts |
	parts := aName substrings: ' '.
	aName = 'top' ifTrue: [ ^ self elementAtPosition: 'last regular' ].
	aName = 'variable top' ifTrue: [ ^ self elementAtPosition: 'last variable' ].
	parts size < 2 ifTrue: [ ^ self fail: 'There is no place named ' , aName ].
	^ (parts first = 'first'
		   ifTrue: [ self firstElementOf: (parts allButFirst joinUsing: ' ') ]
		   ifFalse: [ parts first = 'last' ifTrue: [ self lastElementOf: (parts allButFirst joinUsing: ' ') ] ]) ifNil: [
		  self fail: 'There is no place named ' , aName ]
]

{ #category : 'elements' }
CollationTailoring >> elementsFor: aString [

	^ table elementsFor: aString
]

{ #category : 'private' }
CollationTailoring >> fail: aString [

	^ CollationRuleError signal: aString at: self place
]

{ #category : 'private' }
CollationTailoring >> failForSpaceAt: aNode [

	^ CollationRuleError signal: 'There is not enough space here between two characters of the root order' at: aNode place
]

{ #category : 'finishing' }
CollationTailoring >> finalElementOf: temporaryElement [

	^ (self nodeOf: temporaryElement) element + ((temporaryElement negated bitAnd: 3) bitShift: CaseShift)
]

{ #category : 'finishing' }
CollationTailoring >> finish [
	"Answer the table of the root order with all the rules that I have read."

	primaryNodes do: [ :each | self setWeightsAfter: each ].
	tailoredArrays do: [ :each |
		each withIndexDo: [ :element :index | element < 0 ifTrue: [ each at: index put: (self finalElementOf: element) ] ] ].
	tailoredCharacters do: [ :each | table compactEntryAt: each ].
	^ table
]

{ #category : 'positions' }
CollationTailoring >> firstBefore: aNode [
	"Answer the first node that a rule has put before a node of the root order, at a weaker level."

	| node |
	node := aNode.
	(node hasWeightBeforeAt: 2) ifTrue: [ node := node next next ].
	(node hasWeightBeforeAt: 3) ifTrue: [ node := node next next ].
	^ node
]

{ #category : 'positions' }
CollationTailoring >> firstElementAfterBoundary: primary [
	"No character has the primary weight at the boundary of a group. Answer the first character that a rule has put there, or the first of the group."

	| node |
	node := self nodeForPrimary: primary.
	node hasAnyBefore ifTrue: [ ^ self temporaryElementOf: (self firstBefore: node) at: 1 ].
	node next ifNotNil: [ :next | ^ self temporaryElementOf: next at: 1 ].
	^ self firstElementFrom: (CollationWeights primary: (self weights primaryAfter: primary)) at: 1
]

{ #category : 'positions' }
CollationTailoring >> firstElementFrom: element at: level [

	| node |
	node := self nodeForRootElement: element at: level.
	^ node hasAnyBefore
		  ifTrue: [ self temporaryElementOf: (self firstBefore: node) at: level ]
		  ifFalse: [ element ]
]

{ #category : 'positions' }
CollationTailoring >> firstElementOf: aName [

	| node primary |
	aName = 'tertiary ignorable' ifTrue: [ ^ 0 ].
	aName = 'secondary ignorable' ifTrue: [
			node := (self nodeForRootElement: 0 at: 3) next.
			^ (node isNotNil and: [ node isTailored and: [ node level = 3 ] ])
				  ifTrue: [ self temporaryElementOf: node at: 3 ]
				  ifFalse: [ self tertiaryIgnorableElement ] ].
	aName = 'primary ignorable' ifTrue: [ ^ self firstPrimaryIgnorable ].
	aName = 'implicit' ifTrue: [ ^ (root elementsFor: (String with: (Character value: 16r4E00))) first ].
	primary := aName = 'variable'
		           ifTrue: [ root scripts startOf: 'space' ]
		           ifFalse: [
				           aName = 'regular'
					           ifTrue: [ root variableTop + 1 ]
					           ifFalse: [ aName = 'trailing' ifTrue: [ CollationWeights implicitPrimary: TrailingBoundaryNumber ] ] ].
	^ primary ifNotNil: [ self firstElementAfterBoundary: primary ]
]

{ #category : 'positions' }
CollationTailoring >> firstPrimaryIgnorable [

	| node |
	node := self nodeForRootElement: 0 at: 2.
	[ (node := node next) isNotNil and: [ node level >= 2 ] ] whileTrue: [
			node level = 2 ifTrue: [
					node isTailored ifFalse: [ ^ self firstElementFrom: self weights firstMark at: 2 ].
					^ self temporaryElementOf: (self firstBefore: node) at: 2 ] ].
	^ self firstElementFrom: self weights firstMark at: 2
]

{ #category : 'initialization' }
CollationTailoring >> initialize [

	super initialize.
	root := CollationTable root.
	table := root copy.
	options := CollationOptions new.
	nodes := OrderedCollection new.
	primaryNodes := Dictionary new.
	elements := OrderedCollection new.
	tailoredArrays := OrderedCollection new.
	tailoredCharacters := Set new
]

{ #category : 'nodes' }
CollationTailoring >> insert: aNode after: anotherNode [

	(self addNode: aNode) insertAfter: anotherNode.
	^ aNode
]

{ #category : 'nodes' }
CollationTailoring >> insertAt: level [

	| node last |
	node := self nodeForElementsAt: level.
	last := elements last.
	(level = 1 and: [ last between: 0 and: NonPrimaryMask ]) ifTrue: [
		^ self fail: 'Nothing can come after a character without a primary weight, with a primary difference' ].
	(level = 4 and: [ last = 0 ]) ifTrue: [
		^ self fail: 'Nothing can come after a character without any weight, with a quaternary difference' ].
	node := self insertNodeAfter: node at: level.
	elements at: elements size put: (self temporaryElementOf: node at: ((self levelOf: last) min: level))
]

{ #category : 'nodes' }
CollationTailoring >> insertNodeAfter: aNode at: level [

	| node |
	node := aNode.
	level >= 2 ifTrue: [ node := self commonNodeOf: node at: 2 ].
	level >= 3 ifTrue: [ node := self commonNodeOf: node at: 3 ].
	^ self insert: (CollationNode tailoredAt: level) after: (node skipWeakerThan: level)
]

{ #category : 'positions' }
CollationTailoring >> lastElementOf: aName [

	| element level node |
	aName = 'tertiary ignorable' ifTrue: [ ^ 0 ].
	aName = 'implicit' ifTrue: [ ^ self fail: 'Nothing can come after [last implicit]' ].
	aName = 'trailing' ifTrue: [ ^ self fail: 'Nothing can come after [last trailing]' ].
	level := 1.
	aName = 'secondary ignorable' ifTrue: [
			level := 3.
			element := self tertiaryIgnorableElement ].
	aName = 'primary ignorable' ifTrue: [
			level := 2.
			element := self weights lastMark ].
	aName = 'variable' ifTrue: [ element := self lastVariableElement ].
	aName = 'regular' ifTrue: [ element := CollationWeights primary: (root scripts startOf: 'Hani') ].
	element ifNil: [ ^ nil ].
	node := (self nodeForRootElement: element at: level) skipWeakerThan: level - 1.
	^ node isTailored
		  ifTrue: [ self temporaryElementOf: node at: level ]
		  ifFalse: [ element ]
]

{ #category : 'positions' }
CollationTailoring >> lastVariableElement [

	| primary |
	primary := self weights primaryBefore: root variableTop + 1.
	^ CollationWeights
		  primary: primary
		  secondary: (self weights weightsOf: primary) last first
		  case: 0
		  tertiary: (self weights weightsOf: primary) last second
		  quaternary: 0
]

{ #category : 'elements' }
CollationTailoring >> levelOf: element [
	"Answer the first level where the element counts, and 5 when it counts nowhere."

	element < 0 ifTrue: [ ^ (element negated bitShift: -2) bitAnd: 7 ].
	element > NonPrimaryMask ifTrue: [ ^ 1 ].
	(element bitAnd: SecondaryMask) > 0 ifTrue: [ ^ 2 ].
	^ element > 0
		  ifTrue: [ 3 ]
		  ifFalse: [ 5 ]
]

{ #category : 'finishing' }
CollationTailoring >> limitOfSecondary: secondary primary: primary isTailored: aBoolean [

	(aBoolean not and: [ secondary ~= BeforeWeight ]) ifTrue: [ ^ self weights secondaryAfter: secondary withPrimary: primary ].
	^ secondary = BeforeWeight
		  ifTrue: [ CommonSecondary ]
		  ifFalse: [ SecondaryOfMarks ]
]

{ #category : 'finishing' }
CollationTailoring >> limitOfTertiary: tertiary secondary: secondary primary: primary isTailored: aBoolean [

	(aBoolean not or: [ tertiary = 0 ]) ifTrue: [ ^ self weights tertiaryAfter: tertiary withPrimary: primary secondary: secondary ].
	^ tertiary = BeforeWeight
		  ifTrue: [ CommonTertiary ]
		  ifFalse: [ TertiaryOfIgnorables ]
]

{ #category : 'nodes' }
CollationTailoring >> nodeAfter: aNode weight: weight at: level [
	"Answer the node of a weight of the root order, after the node of the stronger weights."

	| node common |
	weight = (self commonWeightAt: level) ifTrue: [ ^ self commonNodeOf: aNode at: level ].
	(weight > 0 and: [ weight < (self commonWeightAt: level) and: [ (aNode hasWeightBeforeAt: level) not ] ]) ifTrue: [
			common := CollationNode level: level weight: (self commonWeightAt: level).
			level = 2
				ifTrue: [
						common hasTertiaryBefore: aNode hasTertiaryBefore.
						aNode
							hasTertiaryBefore: false;
							hasSecondaryBefore: true ]
				ifFalse: [ aNode hasTertiaryBefore: true ].
			node := self addNode: (CollationNode level: level weight: weight).
			node insertAfter: aNode.
			(self addNode: common) insertAfter: node.
			^ node ].
	node := aNode.
	[ node next isNotNil and: [ node next level >= level ] ] whileTrue: [
			| next |
			next := node next.
			(next level = level and: [ next isTailored not ]) ifTrue: [
					next weight = weight ifTrue: [ ^ next ].
					next weight > weight ifTrue: [ ^ self insert: (CollationNode level: level weight: weight) after: node ] ].
			node := next ].
	^ self insert: (CollationNode level: level weight: weight) after: node
]

{ #category : 'nodes' }
CollationTailoring >> nodeBefore: aNode at: level [
	"Answer the node of the root order right before a weight at this level, after what the rules have put there."

	| node weight previousNode |
	node := self commonNodeOf: aNode at: 2.
	level = 3 ifTrue: [ node := self commonNodeOf: node at: 3 ].
	weight := self weightBefore: node at: level.
	node level = level ifFalse: [ ^ self nodeAfter: node weight: weight at: level ].
	node weight = 0 ifTrue: [ ^ self fail: 'Nothing can come before a character without a weight at this level' ].
	previousNode := node previous.
	[ previousNode level > level or: [ previousNode level = level and: [ previousNode isTailored ] ] ] whileTrue: [
		previousNode := previousNode previous ].
	^ (previousNode level < level
		   ifTrue: [ self commonWeightAt: level ]
		   ifFalse: [ previousNode weight ]) = weight
		  ifTrue: [ node previous ]
		  ifFalse: [ self insert: (CollationNode level: level weight: weight) after: node previous ]
]

{ #category : 'nodes' }
CollationTailoring >> nodeBeforePrimary: primary [

	primary = 0 ifTrue: [ ^ self fail: 'Nothing can come before a character without a primary weight, with a primary difference' ].
	primary <= (root scripts startOf: 'space') ifTrue: [
		^ self fail: 'Nothing can come before the first character with a primary weight' ].
	^ (self nodeForPrimary: (self weights primaryBefore: primary)) skipWeakerThan: 0
]

{ #category : 'nodes' }
CollationTailoring >> nodeForElementsAt: level [
	"Drop the last elements that are weaker than this level, and answer the node of the one that remains."

	| element |
	[ elements isNotEmpty and: [ (self levelOf: elements last) > level ] ] whileTrue: [ elements removeLast ].
	elements ifEmpty: [ elements add: 0 ].
	element := elements last.
	element < 0 ifTrue: [ ^ self nodeOf: element ].
	((element bitShift: 0 - PrimaryShift)
		 between: (CollationWeights implicitPrimary: UnassignedBoundaryNumber)
		 and: (CollationWeights implicitPrimary: TrailingBoundaryNumber) - 1) ifTrue: [
		^ self fail: 'Nothing can come beside an unassigned character' ].
	^ self nodeForRootElement: element at: level
]

{ #category : 'nodes' }
CollationTailoring >> nodeForPrimary: primary [

	^ primaryNodes at: primary ifAbsentPut: [ self addNode: (CollationNode level: 1 weight: primary) ]
]

{ #category : 'nodes' }
CollationTailoring >> nodeForRootElement: element at: level [

	| node |
	node := self nodeForPrimary: (element bitShift: 0 - PrimaryShift).
	level >= 2 ifTrue: [ node := self nodeAfter: node weight: (self weights secondaryOf: element) at: 2 ].
	level >= 3 ifTrue: [ node := self nodeAfter: node weight: (self weights tertiaryOf: element) at: 3 ].
	^ node
]

{ #category : 'elements' }
CollationTailoring >> nodeOf: temporaryElement [

	^ nodes at: (temporaryElement negated bitShift: -5)
]

{ #category : 'accessing' }
CollationTailoring >> options [

	^ options
]

{ #category : 'accessing' }
CollationTailoring >> parser: aCollationRuleParser [

	parser := aCollationRuleParser
]

{ #category : 'private' }
CollationTailoring >> place [

	^ parser ifNotNil: [ parser place ]
]

{ #category : 'rules' }
CollationTailoring >> relate: codePoint at: level [
	"Do the same for one character that is its own decomposition."

	self
		relateAt: level
		prefix: ''
		string: (String with: (Character value: codePoint))
		extension: ''
]

{ #category : 'rules' }
CollationTailoring >> relateAt: level prefix: prefix string: string extension: extension [
	"Put string after the current place, with a difference at this level, and make it the current place. The level is 5 when there is no difference. string counts only after prefix. The elements of extension follow its own. An element that counts at no level is not kept."

	| normalizer normalized all |
	normalizer := CollationNormalizer default.
	level < 5 ifTrue: [ self insertAt: level ].
	normalized := normalizer normalize: string.
	self setCasesFor: normalized.
	all := elements asArray copyWithout: 0.
	extension ifNotEmpty: [ all := all , (self elementsFor: extension) ].
	tailoredArrays add: all.
	tailoredCharacters add: normalized first asInteger.
	table prefix: (normalizer normalize: prefix) at: normalized put: all
]

{ #category : 'rules' }
CollationTailoring >> reorder: names [

	CollationReordering on: root scripts names: names.
	options scriptOrder: names
]

{ #category : 'rules' }
CollationTailoring >> resetTo: aString [
	"The next relation goes after aString."

	elements := (aString first asInteger = 16rFDD1 and: [ aString size > 1 ])
		            ifTrue: [ OrderedCollection with: (CollationWeights primary: (self startOfGroupWith: aString second)) ]
		            ifFalse: [ (self elementsFor: aString) asOrderedCollection ]
]

{ #category : 'rules' }
CollationTailoring >> resetToPosition: aName [
	"The next relation goes after a place that UTS #35, part 5, section 3.8 names."

	elements := OrderedCollection with: (self elementAtPosition: aName)
]

{ #category : 'elements' }
CollationTailoring >> setCasesFor: aString [
	"Give the case of the characters in the root order to the elements with a primary weight, one by one. The last element takes the case of all the characters that remain."

	| count cases next |
	count := elements count: [ :each | (self levelOf: each) = 1 ].
	cases := count > 0
		         ifTrue: [ self casesFor: aString count: count ]
		         ifFalse: [ #(  ) ].
	next := 0.
	1 to: elements size do: [ :index |
			| element level |
			element := elements at: index.
			level := self levelOf: element.
			elements at: index put: (self element: element withCase: (level = 1
						  ifTrue: [ cases at: (next := next + 1) ]
						  ifFalse: [
								  level = 3
									  ifTrue: [ UppercaseBits ]
									  ifFalse: [ 0 ] ])) ]
]

{ #category : 'finishing' }
CollationTailoring >> setWeightsAfter: aNode [
	"Spread the nodes that the rules have made between the weights of the root order."

	| primary secondary tertiary quaternary primaries secondaries tertiaries |
	primary := aNode weight.
	secondary := primary = 0
		             ifTrue: [ 0 ]
		             ifFalse: [ CommonSecondary ].
	tertiary := primary = 0
		            ifTrue: [ 0 ]
		            ifFalse: [ CommonTertiary ].
	quaternary := 0.
	aNode nextNodesDo: [ :node |
			node level = 4
				ifTrue: [
						quaternary = 3 ifTrue: [ ^ self failForSpaceAt: node ].
						quaternary := quaternary + 1 ]
				ifFalse: [
						quaternary := 0.
						node level = 3
							ifTrue: [
									node isTailored
										ifTrue: [
												tertiaries ifNil: [
														tertiaries := self
															              spread: node
															              at: 3
															              from: (tertiary = 0
																	               ifTrue: [ TertiaryOfIgnorables ]
																	               ifFalse: [ tertiary ])
															              to: (self
																	               limitOfTertiary: tertiary
																	               secondary: secondary
																	               primary: primary
																	               isTailored: (primaries isNotNil or: [ secondaries isNotNil ])) ].
												tertiary := tertiaries next ]
										ifFalse: [
												tertiary := node weight.
												tertiaries := nil ] ]
							ifFalse: [
									node level = 2
										ifTrue: [
												node isTailored
													ifTrue: [
															secondaries ifNil: [
																	secondaries := self
																		               spread: node
																		               at: 2
																		               from: (secondary = 0
																				                ifTrue: [ SecondaryOfMarks - 1 ]
																				                ifFalse: [ secondary ])
																		               to: (self limitOfSecondary: secondary primary: primary isTailored: primaries isNotNil) ].
															secondary := secondaries next ]
													ifFalse: [
															secondary := node weight.
															secondaries := nil ] ]
										ifFalse: [
												primaries ifNil: [
														primaries := self
															             spread: node
															             at: 1
															             from: primary
															             to: (self weights primaryAfter: primary) ].
												primary := primaries next.
												secondary := CommonSecondary.
												secondaries := nil ].
									tertiary := secondary = 0
										            ifTrue: [ 0 ]
										            ifFalse: [ CommonTertiary ].
									tertiaries := nil ] ].
			node isTailored ifTrue: [
					node element: (CollationWeights
							 primary: primary
							 secondary: secondary
							 case: 0
							 tertiary: tertiary
							 quaternary: quaternary) ] ]
]

{ #category : 'finishing' }
CollationTailoring >> spread: aNode at: level from: weight to: limit [
	"Answer a stream of weights between two others, at equal distances, for the node and those in a row with it. A distance that is a power of two makes the keys of `CollationKeyWriter` shorter."

	| count step |
	count := aNode countAt: level.
	step := limit - weight // (count + 1).
	step < 1 ifTrue: [ ^ self failForSpaceAt: aNode ].
	step := 1 bitShift: step highBit - 1.
	^ (weight + step to: weight + (step * count) by: step) readStream
]

{ #category : 'rules' }
CollationTailoring >> startOfGroupWith: aCharacter [
	"UTS #35, part 5: U+FDD1 before the first character of a script, or of another group, stands for the start of the group."

	^ root scripts startOf: (root scripts nameAt: ((root elementsFor: aCharacter asString) first bitShift: 0 - PrimaryShift))
]

{ #category : 'rules' }
CollationTailoring >> suppressContractionsOf: codePoints [
	"The characters no longer begin a contraction, nor change after a prefix."

	codePoints do: [ :each | table removeContextAt: each ]
]

{ #category : 'elements' }
CollationTailoring >> temporaryElementOf: aNode at: level [

	^ ((aNode index bitShift: 5) + (level bitShift: 2)) negated
]

{ #category : 'positions' }
CollationTailoring >> tertiaryIgnorableElement [
	"No character has a tertiary weight alone in the root order. This is where the rules find a place for one."

	^ CollationWeights
		  primary: 0
		  secondary: 0
		  case: 0
		  tertiary: TertiaryOfOneIgnorable
		  quaternary: 0
]

{ #category : 'nodes' }
CollationTailoring >> weightBefore: aNode at: level [
	"Answer the weight of the root order before that of the node, or the lowest one when a rule has made the node."

	| node tertiary secondary |
	node := aNode.
	tertiary := CommonTertiary.
	node level = 3 ifTrue: [ tertiary := node weight ].
	[ node level > 2 ] whileTrue: [ node := node previous ].
	node isTailored ifTrue: [ ^ BeforeWeight ].
	secondary := node level = 2
		             ifTrue: [ node weight ]
		             ifFalse: [ CommonSecondary ].
	[ node level > 1 ] whileTrue: [ node := node previous ].
	node isTailored ifTrue: [ ^ BeforeWeight ].
	^ level = 2
		  ifTrue: [ self weights secondaryBefore: secondary withPrimary: node weight ]
		  ifFalse: [ self weights tertiaryBefore: tertiary withPrimary: node weight secondary: secondary ]
]

{ #category : 'private' }
CollationTailoring >> weights [

	^ weights ifNil: [ weights := root rootWeights ]
]
