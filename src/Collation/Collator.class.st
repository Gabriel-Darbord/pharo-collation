"
I sort strings as a language does. I am a sort function of Pharo, so `sorted:` and all that takes a sort block take me.

```smalltalk
#( 'zebra' 'été' 'Eric' 'eric' 'ete' ) sorted: (Collator forLanguage: 'fr'). ""#('eric' 'Eric' 'ete' 'été' 'zebra')""
#( 'zebra' 'ärlig' 'arm' ) sorted: (Collator forLanguage: 'sv'). ""#('arm' 'zebra' 'ärlig')""
#( 'Ärger' 'Affe' 'Adler' ) sorted: (Collator forLanguage: 'de' kind: 'phonebook'). ""#('Adler' 'Ärger' 'Affe')""
```

`Collator root` is for strings of no language in particular, and `Collator forRules:` for an order of your own:

```smalltalk
#( 'low' 'high' 'medium' ) sorted: (Collator forRules: '&a < low < medium < high'). ""#('low' 'medium' 'high')""
```

I also compare two strings, make a key to store, and find a string in a text:

```smalltalk
| collator |
collator := (Collator forLanguage: 'fr') strength: #primary; yourself.
collator collate: 'été' with: 'zebra'. ""-1""
collator is: 'ÉTÉ' equalTo: 'ete'. ""true""
(collator keyOf: 'été') < (collator keyOf: 'zebra'). ""true""
(collator intervalOf: 'ete' in: 'Un été') asArray. ""#(4 5 6)""
```

My options say what counts. Each collator that somebody asks for has its own:

```smalltalk
#( 'file10' 'file2' ) sorted: (Collator root numeric: true; yourself). ""#('file2' 'file10')""
```

table: the `CollationTable` with the weights of the characters.
options: the `CollationOptions`.
variableTop: the last primary weight of the punctuation that I shift to the fourth level, or 0.
reordering: the new places of the scripts.
quickComparison: what I ask first. It cannot always answer.
language: the `CollationLanguage` whose rules I follow, or nil.
"
Class {
	#name : 'Collator',
	#superclass : 'SortFunction',
	#instVars : [
		'table',
		'options',
		'variableTop',
		'reordering',
		'language',
		'quickComparison'
	],
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'instance creation' }
Collator class >> ducet [
	"Answer a collator with the default table of the Unicode Collation Algorithm. Its punctuation is shifted, as UTS #10 recommends."

	^ self on: CollationTable ducet options: (CollationOptions new
			   shifted: true;
			   yourself)
]

{ #category : 'instance creation' }
Collator class >> forLanguage: aTag [
	"Answer a collator with the order of a language, such as 'fr', 'zh-Hant' or 'de-AT'. The tag is one of BCP 47. It can also give the kind of order and the options: 'de-u-co-phonebk', 'fr-u-kn-true'. A language that has no rules of its own takes those of its parent, and at the end the root order, as CLDR says."

	^ self forLanguage: aTag kind: nil
]

{ #category : 'instance creation' }
Collator class >> forLanguage: aTag kind: aKind [
	"Answer a collator with another order of a language, such as 'phonebook' for 'de' or 'stroke' for 'zh'. A language without this kind has its usual order."

	^ (CollationRuleSource current languageFor: aTag kind: aKind) collator
]

{ #category : 'instance creation' }
Collator class >> forRules: aString [
	"Answer a collator with the root order and the rules of aString, in the syntax that `CollationRuleParser` describes. A rule that cannot be read is a `CollationRuleError`."

	| tailoring |
	tailoring := CollationTailoring new.
	CollationRuleParser parse: aString for: tailoring.
	^ self on: tailoring finish options: tailoring options
]

{ #category : 'instance creation' }
Collator class >> on: aCollationTable options: aCollationOptions [

	^ self basicNew setTable: aCollationTable options: aCollationOptions
]

{ #category : 'accessing' }
Collator class >> resetTables [
	"Read the tables again when a collator next asks for them."

	CollationTable reset.
	CollationNormalizer reset.
	CollationRuleSource allSubclassesDo: [ :each | each reset ]
]

{ #category : 'instance creation' }
Collator class >> root [
	"Answer a collator with the root order of CLDR, the one to use when the language is not known."

	^ self on: CollationTable root options: CollationOptions new
]

{ #category : 'comparing' }
Collator >> = anObject [
	"Two collators with the same rules, but each with its own table, are not equal."

	^ self class = anObject class and: [ table == anObject table and: [ options = anObject options ] ]
]

{ #category : 'options' }
Collator >> backwards: aBoolean [
	"Say whether the last accent of a string counts first, as in the French of Canada."

	options backwards: aBoolean
]

{ #category : 'options' }
Collator >> caseFirst: aSymbol [
	"Say whether `upper` or `lower` case comes first, before the other differences of the third level, or `off`."

	options caseFirst: aSymbol
]

{ #category : 'options' }
Collator >> caseLevel: aBoolean [
	"Say whether the case counts by itself, after the accents and before the third level. With the strength `primary`, the case then counts and the accents do not."

	options caseLevel: aBoolean
]

{ #category : 'evaluating' }
Collator >> collate: aString with: anotherString [
	"Answer -1 when aString comes before anotherString, 1 when it comes after, and 0 when nothing that counts makes them different."

	^ (quickComparison collate: aString with: anotherString) ifNil: [
			  (CollationComparison
				   options: options
				   reordering: reordering
				   left: (self readerOn: aString)
				   right: (self readerOn: anotherString)) result ]
]

{ #category : 'comparing' }
Collator >> hash [

	^ options hash
]

{ #category : 'searching' }
Collator >> intervalOf: aString in: aText [
	"Answer the first place of aText that is equal to aString for me, as an interval of indexes, or nil."

	^ (self searchFor: aString) intervalIn: aText
]

{ #category : 'searching' }
Collator >> intervalsOf: aString in: aText [
	"Answer all the places of aText that are equal to aString for me."

	^ (self searchFor: aString) intervalsIn: aText
]

{ #category : 'evaluating' }
Collator >> is: aString equalTo: anotherString [
	"Answer whether nothing that counts makes the two strings different."

	^ (self collate: aString with: anotherString) = 0
]

{ #category : 'evaluating' }
Collator >> keyOf: aString [
	"Answer a `CollationKey`. The keys of two strings compare as the strings do."

	^ (CollationKeyWriter options: options reordering: reordering reader: (self readerOn: aString)) key
]

{ #category : 'accessing' }
Collator >> language [
	"Answer the `CollationLanguage` whose rules I follow, or nil when I was not made for a language."

	^ language
]

{ #category : 'accessing' }
Collator >> language: aCollationLanguage [

	language := aCollationLanguage
]

{ #category : 'options' }
Collator >> maxVariable: aSymbol [
	"Say what `shifted:` is about: `space`, `punct` with the spaces, `symbol` with both, or `currency` with all three."

	options maxVariable: aSymbol.
	self readOptions
]

{ #category : 'options' }
Collator >> numeric: aBoolean [
	"Say whether digits count by the value of the number that they write: `file2` before `file10`."

	options numeric: aBoolean.
	self readOptions
]

{ #category : 'accessing' }
Collator >> options [

	^ options
]

{ #category : 'accessing' }
Collator >> options: aCollationOptions [

	options := aCollationOptions.
	self readOptions
]

{ #category : 'copying' }
Collator >> postCopy [

	super postCopy.
	options := options copy
]

{ #category : 'printing' }
Collator >> printOn: aStream [

	super printOn: aStream.
	language ifNotNil: [
			aStream nextPutAll: ' of '.
			language printNameOn: aStream ]
]

{ #category : 'initialization' }
Collator >> readOptions [

	variableTop := options shifted
		               ifFalse: [ 0 ]
		               ifTrue: [
		               options maxVariable ifNil: [ table variableTop ] ifNotNil: [ :name | table scripts lastPrimaryOf: name ] ].
	reordering := CollationReordering on: table scripts names: options scriptOrder.
	quickComparison := CollationQuickComparison
		                   table: table
		                   reordering: reordering
		                   numeric: options numeric
		                   variableTop: variableTop
]

{ #category : 'private' }
Collator >> readerOn: aString [

	^ self readerOn: aString class: CollationElementReader
]

{ #category : 'private' }
Collator >> readerOn: aString class: aClass [

	^ aClass
		  on: aString
		  table: table
		  numeric: options numeric
		  variableTop: variableTop
]

{ #category : 'options' }
Collator >> scriptOrder: names [
	"Give the scripts that come first, by their codes of ISO 15924, such as `Grek`. The groups `space`, `punct`, `symbol`, `currency` and `digit` also have a place, and `others` stands for all that has no name here."

	options scriptOrder: names.
	self readOptions
]

{ #category : 'searching' }
Collator >> searchFor: aString [
	"Answer a `CollationSearch`, to look for aString in several texts, or for all its places in one."

	^ CollationSearch for: aString collator: self
]

{ #category : 'initialization' }
Collator >> setTable: aCollationTable options: aCollationOptions [

	table := aCollationTable.
	self options: aCollationOptions
]

{ #category : 'options' }
Collator >> shifted: aBoolean [
	"Say whether spaces and punctuation are ignored. They count only for the strength `quaternary`, after everything else."

	options shifted: aBoolean.
	self readOptions
]

{ #category : 'sorting' }
Collator >> sorted: aCollection [
	"Answer an array of the strings of aCollection in order. `aCollection sorted: aCollator` gives the same. I first make the key of each string: this is slower for a list in a Latin alphabet, and many times faster when the quick comparison has no answer, as for Korean, or for numbers by value."

	^ self sorted: aCollection by: [ :each | each ]
]

{ #category : 'sorting' }
Collator >> sorted: aCollection by: aBlock [
	"Answer an array of the objects of aCollection. aBlock, or a selector, gives the string of each. It is asked once for each object."

	| pairs |
	pairs := aCollection asArray collect: [ :each | (self keyOf: (aBlock value: each)) -> each ].
	pairs sort: [ :a :b | a key <= b key ].
	^ pairs collect: [ :each | each value ]
]

{ #category : 'options' }
Collator >> strength: aSymbol [
	"Say which differences count. `primary`: letters. `secondary`: accents too. `tertiary`: case and variants too, the usual strength. `quaternary`: shifted punctuation too. `identical`: all, down to the code points."

	options strength: aSymbol
]

{ #category : 'accessing' }
Collator >> table [

	^ table
]
