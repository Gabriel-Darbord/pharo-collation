"
I read the numbers that `CollationPackedWriter` wrote: seven bits in a byte, the lowest first, with the eighth bit set in every byte but the last one of a number.

```smalltalk
(CollationPackedStream on: #[ 5 172 2 ]) next; next. ""300""
```
"
Class {
	#name : 'CollationPackedStream',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
CollationPackedStream class >> on: aByteArray [

	^ self basicNew setBytes: aByteArray
]

{ #category : 'instance creation' }
CollationPackedStream class >> onPacked: aString [
	"aString holds bytes that were compressed with gzip, then written in base64."

	^ self on: (GZipReadStream on: aString base64Decoded) upToEnd asByteArray
]

{ #category : 'reading' }
CollationPackedStream >> atEnd [

	^ position >= bytes size
]

{ #category : 'reading' }
CollationPackedStream >> next [
	"Answer the next number, 0 or greater."

	| byte result shift |
	byte := bytes at: (position := position + 1).
	byte < 128 ifTrue: [ ^ byte ].
	result := byte - 128.
	shift := 7.
	[
		byte := bytes at: (position := position + 1).
		result := result + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte >= 128 ] whileTrue.
	^ result
]

{ #category : 'reading' }
CollationPackedStream >> nextCodePoints [
	"Answer a string whose code points follow their number."

	| string |
	string := WideString new: self next.
	1 to: string size do: [ :index | string at: index put: (Character value: self next) ].
	^ string
]

{ #category : 'reading' }
CollationPackedStream >> nextSigned [
	"Answer a number that can be negative: the lowest bit holds its sign."

	| number |
	number := self next.
	^ number odd
		  ifTrue: [ (number bitShift: -1) negated ]
		  ifFalse: [ number bitShift: -1 ]
]

{ #category : 'initialization' }
CollationPackedStream >> setBytes: aByteArray [

	bytes := aByteArray.
	position := 0
]
