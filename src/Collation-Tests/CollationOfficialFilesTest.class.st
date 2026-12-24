"
I run the files that Unicode publishes to test the order of strings, for the table of Unicode and for the root order of CLDR. Every line has to sort at or after the line before it. No line is left out, not even those with a surrogate.

The files are the short ones: they have the same strings as the long ones, without comments.
"
Class {
	#name : 'CollationOfficialFilesTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Conformance',
	#package : 'Collation-Tests',
	#tag : 'Conformance'
}

{ #category : 'helpers' }
CollationOfficialFilesTest >> check: aFileReference with: aCollator count: aNumber [
	"The four levels tell most lines apart. For the others, the strength `identical` compares the code points, in the form D."

	| strings wrong |
	strings := self stringsIn: aFileReference.
	self assert: strings size equals: aNumber.
	wrong := (2 to: strings size) select: [ :index | (aCollator collate: (strings at: index - 1) with: (strings at: index)) > 0 ].
	self assertEmpty: (wrong collect: [ :index | (strings at: index) asArray collect: [ :each | each asInteger printStringHex ] ])
]

{ #category : 'accessing' }
CollationOfficialFilesTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'helpers' }
CollationOfficialFilesTest >> stringsIn: aFileReference [

	^ (aFileReference readStreamDo: [ :stream | stream upToEnd lines ])
		  reject: [ :line | line isEmpty or: [ line first = $# ] ]
		  thenCollect: [ :line |
		  (line substrings: ' ') collect: [ :each | Character value: (Integer readFrom: each base: 16) ] as: WideString ]
]

{ #category : 'tests' }
CollationOfficialFilesTest >> testNonIgnorable [

	self
		check: CollationDataFiles unicode / 'uca' / 'CollationTest_NON_IGNORABLE_SHORT.txt'
		with: (Collator ducet
				 shifted: false;
				 strength: #identical;
				 yourself)
		count: 212066
]

{ #category : 'tests' }
CollationOfficialFilesTest >> testNonIgnorableOfCLDR [

	self
		check: CollationDataFiles cldr / 'uca' / 'CollationTest_CLDR_NON_IGNORABLE_SHORT.txt'
		with: (Collator root
				 strength: #identical;
				 yourself)
		count: 210186
]

{ #category : 'tests' }
CollationOfficialFilesTest >> testShifted [

	self
		check: CollationDataFiles unicode / 'uca' / 'CollationTest_SHIFTED_SHORT.txt'
		with: (Collator ducet
				 strength: #identical;
				 yourself)
		count: 212066
]

{ #category : 'tests' }
CollationOfficialFilesTest >> testShiftedOfCLDR [

	self
		check: CollationDataFiles cldr / 'uca' / 'CollationTest_CLDR_SHIFTED_SHORT.txt'
		with: (Collator root
				 shifted: true;
				 strength: #identical;
				 yourself)
		count: 210186
]
