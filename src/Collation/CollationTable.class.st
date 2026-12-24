"
I map characters and strings to collation elements. `CollationWeights` describes an element.

I have two instances that come from data: `root`, the root order of CLDR, from which every language starts, and `ducet`, the Default Unicode Collation Element Table of UTS #10. The rules of a language make a copy of `root`, which shares with it the pages that they do not change.

```smalltalk
(CollationTable root elementsFor: 'e') size. ""1""
```

pages: the entries by code point, in pages of 128. An entry is an element when the character has one element and no context. It is a negative number, the index of an entry in complexEntries, when there is more to say. It is nil when the character has an implicit weight.
ownPages: the indexes of the pages that no other table shares with me.
complexEntries: the arrays of elements, and the instances of `CollationContext`.
sharedSize: the number of complex entries that I share with the table I was copied from.
implicitWeights: the weights of the characters without an entry.
scripts: the groups of characters that can change places.
variableTop: the last primary weight of the elements that are variable when nothing else is said.
rootWeights: the weights that the root order uses, for its tailorings, once one has needed them.
"
Class {
	#name : 'CollationTable',
	#superclass : 'Object',
	#instVars : [
		'pages',
		'ownPages',
		'complexEntries',
		'sharedSize',
		'implicitWeights',
		'scripts',
		'variableTop',
		'rootWeights'
	],
	#pools : [
		'CollationWeights'
	],
	#classInstVars : [
		'root',
		'ducet'
	],
	#category : 'Collation-Tables',
	#package : 'Collation',
	#tag : 'Tables'
}

{ #category : 'accessing' }
CollationTable class >> ducet [
	"The default table of the Unicode Collation Algorithm. Spaces, punctuation and most symbols are variable."

	^ ducet ifNil: [
			  ducet := self basicNew
				           readTableWithImplicitWeights: CollationImplicitWeights byCodePoint ofUnicode: true;
				           yourself ]
]

{ #category : 'accessing' }
CollationTable class >> reset [

	root := nil.
	ducet := nil
]

{ #category : 'accessing' }
CollationTable class >> root [
	"The root order of CLDR. Spaces and punctuation are variable."

	^ root ifNil: [
			  root := self basicNew
				          readTableWithImplicitWeights: CollationImplicitWeights byRadical ofUnicode: false;
				          yourself ]
]

{ #category : 'accessing' }
CollationTable class >> unicode [
	"The default table of the Unicode Collation Algorithm."

	^ unicode ifNil: [ unicode := self basicNew readTableWithImplicitWeights: CollationImplicitWeights byCodePoint ofUnicode: true ]
]

{ #category : 'changing' }
CollationTable >> compactEntryAt: codePoint [
	"One element needs no array."

	| entry |
	entry := self entryAt: codePoint.
	(entry isNotNil and: [ entry < 0 ]) ifFalse: [ ^ self ].
	entry := self complexEntryAt: entry.
	(entry isArray and: [ entry size = 1 ]) ifTrue: [ self entryAt: codePoint putNumber: entry first ]
]

{ #category : 'accessing' }
CollationTable >> complexEntryAt: aNegativeInteger [

	^ complexEntries at: aNegativeInteger negated
]

{ #category : 'accessing' }
CollationTable >> contextAt: codePoint [
	"Answer nil for a character whose elements depend on no other."

	| entry |
	entry := self entryAt: codePoint.
	(entry isNotNil and: [ entry < 0 ]) ifFalse: [ ^ nil ].
	entry := self complexEntryAt: entry.
	^ entry isArray ifFalse: [ entry ]
]

{ #category : 'private' }
CollationTable >> elementsAt: codePoint [
	"Answer the elements of a character that has an entry without a context."

	| entry |
	entry := self entryAt: codePoint.
	^ entry < 0
		  ifTrue: [ self complexEntryAt: entry ]
		  ifFalse: [ { entry } ]
]

{ #category : 'enumerating' }
CollationTable >> elementsDo: aBlock [

	pages do: [ :page | page do: [ :entry | entry ifNotNil: [ entry >= 0 ifTrue: [ aBlock value: entry ] ] ] ].
	complexEntries do: [ :entry |
			entry isArray
				ifTrue: [ entry do: aBlock ]
				ifFalse: [ entry elementsDo: aBlock ] ]
]

{ #category : 'accessing' }
CollationTable >> elementsFor: aString [
	"Answer an array with the elements of all the text of aString."

	^ (CollationElementReader on: aString table: self) allElements
]

{ #category : 'accessing' }
CollationTable >> entryAt: codePoint [
	"Answer an element, a negative number for `complexEntryAt:`, or nil."

	^ (pages at: (codePoint bitShift: -7) + 1) at: (codePoint bitAnd: 127) + 1
]

{ #category : 'changing' }
CollationTable >> entryAt: codePoint put: elements [
	"A `CollationTailoring` puts negative numbers in its elements until it has read all the rules."

	(elements size = 1 and: [ elements first >= 0 ])
		ifTrue: [ self entryAt: codePoint putNumber: elements first ]
		ifFalse: [ self entryAt: codePoint putComplex: elements ]
]

{ #category : 'changing' }
CollationTable >> entryAt: codePoint putComplex: anObject [

	complexEntries add: anObject.
	self entryAt: codePoint putNumber: complexEntries size negated
]

{ #category : 'changing' }
CollationTable >> entryAt: codePoint putNumber: anInteger [

	| index |
	index := (codePoint bitShift: -7) + 1.
	(ownPages includes: index) ifFalse: [
			ownPages add: index.
			pages at: index put: (pages at: index) copy ].
	(pages at: index) at: (codePoint bitAnd: 127) + 1 put: anInteger
]

{ #category : 'accessing' }
CollationTable >> implicitElementOf: codePoint [

	^ CollationWeights primary: (CollationWeights implicitPrimary: (implicitWeights numberFor: codePoint))
]

{ #category : 'accessing' }
CollationTable >> implicitWeights [

	^ implicitWeights
]

{ #category : 'initialization' }
CollationTable >> mergeVariantsOf: elements [
	"See the comment of `CollationWeights`. The letters U+013F and U+0140 are not variants: they have the elements of l with a middle dot after it."

	| result |
	(elements anySatisfy: [ :each | CollationWeights isVariant: each ]) ifFalse: [ ^ elements ].
	result := OrderedCollection new.
	elements do: [ :each |
			(CollationWeights isVariant: each)
				ifTrue: [ result addLast: (CollationWeights merge: each into: result removeLast) ]
				ifFalse: [ result addLast: each ] ].
	^ result asArray
]

{ #category : 'changing' }
CollationTable >> ownContextAt: codePoint [
	"Answer a context of the character that no other table has. Make it when there is none."

	| context entry |
	entry := self entryAt: codePoint.
	context := self contextAt: codePoint.
	context ifNil: [ context := CollationContext elements: (entry ifNotNil: [ self elementsAt: codePoint ]) ] ifNotNil: [
			entry negated > sharedSize ifTrue: [ ^ context ].
			context := context copy ].
	self entryAt: codePoint putComplex: context.
	^ context
]

{ #category : 'copying' }
CollationTable >> postCopy [

	super postCopy.
	pages := pages copy.
	ownPages := Set new.
	complexEntries := complexEntries copy.
	sharedSize := complexEntries size
]

{ #category : 'changing' }
CollationTable >> prefix: prefix at: aString put: elements [
	"Map aString to an array of elements where prefix comes before it."

	| codePoint |
	codePoint := aString first asInteger.
	(aString size = 1 and: [ prefix isEmpty and: [ (self contextAt: codePoint) isNil ] ])
		ifTrue: [ self entryAt: codePoint put: elements ]
		ifFalse: [ (self ownContextAt: codePoint) prefix: prefix at: aString allButFirst put: elements ]
]

{ #category : 'initialization' }
CollationTable >> readMappingsFrom: stream do: aBlock [
	"Each mapping has the distance of its first character from that of the mapping before it, the number of its elements times 4 plus the number of its other characters, these characters, and the elements."

	| codePoint |
	codePoint := 0.
	stream next timesRepeat: [
			| sizes string rank |
			codePoint := codePoint + stream next.
			sizes := stream next.
			string := WideString new: (sizes bitAnd: 3) + 1.
			string basicAt: 1 put: codePoint.
			2 to: string size do: [ :index | string basicAt: index put: stream next ].
			rank := 0.
			aBlock value: string value: ((1 to: sizes // 4) collect: [ :each |
						 | code |
						 code := stream next.
						 code = 0
							 ifTrue: [ CollationWeights primary: 0 unicodeSecondary: stream next + 16r20 tertiary: stream next ]
							 ifFalse: [
									 CollationWeights
										 primary: (code = 1
												  ifTrue: [ CollationWeights implicitPrimary: (implicitWeights numberFor: stream next) ]
												  ifFalse: [
														  CollationWeights primaryOfRank: (rank := rank + (code odd
																            ifTrue: [ (code // 2) negated ]
																            ifFalse: [ code // 2 - 1 ])) ])
										 unicodeSecondary: 16r20
										 tertiary: stream next ] ]) ]
]

{ #category : 'initialization' }
CollationTable >> readTableWithImplicitWeights: anImplicitWeights ofUnicode: aBoolean [

	| stream |
	implicitWeights := anImplicitWeights.
	scripts := CollationScripts new
		           readFrom: CollationRootData scripts;
		           yourself.
	variableTop := aBoolean
		               ifTrue: [ scripts lastVariable ]
		               ifFalse: [ scripts lastPrimaryOf: 'punct' ].
	pages := Array new: 16r2200 withAll: (Array new: 128).
	ownPages := Set new.
	complexEntries := OrderedCollection new.
	sharedSize := 0.
	stream := CollationRootData mappings.
	self readMappingsFrom: stream do: [ :string :elements |
			self prefix: '' at: string put: ((aBoolean or: [ #( 16r13F 16r140 ) includes: string first asInteger ])
					 ifTrue: [ elements ]
					 ifFalse: [ self mergeVariantsOf: elements ]) ].
	self readMappingsFrom: stream do: [ :string :elements | aBoolean ifTrue: [ self prefix: '' at: string put: elements ] ].
	self
		readMappingsFrom: stream
		do: [ :string :elements | aBoolean ifFalse: [ self prefix: string allButLast at: (string last: 1) put: elements ] ]
]

{ #category : 'changing' }
CollationTable >> removeContextAt: codePoint [
	"The character then has the elements that it has alone."

	(self contextAt: codePoint) ifNotNil: [ :context |
		context elements
			ifNil: [ self entryAt: codePoint putNumber: nil ]
			ifNotNil: [ :elements | self entryAt: codePoint put: elements ] ]
]

{ #category : 'accessing' }
CollationTable >> rootWeights [

	^ rootWeights ifNil: [ rootWeights := CollationRootWeights on: self ]
]

{ #category : 'accessing' }
CollationTable >> scripts [

	^ scripts
]

{ #category : 'accessing' }
CollationTable >> variableTop [

	^ variableTop
]
