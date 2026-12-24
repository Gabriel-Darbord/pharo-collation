"
I read the rules of the languages from the files of CLDR, and write the methods of `CollationLanguageData`.

```smalltalk
(CollationLanguagesGenerator on: 'data' asFileReference cldr: '49.1') generate
```

cldr: the directory of the files of CLDR.
rules: the text of the rules, by locale and kind. What CLDR marks as a proposal does not go in the package.
locales: the names of the files.
defaultKinds: the usual kind of a locale, when it is not `standard`.
"
Class {
	#name : 'CollationLanguagesGenerator',
	#superclass : 'Object',
	#instVars : [
		'cldr',
		'rules',
		'locales',
		'defaultKinds'
	],
	#category : 'Collation-Generator',
	#package : 'Collation-Generator'
}

{ #category : 'instance creation' }
CollationLanguagesGenerator class >> on: aFileReference cldr: cldrVersion [

	^ self new setDirectory: aFileReference cldr: cldrVersion
]

{ #category : 'reading locales' }
CollationLanguagesGenerator >> aliases [
	"The old codes of the languages that have a file."

	| result |
	result := Dictionary new.
	((self contentsOf: cldr / 'supplemental' / 'supplementalMetadata.xml') splitOn: '<languageAlias ') allButFirstDo: [ :each |
			| code replacement |
			code := self valueOf: 'type' in: each.
			replacement := self valueOf: 'replacement' in: each.
			((locales includes: (self languageOf: replacement)) and: [ (code substrings: '_') size = 1 ]) ifTrue: [
				result at: code put: replacement ] ].
	^ result
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> compact: aString [
	"Leave out the comments, and write one space where the text has several spaces or lines."

	| input |
	input := aString readStream.
	^ (String streamContents: [ :output |
			   | isQuoted hasSpace |
			   isQuoted := false.
			   hasSpace := false.
			   [ input atEnd ] whileFalse: [
					   | character |
					   character := input next.
					   character = $' ifTrue: [ isQuoted := isQuoted not ].
					   (isQuoted not and: [ character = $# ]) ifTrue: [
							   [ input atEnd or: [ String crlf includes: input peek ] ] whileFalse: [ input next ].
							   character := Character space ].
					   (isQuoted not and: [ character isSeparator ])
						   ifTrue: [ hasSpace := true ]
						   ifFalse: [
								   hasSpace ifTrue: [ output space ].
								   hasSpace := false.
								   output nextPut: character ] ] ]) trimBoth
]

{ #category : 'generating' }
CollationLanguagesGenerator >> compile: selector value: aString [

	CollationLanguageData class
		compile: (String streamContents: [ :stream |
					 stream
						 nextPutAll: selector;
						 cr;
						 tab;
						 nextPutAll: '"CollationLanguagesGenerator writes this method."';
						 cr;
						 cr;
						 tab;
						 nextPutAll: '^ ';
						 print: aString ])
		classified: 'generated data'
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> contentsOf: aFileReference [
	"Answer the text of the XML without its comments."

	^ aFileReference readStreamDo: [ :stream |
			  String streamContents: [ :result |
					  | parts |
					  parts := stream upToEnd splitOn: '<!--'.
					  result nextPutAll: parts first.
					  parts allButFirstDo: [ :each | result nextPutAll: (each allButFirst: (each findString: '-->') + 2) ] ] ]
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> dataOf: aString [
	"All the rules of CLDR are in sections <![CDATA[ ]]>, where no character has to be written in another way."

	| start end |
	start := aString findString: '<![CDATA['.
	end := aString findString: ']]>' startingAt: start + 1.
	(start = 0 or: [ end = 0 ]) ifTrue: [ self error: 'The rules are not in a CDATA section' ].
	^ aString copyFrom: start + 9 to: end - 1
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> defaultKindIn: aFileReference [

	| parts kind |
	parts := (self contentsOf: aFileReference) splitOn: '<defaultCollation>'.
	parts size > 1 ifFalse: [ ^ self ].
	kind := parts second copyUpTo: $<.
	kind = 'standard' ifFalse: [ defaultKinds at: aFileReference basenameWithoutExtension put: kind ]
]

{ #category : 'generating' }
CollationLanguagesGenerator >> generate [

	CollationLanguageData class selectors
		select: [ :each | each beginsWith: 'packedRules' ]
		thenDo: [ :each | CollationLanguageData class removeSelector: each ].
	self generatedValues do: [ :each | self compile: each key value: each value ].
	Collator resetTables
]

{ #category : 'generating' }
CollationLanguagesGenerator >> generatedValues [
	"Answer associations of a selector of `CollationLanguageData` and the string that its method answers. The orders with long rules have a method each: most images never need them."

	| names |
	self readFiles.
	names := rules keys sort select: [ :each | (rules at: each) size > 4000 ].
	^ (names collect: [ :each | (CollationLanguageData selectorFor: each) -> (CollationLanguageData pack: (rules at: each)) ]) , {
		  (#packedRules -> (CollationLanguageData pack: (self textWithout: names))).
		  (#kinds -> (self linesOf: self kinds)).
		  (#defaultKinds -> (self linesOf: defaultKinds)).
		  (#parents -> (self linesOf: self parents)).
		  (#aliases -> (self linesOf: self aliases)).
		  (#scripts -> (self linesOf: self scripts)) }
]

{ #category : 'reading locales' }
CollationLanguagesGenerator >> kinds [

	| result |
	result := Dictionary new.
	locales do: [ :each | result at: each put: OrderedCollection new ].
	rules keysDo: [ :each |
			| words |
			words := each substrings: ' '.
			(result at: words first) add: words second ].
	^ result collect: [ :each | ' ' join: each asArray sort ]
]

{ #category : 'reading locales' }
CollationLanguagesGenerator >> languageOf: aLocale [

	^ aLocale copyUpTo: $_
]

{ #category : 'generating' }
CollationLanguagesGenerator >> linesOf: aDictionary [

	^ String cr join: (aDictionary keys sort collect: [ :each | (each , ' ' , (aDictionary at: each)) trimRight ])
]

{ #category : 'reading locales' }
CollationLanguagesGenerator >> parents [
	"The parents that have another language than the locale. Those that CLDR gives for collation replace the others. Its general list also gives an English parent to Hindi in Latin letters: ICU does not follow it for collation, and neither do I."

	| result |
	result := Dictionary new.
	((self contentsOf: cldr / 'supplemental' / 'supplementalData.xml') splitOn: '<parentLocales') allButFirstDo: [ :part |
			| component |
			component := self valueOf: 'component' in: (part copyUpTo: $>).
			(component isNil or: [ component = 'collations' ]) ifTrue: [
					((part copyUpToSubstring: '</parentLocales>') splitOn: '<parentLocale ') allButFirstDo: [ :each |
							| parent |
							parent := self valueOf: 'parent' in: each.
							((self valueOf: 'locales' in: each) substrings: ' ') do: [ :locale |
									(parent = 'root' or: [
										 (self languageOf: parent) = (self languageOf: locale) or: [ component isNil and: [ locale includes: $_ ] ] ]) ifFalse: [
										result at: locale put: parent ] ] ] ] ].
	^ result
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> readFiles [

	(cldr / 'collation') files select: [ :each | each extension = 'xml' ] thenDo: [ :each |
			locales add: each basenameWithoutExtension.
			self rulesIn: each do: [ :kind :isProposed :text |
				isProposed ifFalse: [ rules at: each basenameWithoutExtension , ' ' , kind put: (self compact: text) ] ].
			self defaultKindIn: each ]
]

{ #category : 'accessing' }
CollationLanguagesGenerator >> rules [
	"Answer the rules that go in the package, as CLDR writes them but without comments."

	^ rules
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> rulesIn: aFileReference do: aBlock [
	"Evaluate aBlock with each kind of order that the file has, whether it is only a proposal, and the text of its rules. The short form of an order has `-short` after its kind."

	((self contentsOf: aFileReference) splitOn: '<collation ') allButFirstDo: [ :each |
			| attributes kind form text |
			attributes := each copyUpTo: $>.
			kind := self valueOf: 'type' in: attributes.
			form := self valueOf: 'alt' in: attributes.
			form = 'short' ifTrue: [ kind := kind , '-short' ].
			text := String streamContents: [ :stream |
					        ((each copyUpToSubstring: '</collation>') splitOn: '<cr>') allButFirstDo: [ :part |
						        stream nextPutAll: (self dataOf: (part copyUpToSubstring: '</cr>')) ] ].
			aBlock value: kind value: form = 'proposed' value: text ]
]

{ #category : 'reading locales' }
CollationLanguagesGenerator >> scripts [
	"The scripts that CLDR expects in a region, for a language with a file for a script, when they are not the usual script of the language."

	| likely languages result |
	likely := Dictionary new.
	((self contentsOf: cldr / 'supplemental' / 'likelySubtags.xml') splitOn: '<likelySubtag ') allButFirstDo: [ :each |
		likely at: (self valueOf: 'from' in: each) put: ((self valueOf: 'to' in: each) substrings: '_') second ].
	languages := (locales select: [ :each |
			              | words |
			              words := each substrings: '_'.
			              words size > 1 and: [ words second size = 4 ] ]) collect: [ :each | self languageOf: each ] as: Set.
	result := Dictionary new.
	likely keysAndValuesDo: [ :locale :script |
			| words |
			words := locale substrings: '_'.
			(words size = 2 and: [
				 words second size < 4 and: [ (languages includes: words first) and: [ (likely at: words first) ~= script ] ] ]) ifTrue: [
				result at: locale put: script ] ].
	^ result
]

{ #category : 'initialization' }
CollationLanguagesGenerator >> setDirectory: aFileReference cldr: cldrVersion [

	cldr := aFileReference / 'cldr' / cldrVersion.
	rules := Dictionary new.
	locales := OrderedCollection new.
	defaultKinds := Dictionary new
]

{ #category : 'generating' }
CollationLanguagesGenerator >> textWithout: names [
	"Answer a line with the name of an order and one with its rules, for each other order."

	^ String streamContents: [ :stream |
			  (rules keys reject: [ :each | names includes: each ]) sort do: [ :each |
					  stream
						  nextPutAll: each;
						  cr;
						  nextPutAll: (rules at: each);
						  cr ] ]
]

{ #category : 'reading rules' }
CollationLanguagesGenerator >> valueOf: aName in: attributes [
	"Answer nil when the attribute is not there."

	| index quote |
	index := attributes findString: aName , '='.
	index = 0 ifTrue: [ ^ nil ].
	index := index + aName size + 1.
	quote := attributes at: index.
	^ attributes copyFrom: index + 1 to: (attributes indexOf: quote startingAt: index + 1) - 1
]
