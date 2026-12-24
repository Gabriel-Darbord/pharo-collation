"
I am a place in the text of some rules.

rules: the text.
position: an index in it.
source: the language tag of rules that others import, or nil for the text that was given.
"
Class {
	#name : 'CollationRulePlace',
	#superclass : 'Object',
	#instVars : [
		'rules',
		'position',
		'source'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'instance creation' }
CollationRulePlace class >> rules: aString position: anInteger source: aTag [

	^ self basicNew setRules: aString position: anInteger source: aTag
]

{ #category : 'accessing' }
CollationRulePlace >> excerpt [
	"Answer the text around the place, with a sign before what cannot be read."

	| start end |
	start := position - 20 max: 1.
	end := position + 20 min: rules size.
	^ String streamContents: [ :stream |
			  start > 1 ifTrue: [ stream nextPutAll: '...' ].
			  stream
				  nextPutAll: (rules copyFrom: start to: position - 1);
				  nextPutAll: '>>>';
				  nextPutAll: (rules copyFrom: position to: end).
			  end < rules size ifTrue: [ stream nextPutAll: '...' ] ]
]

{ #category : 'accessing' }
CollationRulePlace >> position [

	^ position
]

{ #category : 'printing' }
CollationRulePlace >> printOn: aStream [

	aStream
		nextPutAll: 'character ';
		print: position;
		nextPutAll: ' of the rules'.
	source ifNotNil: [
			aStream
				nextPutAll: ' of ';
				nextPutAll: source ].
	aStream
		nextPutAll: ': ';
		nextPutAll: self excerpt
]

{ #category : 'accessing' }
CollationRulePlace >> rules [

	^ rules
]

{ #category : 'initialization' }
CollationRulePlace >> setRules: aString position: anInteger source: aTag [

	rules := aString.
	position := anInteger.
	source := aTag
]

{ #category : 'accessing' }
CollationRulePlace >> source [

	^ source
]
