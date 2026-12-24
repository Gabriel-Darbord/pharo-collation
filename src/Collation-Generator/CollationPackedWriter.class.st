"
I write numbers in few bytes, for `CollationPackedStream` to read.
"
Class {
	#name : 'CollationPackedWriter',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Collation-Generator',
	#package : 'Collation-Generator'
}

{ #category : 'accessing' }
CollationPackedWriter >> contents [

	^ stream contents
]

{ #category : 'initialization' }
CollationPackedWriter >> initialize [

	super initialize.
	stream := WriteStream on: ByteArray new
]

{ #category : 'writing' }
CollationPackedWriter >> nextPut: anInteger [

	| rest |
	rest := anInteger.
	[ rest >= 128 ] whileTrue: [
			stream nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	stream nextPut: rest
]

{ #category : 'writing' }
CollationPackedWriter >> nextPutCodePoints: aString [

	self nextPut: aString size.
	aString do: [ :each | self nextPut: each asInteger ]
]

{ #category : 'writing' }
CollationPackedWriter >> nextPutSigned: anInteger [

	self nextPut: (anInteger negative
			 ifTrue: [ anInteger negated * 2 + 1 ]
			 ifFalse: [ anInteger * 2 ])
]

{ #category : 'accessing' }
CollationPackedWriter >> packed [
	"The gzip of another version of Pharo may write the same bytes in another way."

	^ (ByteArray streamContents: [ :packed |
			   (GZipWriteStream on: packed)
				   nextPutAll: self contents;
				   close ]) base64Encoded
]
