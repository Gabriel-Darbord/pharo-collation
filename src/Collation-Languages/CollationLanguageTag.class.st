"
I read the name of a language as BCP 47 writes it, such as `zh-Hant-TW` or `de-u-co-phonebk`. The sign _ can stand for -, as in the names of CLDR. Uppercase and lowercase are the same.

```smalltalk
(CollationLanguageTag on: 'DE-at-u-co-phonebk') locale. ""'de_AT'""
```

language: two letters or more in lowercase, or `root`.
script: four letters, the first in uppercase, or nil.
region: two letters in uppercase or three digits, or nil.
variants: the other parts before the extensions, in uppercase.
keywords: for each key of the extension u, the array of its values.
"
Class {
	#name : 'CollationLanguageTag',
	#superclass : 'Object',
	#instVars : [
		'language',
		'script',
		'region',
		'variants',
		'keywords'
	],
	#category : 'Collation-Languages-Languages',
	#package : 'Collation-Languages',
	#tag : 'Languages'
}

{ #category : 'instance creation' }
CollationLanguageTag class >> on: aString [

	^ self basicNew setString: aString
]

{ #category : 'private' }
CollationLanguageTag >> fail: aString [

	^ CollationLanguageError signal: ('{1} is no language tag of BCP 47' format: { aString })
]

{ #category : 'private' }
CollationLanguageTag >> isAlphanumeric: aString [

	^ aString allSatisfy: [ :each | (self isLetter: each) or: [ each between: $0 and: $9 ] ]
]

{ #category : 'private' }
CollationLanguageTag >> isLetter: aCharacter [

	^ aCharacter asInteger < 128 and: [ aCharacter isLetter ]
]

{ #category : 'accessing' }
CollationLanguageTag >> keywords [

	^ keywords
]

{ #category : 'accessing' }
CollationLanguageTag >> kind [
	"Answer the name of the kind of order that the tag asks for, or nil."

	^ (keywords at: 'co' ifAbsent: [ ^ nil ]) joinUsing: '-'
]

{ #category : 'accessing' }
CollationLanguageTag >> language [

	^ language
]

{ #category : 'accessing' }
CollationLanguageTag >> language: aString [

	language := aString
]

{ #category : 'accessing' }
CollationLanguageTag >> locale [
	"Answer the name without the extensions, as the files of CLDR have it."

	^ self localeWith: {
			  language.
			  script.
			  region } , variants
]

{ #category : 'private' }
CollationLanguageTag >> localeWith: parts [

	^ '_' join: (parts select: #isNotNil)
]

{ #category : 'accessing' }
CollationLanguageTag >> localesToTry [
	"Answer my name, then the same with one part less each time."

	| parts |
	parts := {
		         language.
		         script.
		         region } , variants.
	^ ((parts size to: 1 by: -1) collect: [ :size | self localeWith: (parts first: size) ] as: OrderedCollection) removeDuplicates
]

{ #category : 'private' }
CollationLanguageTag >> next: parts matching: aBlock [

	^ (parts atEnd not and: [ aBlock value: parts peek ]) ifTrue: [ parts next ]
]

{ #category : 'initialization' }
CollationLanguageTag >> readExtensionFrom: parts in: aString [
	"Only the extension u says something about the order of strings. The part x ends the tag."

	| singleton key |
	singleton := parts next asLowercase.
	(singleton size = 1 and: [ self isAlphanumeric: singleton ]) ifFalse: [ ^ self fail: aString ].
	singleton = 'x' ifTrue: [
			parts setToEnd.
			^ self ].
	(parts atEnd or: [ parts peek size < 2 ]) ifTrue: [ ^ self fail: aString ].
	[ parts atEnd or: [ parts peek size = 1 ] ] whileFalse: [
			| part |
			part := parts next asLowercase.
			((part size between: 2 and: 8) and: [ self isAlphanumeric: part ]) ifFalse: [ ^ self fail: aString ].
			singleton = 'u' ifTrue: [
					part size = 2
						ifTrue: [ keywords at: (key := part) put: OrderedCollection new ]
						ifFalse: [ key ifNotNil: [ (keywords at: key) add: part ] ] ] ].
	((keywords removeKey: 'va' ifAbsent: [ #(  ) ]) includes: 'posix') ifTrue: [ variants add: 'POSIX' ]
]

{ #category : 'accessing' }
CollationLanguageTag >> region [

	^ region
]

{ #category : 'accessing' }
CollationLanguageTag >> script [

	^ script
]

{ #category : 'accessing' }
CollationLanguageTag >> script: aString [

	script := aString
]

{ #category : 'initialization' }
CollationLanguageTag >> setString: aString [

	| parts |
	parts := ((aString asString copyReplaceAll: '_' with: '-') splitOn: $-) readStream.
	variants := OrderedCollection new.
	keywords := Dictionary new.
	language := (self
		             next: parts
		             matching: [ :part | (part size between: 2 and: 8) and: [ part allSatisfy: [ :each | self isLetter: each ] ] ])
		            ifNil: [ self fail: aString ]
		            ifNotNil: [ :part | part asLowercase ].
	language = 'und' ifTrue: [ language := 'root' ].
	script := (self next: parts matching: [ :part | part size = 4 and: [ part allSatisfy: [ :each | self isLetter: each ] ] ])
		          ifNotNil: [ :part | part asLowercase capitalized ].
	region := (self next: parts matching: [ :part |
			           (part size = 2 and: [ part allSatisfy: [ :each | self isLetter: each ] ]) or: [
				           part size = 3 and: [ part allSatisfy: [ :each | each isDigit ] ] ] ]) ifNotNil: [ :part | part asUppercase ].
	[
		(self next: parts matching: [ :part | (part size between: 4 and: 8) and: [ self isAlphanumeric: part ] ])
			ifNil: [ false ]
			ifNotNil: [ :part |
					variants add: part asUppercase.
					true ] ] whileTrue.
	[ parts atEnd ] whileFalse: [ self readExtensionFrom: parts in: aString ]
]
