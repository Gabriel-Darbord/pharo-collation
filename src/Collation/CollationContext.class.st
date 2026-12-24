"
I am the entry of a character whose elements depend on the text around it. `ch` in Slovak is one letter: the context of `c` leads to another context with `h`, which has the elements of the pair.

elements: the elements of the text that led to me, or nil when only a longer text has some.
next: my contexts for a longer text, by code point, or nil.
prefixes: associations of a string and the context to use when that string comes before the character, the longest first, or nil.
"
Class {
	#name : 'CollationContext',
	#superclass : 'Object',
	#instVars : [
		'elements',
		'next',
		'prefixes'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
CollationContext class >> elements: anArray [

	^ self new
		  elements: anArray;
		  yourself
]

{ #category : 'accessing' }
CollationContext >> at: aString put: anArray [
	"Give elements to me, followed by aString."

	| context |
	context := self.
	aString do: [ :each | context := context nextOrNewAt: each asInteger ].
	context elements: anArray
]

{ #category : 'testing' }
CollationContext >> changesOnlyWithMarks [
	"Answer whether only a mark after the character can lead to other elements."

	^ prefixes isNil and: [ self continuesOnlyWithMarks ]
]

{ #category : 'testing' }
CollationContext >> continuesOnlyWithMarks [

	^ next isNil or: [
			  (next keys allSatisfy: [ :each | (CollationNormalizer default combiningClassOf: each) > 0 ]) and: [
				  next allSatisfy: [ :each | each continuesOnlyWithMarks ] ] ]
]

{ #category : 'accessing' }
CollationContext >> elements [

	^ elements
]

{ #category : 'accessing' }
CollationContext >> elements: anArray [

	elements := anArray
]

{ #category : 'enumerating' }
CollationContext >> elementsDo: aBlock [

	elements ifNotNil: [ elements do: aBlock ].
	next ifNotNil: [ next do: [ :each | each elementsDo: aBlock ] ].
	prefixes ifNotNil: [ prefixes do: [ :each | each value elementsDo: aBlock ] ]
]

{ #category : 'accessing' }
CollationContext >> next [

	^ next
]

{ #category : 'accessing' }
CollationContext >> nextAt: codePoint [
	"Answer nil when no longer text begins this way."

	^ next ifNotNil: [ next at: codePoint ifAbsent: nil ]
]

{ #category : 'changing' }
CollationContext >> nextOrNewAt: codePoint [

	next ifNil: [ next := Dictionary new ].
	^ next at: codePoint ifAbsentPut: [ self class new ]
]

{ #category : 'copying' }
CollationContext >> postCopy [

	super postCopy.
	next ifNotNil: [ next := next collect: [ :each | each copy ] ].
	prefixes ifNotNil: [ prefixes := prefixes collect: [ :each | each key -> each value copy ] ]
]

{ #category : 'changing' }
CollationContext >> prefix: prefix at: aString put: anArray [
	"Give elements to me, followed by aString, when prefix comes before."

	prefix ifEmpty: [ ^ self at: aString put: anArray ].
	prefixes ifNil: [ prefixes := #(  ) ].
	(prefixes detect: [ :each | each key = prefix ] ifFound: [ :association | association value ] ifNone: [
			 | context |
			 context := self class new.
			 prefixes := (prefixes copyWith: prefix -> context) sort: [ :a :b | a key size > b key size ].
			 context ]) at: aString put: anArray
]

{ #category : 'accessing' }
CollationContext >> prefixes [

	^ prefixes
]
