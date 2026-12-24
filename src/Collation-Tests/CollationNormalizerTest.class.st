"
I run the file that Unicode publishes to test the forms of normalization, for the form D, and I check what the file does not say.
"
Class {
	#name : 'CollationNormalizerTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Tests',
	#package : 'Collation-Tests',
	#tag : 'Tests'
}

{ #category : 'running' }
CollationNormalizerTest >> normalizer [

	^ CollationNormalizer default
]

{ #category : 'running' }
CollationNormalizerTest >> stringFrom: aString [

	^ (aString substrings: ' ') collect: [ :each | Character value: (Integer readFrom: each base: 16) ] as: WideString
]

{ #category : 'tests' }
CollationNormalizerTest >> testDigitsOfAnyScript [

	self assert: (self normalizer digitValueOf: $7 asInteger) equals: 7.
	self assert: (self normalizer digitValueOf: 16r0967) equals: 1.
	self assert: (self normalizer digitValueOf: $a asInteger) isNil
]

{ #category : 'tests' }
CollationNormalizerTest >> testOfficialFile [
	"The columns are the source, then the source in the forms C, D, KC and KD."

	| count listed |
	count := 0.
	listed := Set new.
	(CollationDataFiles unicode / 'ucd' / 'NormalizationTest.txt' readStreamDo: [ :stream | stream upToEnd lines ]) do: [ :line |
			(line isEmpty or: [ '#@' includes: line first ]) ifFalse: [
					| columns |
					columns := ((line splitOn: $;) first: 5) collect: [ :each | self stringFrom: each ].
					(columns first: 3) do: [ :each | self assert: (self normalizer normalize: each) equals: columns third ].
					(columns last: 2) do: [ :each | self assert: (self normalizer normalize: each) equals: columns fifth ].
					columns first size = 1 ifTrue: [ listed add: columns first first asInteger ].
					count := count + 1 ] ].
	self assert: count > 20000.
	(0 to: 16r10FFFF) reject: [ :each | listed includes: each ] thenDo: [ :each |
			| string |
			string := WideString with: (Character value: each).
			self assert: (self normalizer normalize: string) identicalTo: string ]
]

{ #category : 'tests' }
CollationNormalizerTest >> testPositions [
	"The dot below goes before the acute accent of the letter."

	| positions string |
	string := 'aé' , (WideString with: (Character value: 16r323)) , 'b'.
	positions := OrderedCollection new.
	self
		assert: ((self normalizer normalize: string positionsIn: positions) asArray collect: [ :each | each asInteger ])
		equals: #( 16r61 16r65 16r323 16r301 16r62 ).
	self assert: positions asArray equals: #( 1 2 3 2 4 )
]

{ #category : 'tests' }
CollationNormalizerTest >> testStringInTheFormDIsNotCopied [

	| string |
	string := 'plain'.
	self assert: (self normalizer normalize: string) identicalTo: string
]
