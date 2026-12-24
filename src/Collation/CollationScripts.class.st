"
I know the groups of characters that can change places with each other: spaces, punctuation, symbols, currency signs, digits, then each script. The names are those of CLDR: `space`, `punct`, `symbol`, `currency`, `digit`, and the four letters of ISO 15924 for a script, such as `Grek`.

```smalltalk
CollationTable root scripts nameAt: (CollationTable root scripts startOf: 'Grek'). ""'Grek'""
```

names: the names, in the order of the root.
starts: for each name, the primary weight before the first character of the group.
lastVariable: the last primary weight that the table of Unicode calls variable.
numbers: the primary weight kept for numbers that are compared by value.
"
Class {
	#name : 'CollationScripts',
	#superclass : 'Object',
	#instVars : [
		'names',
		'starts',
		'lastVariable',
		'numbers'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'accessing' }
CollationScripts >> includes: aName [

	^ [
		  self indexOf: aName.
		  true ]
		  on: CollationOptionError
		  do: [ false ]
]

{ #category : 'accessing' }
CollationScripts >> indexAt: primary [
	"Answer the index of the group that has this primary weight. The first group takes the lower weights too."

	| low high |
	low := 1.
	high := starts size.
	[ low < high ] whileTrue: [
			| middle |
			middle := low + high + 1 // 2.
			(starts at: middle) <= primary
				ifTrue: [ low := middle ]
				ifFalse: [ high := middle - 1 ] ].
	^ low
]

{ #category : 'accessing' }
CollationScripts >> indexOf: aName [
	"Some scripts have their characters in the group of another one."

	| name |
	name := aName asString.
	(#( 'Hrkt' 'Kana' ) includes: name) ifTrue: [ name := 'Hira' ].
	(#( 'Hans' 'Hant' ) includes: name) ifTrue: [ name := 'Hani' ].
	^ names indexOf: name ifAbsent: [ CollationOptionError signal: ('No group of characters has the name {1}' format: { aName }) ]
]

{ #category : 'accessing' }
CollationScripts >> lastPrimaryOf: aName [
	"Answer the last primary weight before the next group."

	^ (starts at: (self indexOf: aName) + 1) - 1
]

{ #category : 'accessing' }
CollationScripts >> lastVariable [

	^ lastVariable
]

{ #category : 'accessing' }
CollationScripts >> nameAt: primary [

	^ names at: (self indexAt: primary)
]

{ #category : 'accessing' }
CollationScripts >> names [

	^ names
]

{ #category : 'accessing' }
CollationScripts >> numbers [

	^ numbers
]

{ #category : 'initialization' }
CollationScripts >> readFrom: stream [

	| size |
	lastVariable := CollationWeights primaryOfRank: stream next.
	numbers := CollationWeights primaryOfRank: stream next.
	size := stream next.
	names := Array new: size.
	starts := Array new: size.
	1 to: size do: [ :index |
			names at: index put: stream nextCodePoints asByteString.
			starts at: index put: stream next ]
]

{ #category : 'accessing' }
CollationScripts >> startOf: aName [

	^ starts at: (self indexOf: aName)
]
