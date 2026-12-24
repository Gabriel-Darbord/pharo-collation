"
I am the sort key of a string for one collator: bytes that sort as the strings do. To make a key costs more than to compare two strings, but two keys compare fast, and a database or a file that knows nothing of languages can sort by the bytes.

```smalltalk
| collator |
collator := Collator forLanguage: 'fr'.
(collator keyOf: 'été') < (collator keyOf: 'etna'). ""true""
(collator keyOf: 'été') = (CollationKey fromBytes: (collator keyOf: 'été') bytes). ""true""
```

Only the keys of collators with the same rules and the same options sort together. Another version of Unicode or CLDR gives other keys: make the stored keys again when `CollationRootData` changes its versions.

contents: the bytes, in a string, because Pharo compares two strings with a primitive.
"
Class {
	#name : 'CollationKey',
	#superclass : 'Magnitude',
	#instVars : [
		'contents'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
CollationKey class >> fromBytes: aByteArray [
	"Answer a key that was stored."

	^ self basicNew setContents: aByteArray asString
]

{ #category : 'comparing' }
CollationKey >> < aCollationKey [

	^ contents < aCollationKey contents
]

{ #category : 'comparing' }
CollationKey >> = anObject [

	^ self class = anObject class and: [ contents = anObject contents ]
]

{ #category : 'accessing' }
CollationKey >> bytes [

	^ contents asByteArray
]

{ #category : 'accessing' }
CollationKey >> contents [

	^ contents
]

{ #category : 'comparing' }
CollationKey >> hash [

	^ contents hash
]

{ #category : 'printing' }
CollationKey >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self bytes hex;
		nextPut: $)
]

{ #category : 'initialization' }
CollationKey >> setContents: aByteString [

	contents := aByteString
]
