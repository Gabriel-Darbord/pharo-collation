"
I change the places of whole groups of characters: digits after letters, or Greek before Latin. I do it with the primary weights, when two strings are compared, so that no table has to change.

```smalltalk
| scripts reordering |
scripts := CollationTable root scripts.
reordering := CollationReordering on: scripts names: #( 'Grek' ).
(reordering weightOf: (scripts startOf: 'Grek')) < (reordering weightOf: (scripts startOf: 'Latn')). ""true""
```

positions: the new place of each group, in the order of the root.
"
Class {
	#name : 'CollationReordering',
	#superclass : 'Object',
	#instVars : [
		'scripts',
		'positions'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationReordering class >> none [

	^ CollationNoReordering basicNew
]

{ #category : 'instance creation' }
CollationReordering class >> on: aCollationScripts names: names [

	^ names ifEmpty: [ self none ] ifNotEmpty: [ self basicNew setScripts: aCollationScripts names: names ]
]

{ #category : 'testing' }
CollationReordering >> isNone [

	^ false
]

{ #category : 'accessing' }
CollationReordering >> positionOf: primary [
	"Answer the new place of the group that has this weight."

	^ positions at: (scripts indexAt: primary)
]

{ #category : 'accessing' }
CollationReordering >> positions [

	^ positions
]

{ #category : 'initialization' }
CollationReordering >> setScripts: aCollationScripts names: names [
	"UTS #35, part 5, section 3.13: the five first groups stay first when nothing names them. `Zzzz` or `others` stands for all the groups that nothing names."

	| all listed first last order |
	scripts := aCollationScripts.
	all := (1 to: scripts names size) asArray.
	listed := names collect: [ :each |
			          (#( 'others' 'Zzzz' ) includes: each)
				          ifTrue: [ 0 ]
				          ifFalse: [ scripts indexOf: each ] ].
	listed asSet size = listed size ifFalse: [
		CollationOptionError signal: ('The order of scripts names a group twice: {1}' format: { (' ' join: names) }) ].
	first := listed copyUpTo: 0.
	last := listed copyAfter: 0.
	order := OrderedCollection new.
	(1 to: 5) reject: [ :each | listed includes: each ] thenDo: [ :each | order add: each ].
	order addAll: first.
	all allButLast do: [ :each | ((order includes: each) or: [ last includes: each ]) ifFalse: [ order add: each ] ].
	order
		addAll: last;
		add: all last.
	positions := Array new: all size.
	order doWithIndex: [ :each :index | positions at: each put: index ]
]

{ #category : 'accessing' }
CollationReordering >> weightOf: primary [
	"Answer a number that puts the primary weight at its new place among others."

	^ primary <= SeparatorPrimary
		  ifTrue: [ primary ]
		  ifFalse: [ ((self positionOf: primary) bitShift: PrimaryShift) + primary ]
]
