"
I give the rules of a language to who asks for them by name. I know none myself. The package Collation-Languages puts an object that knows those of CLDR in my place.
"
Class {
	#name : 'CollationRuleSource',
	#superclass : 'Object',
	#classInstVars : [
		'current'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'accessing' }
CollationRuleSource class >> current [

	^ current ifNil: [ current := self new ]
]

{ #category : 'accessing' }
CollationRuleSource class >> current: aRuleSource [

	current := aRuleSource
]

{ #category : 'accessing' }
CollationRuleSource >> rulesForImport: aTag ifAbsent: aBlock [

	^ aBlock value
]
