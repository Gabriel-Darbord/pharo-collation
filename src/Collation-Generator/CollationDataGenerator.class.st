"
I read the files of Unicode and CLDR and write the packed data of `CollationRootData`.

The directory `data` of the repository has these files for the versions in use. `scripts/fetch-data.sh` downloads those of others. This makes the data again:

```smalltalk
(CollationDataGenerator on: 'data' asFileReference unicode: '18.0.0' cldr: '49.1') generate
```

unicode: the directory of the files of Unicode.
cldr: the directory of the files of CLDR.
entries: the lines of `allkeys.txt`, as associations of a string and an array of elements. An element is an array of the three weights.
ranks: a dictionary from each regular primary weight of the table to its rank.
groups: an ordered dictionary from the names of a group that can change places to the primary weight before its first character.
digitsRank: the rank of the numbers that are compared by value, before the digit 0.
lastVariableRank: the rank of the last variable element in the table of Unicode.
"
Class {
	#name : 'CollationDataGenerator',
	#superclass : 'Object',
	#instVars : [
		'unicode',
		'cldr',
		'entries',
		'ranks',
		'groups',
		'digitsRank',
		'lastVariableRank'
	],
	#pools : [
		'CollationWeights'
	],
	#category : 'Collation-Generator',
	#package : 'Collation-Generator'
}

{ #category : 'instance creation' }
CollationDataGenerator class >> on: aFileReference unicode: unicodeVersion cldr: cldrVersion [

	^ self new setDirectory: aFileReference unicode: unicodeVersion cldr: cldrVersion
]

{ #category : 'reading' }
CollationDataGenerator >> addImplicitGroups [

	self siniformRanges do: [ :range |
			| code |
			code := self scriptCodeAt: range first.
			groups at: code ifAbsentPut: [ CollationWeights implicitPrimary: range third - 1 ] ].
	groups at: 'Hani' put: (CollationWeights implicitPrimary: HaniBoundaryNumber).
	groups at: 'Zzzz' put: (CollationWeights implicitPrimary: UnassignedBoundaryNumber)
]

{ #category : 'other data' }
CollationDataGenerator >> assignedCodePoints [

	| result start |
	result := Set new.
	(self linesOf: unicode / 'ucd' / 'UnicodeData.txt') do: [ :line |
			| codePoint name |
			codePoint := Integer readFrom: (line copyUpTo: $;) base: 16.
			name := (line splitOn: $;) second.
			(name endsWith: 'First>') ifTrue: [ start := codePoint ].
			(name endsWith: 'Last>')
				ifTrue: [ result addAll: (start to: codePoint) ]
				ifFalse: [ result add: codePoint ] ].
	^ result
]

{ #category : 'implicit weights' }
CollationDataGenerator >> blockNamed: aString [

	| line |
	line := (self linesOf: unicode / 'ucd' / 'Blocks.txt') detect: [ :each | (each copyAfter: $;) trimBoth = aString ].
	^ self rangeIn: (line copyUpTo: $;)
]

{ #category : 'implicit weights' }
CollationDataGenerator >> charactersByRadical [
	"The lines have the form '[radical 2=⼁:丨-丩个...]', where a sign - stands for the characters between two others."

	| result |
	result := OrderedCollection new.
	(cldr / 'uca' / 'FractionalUCA_SHORT.txt' readStreamDo: [ :stream | stream upToEnd lines ]) do: [ :line |
			(line beginsWith: '[radical ') ifTrue: [
					| characters |
					characters := (line copyAfter: $:) readStream.
					[ characters peek = $] or: [ characters atEnd ] ] whileFalse: [
							| character |
							character := characters next.
							character = $-
								ifTrue: [ result addAll: (result last + 1 to: characters next codePoint) ]
								ifFalse: [ result add: character codePoint ] ] ] ].
	^ result
]

{ #category : 'reading' }
CollationDataGenerator >> checkTableOfCLDR [
	"The root order of CLDR has the weights of the table of Unicode: only its variable elements differ. The packed data rests on this."

	| ofCLDR |
	ofCLDR := OrderedCollection new.
	self readEntriesOf: cldr / 'uca' / 'allkeys_CLDR.txt' into: ofCLDR.
	ofCLDR asSet = entries asSet ifFalse: [ self error: 'CLDR gives other weights than Unicode to some strings' ]
]

{ #category : 'reading' }
CollationDataGenerator >> codePointsIn: aString [
	"Read '004C 00B7' as a string."

	^ (aString substrings: ' ') collect: [ :each | Character value: (Integer readFrom: each base: 16) ] as: WideString
]

{ #category : 'reading' }
CollationDataGenerator >> codePointsWithProperty: aString [
	"Answer the sorted characters that have this property in PropList.txt."

	| result |
	result := OrderedCollection new.
	(self linesOf: unicode / 'ucd' / 'PropList.txt') do: [ :line |
		(line copyAfter: $;) trimBoth = aString ifTrue: [ result addAll: (self rangeIn: (line copyUpTo: $;)) ] ].
	^ result asArray sort
]

{ #category : 'generating' }
CollationDataGenerator >> compile: selector value: aValue [
	"The value is a string, or an array of numbers."

	CollationRootData class
		compile: (String streamContents: [ :stream |
					 stream
						 nextPutAll: selector;
						 cr;
						 tab;
						 nextPutAll: '"CollationDataGenerator writes this method."';
						 cr;
						 cr;
						 tab;
						 nextPutAll: '^ ';
						 print: aValue ])
		classified: 'generated data'
]

{ #category : 'mappings' }
CollationDataGenerator >> contractionsWithMiddleDot [

	^ self mappingsWithPrefix collect: [ :each | each key ] as: Set
]

{ #category : 'other data' }
CollationDataGenerator >> decompositionsOf: characters [
	"Answer the full canonical decompositions. That of a Hangul syllable follows from its code point."

	| direct expand |
	direct := Dictionary new.
	characters keysAndValuesDo: [ :codePoint :fields |
			| mapping |
			mapping := fields at: 6.
			(mapping isEmpty or: [ mapping first = $< ]) ifFalse: [ direct at: codePoint put: (self codePointsIn: mapping) ] ].
	expand := nil.
	expand := [ :string |
		          WideString streamContents: [ :stream |
				          string do: [ :each |
					          direct
						          at: each codePoint
						          ifPresent: [ :mapping | stream nextPutAll: (expand value: mapping) ]
						          ifAbsent: [ stream nextPut: each ] ] ] ].
	^ direct collect: expand
]

{ #category : 'reading' }
CollationDataGenerator >> fractionalLines [

	^ self linesOf: cldr / 'uca' / 'FractionalUCA_SHORT.txt'
]

{ #category : 'generating' }
CollationDataGenerator >> generate [

	self generatedValues do: [ :each | self compile: each key value: each value ].
	Collator resetTables
]

{ #category : 'generating' }
CollationDataGenerator >> generatedValues [
	"Answer associations of a selector of `CollationRootData` and the value that its method answers."

	self readTable.
	^ {
		  (#marks -> self marks).
		  (#packedImplicitWeights -> self implicitWeights packed).
		  (#packedMappings -> self mappings packed).
		  (#packedNormalization -> self normalization packed).
		  (#packedRadicalOrder -> self radicalOrder packed).
		  (#packedScripts -> self scripts packed).
		  (#unicodeVersion -> unicode basename).
		  (#cldrVersion -> cldr basename) }
]

{ #category : 'implicit weights' }
CollationDataGenerator >> hanRanges [
	"UTS #10 puts the unified ideographs of two blocks before all the others."

	| core ideographs number |
	core := (self blockNamed: 'CJK Unified Ideographs') asArray , (self blockNamed: 'CJK Compatibility Ideographs') asArray.
	core := core asSet.
	ideographs := self unifiedIdeographs.
	number := FirstHanNumber.
	^ (self runsOf: (ideographs select: [ :each | core includes: each ]))
	  , (self runsOf: (ideographs reject: [ :each | core includes: each ])) collect: [ :run |
			  | result |
			  result := {
				            run first.
				            run last.
				            number }.
			  number := number + run size.
			  result ]
]

{ #category : 'implicit weights' }
CollationDataGenerator >> implicitWeights [

	| writer |
	writer := CollationPackedWriter new.
	{
		self siniformRanges.
		self hanRanges } do: [ :ranges |
			writer nextPut: ranges size.
			ranges do: [ :range | range do: [ :each | writer nextPut: each ] ] ].
	^ writer
]

{ #category : 'mappings' }
CollationDataGenerator >> joinImplicitPairsIn: elements [
	"The table writes the weight of a character of UTS #10, section 10.1.3 as two elements. Answer one element, with the character in the place of its primary weight. The two characters with the highest weights stand for themselves."

	| result stream |
	(elements anySatisfy: [ :each | each first > 16rFAFF ]) ifFalse: [ ^ elements ].
	result := OrderedCollection new.
	stream := elements readStream.
	[ stream atEnd ] whileFalse: [
			| element |
			element := stream next.
			(element first between: 16rFB40 and: 16rFBFF) ifTrue: [
					element := {
						           (Character value: ((element first - 16rFB40 bitAnd: 16r3F) bitShift: 15) + (stream next first - 16r8000)).
						           element second.
						           element third } ].
			(element first isInteger and: [ element first > 16rFBFF ]) ifTrue: [
					element := {
						           (Character value: element first).
						           element second.
						           element third } ].
			result add: element ].
	^ result asArray
]

{ #category : 'reading' }
CollationDataGenerator >> linesOf: aFileReference [
	"Answer the lines that have data, without their comments."

	^ (aFileReference readStreamDo: [ :stream | stream upToEnd lines ])
		  collect: [ :line | (line copyUpTo: $#) trimBoth ]
		  thenSelect: [ :line | line isNotEmpty ]
]

{ #category : 'mappings' }
CollationDataGenerator >> mappings [
	"First the strings that both root orders map to the same elements. Then those that the table of Unicode maps and CLDR does not. Then those of CLDR alone, each with the text that has to be before it."

	| writer onlyOfUnicode |
	onlyOfUnicode := self contractionsWithMiddleDot.
	writer := CollationPackedWriter new.
	self writeMappings: (entries reject: [ :entry | onlyOfUnicode includes: entry key ]) on: writer.
	self writeMappings: (entries select: [ :entry | onlyOfUnicode includes: entry key ]) on: writer.
	self writeMappings: self mappingsWithPrefix on: writer.
	^ writer
]

{ #category : 'mappings' }
CollationDataGenerator >> mappingsWithPrefix [
	"The lines have the form '004C | 00B7; [, FB B6, 05]'. The elements are those that the contraction of the table has after the first character."

	| elementsOf |
	elementsOf := Dictionary newFrom: entries.
	^ self fractionalLines select: [ :line | (line copyUpTo: $;) includes: $| ] thenCollect: [ :line |
			  | parts first string |
			  parts := (line copyUpTo: $;) splitOn: $|.
			  first := self codePointsIn: parts first.
			  string := first , (self codePointsIn: parts second).
			  string -> ((elementsOf at: string) allButFirst: (elementsOf at: first) size) ]
]

{ #category : 'other data' }
CollationDataGenerator >> marks [
	"Answer the first and the last character of each range of marks. The characters that Unicode treats as marks, and the joiner U+200D, are marks too."

	| marks |
	marks := (self readCharacters select: [ :fields | fields third first = $M ]) keys asSet.
	marks
		addAll: (self codePointsWithProperty: 'Other_Grapheme_Extend');
		add: 16r200D.
	^ (self runsOf: marks asArray sort) flatCollect: [ :run |
			  {
				  run first.
				  run last } ]
]

{ #category : 'other data' }
CollationDataGenerator >> normalization [
	"See `CollationNormalizer>>readFrom:`."

	| writer characters decompositions previous |
	characters := self readCharacters.
	decompositions := self decompositionsOf: characters.
	writer := CollationPackedWriter new.
	writer nextPut: decompositions size.
	previous := 0.
	decompositions keys sort do: [ :codePoint |
			writer
				nextPut: codePoint - previous;
				nextPutCodePoints: (decompositions at: codePoint).
			previous := codePoint ].
	self
		writeRunsOf: (characters
				 reject: [ :fields | decompositions includesKey: (Integer readFrom: fields first base: 16) ]
				 thenCollect: [ :fields | Integer readFrom: fields fourth ])
		on: writer.
	self writeDigitsOf: characters on: writer.
	^ writer
]

{ #category : 'implicit weights' }
CollationDataGenerator >> radicalOrder [
	"See `CollationImplicitWeights>>readRadicalOrder`."

	| writer blocks next characters |
	blocks := (self runsOf: self unifiedIdeographs) collect: [ :run | run first ].
	next := blocks copy.
	characters := self charactersByRadical.
	characters asSet size = self unifiedIdeographs size ifFalse: [
		self error: 'The order by radical does not have every Han character' ].
	writer := CollationPackedWriter new.
	writer nextPut: blocks size.
	blocks do: [ :each | writer nextPut: each ].
	(self runsOf: characters) do: [ :run |
			| block code offset |
			block := blocks findLast: [ :each | each <= run first ].
			offset := run first - (next at: block).
			code := 2 * (blocks size * (run size - 1) + block - 1).
			offset = 0
				ifTrue: [ writer nextPut: code ]
				ifFalse: [
						writer
							nextPut: code + 1;
							nextPutSigned: offset ].
			next at: block put: run last + 1 ].
	^ writer
]

{ #category : 'reading' }
CollationDataGenerator >> rangeIn: aString [
	"Read '4E00..9FFF' or '4E00' as an interval of code points."

	| ends |
	ends := (aString trimBoth splitOn: '..') collect: [ :each | Integer readFrom: each base: 16 ].
	^ ends first to: ends last
]

{ #category : 'other data' }
CollationDataGenerator >> readCharacters [
	"Answer the fields of UnicodeData.txt by code point. The first and last characters of a range stand for it."

	| result |
	result := Dictionary new.
	(self linesOf: unicode / 'ucd' / 'UnicodeData.txt') do: [ :line |
			| fields |
			fields := line splitOn: $;.
			result at: (Integer readFrom: fields first base: 16) put: fields ].
	^ result
]

{ #category : 'reading' }
CollationDataGenerator >> readEntriesOf: aFileReference into: aCollection [
	"Answer the last primary weight that is variable."

	| last |
	last := 0.
	(self linesOf: aFileReference) do: [ :line |
			line first = $@ ifFalse: [
					| fields elements |
					fields := line splitOn: $;.
					elements := OrderedCollection new.
					(fields second splitOn: $[) allButFirstDo: [ :each |
							| weights |
							weights := (each allButFirst copyUpTo: $]) splitOn: $..
							weights := weights collect: [ :weight | Integer readFrom: weight base: 16 ] as: Array.
							each first = $* ifTrue: [ last := last max: weights first ].
							weights = #( 0 0 0 ) ifFalse: [ elements add: weights ] ].
					aCollection add: (self codePointsIn: fields first) -> elements asArray ] ].
	^ last
]

{ #category : 'reading' }
CollationDataGenerator >> readGroupNamesIn: lines [
	"The lines that begin with [top_byte list the names of the groups in order: codes of scripts, and names in capitals. Hrkt, Hans and Hant are other names of a group before them."

	| special names |
	special := Dictionary newFrom: {
			           ('SPACE' -> 'space').
			           ('PUNCTUATION' -> 'punct').
			           ('SYMBOL' -> 'symbol').
			           ('CURRENCY' -> 'currency').
			           ('DIGIT' -> 'digit') }.
	names := OrderedCollection new.
	lines do: [ :line |
			(line beginsWith: '[top_byte') ifTrue: [
					((line substrings: {
							  Character space.
							  Character tab.
							  $] }) allButFirst: 2) do: [ :word |
							| name |
							name := special at: word ifAbsent: [ word ].
							((name anySatisfy: [ :each | each isLowercase ]) and: [ (names includes: name) not ]) ifTrue: [ names add: name ] ] ] ].
	^ names copyWithoutAll: #( 'Hrkt' 'Hans' 'Hant' )
]

{ #category : 'reading' }
CollationDataGenerator >> readGroupStarts [
	"Answer the name of each group at the first primary weight of its characters. The groups of the characters that the table of Unicode does not name are not there."

	| lines names elementsOf starts |
	lines := self fractionalLines.
	names := self readGroupNamesIn: lines.
	elementsOf := Dictionary newFrom: entries.
	starts := Dictionary new.
	lines doWithIndex: [ :line :index |
			((line beginsWith: 'FDD1 ') and: [ names isNotEmpty ]) ifTrue: [
					| name next |
					name := names removeFirst.
					next := index + 1.
					[ (lines at: next) beginsWith: 'FDD' ] whileTrue: [ next := next + 1 ].
					elementsOf
						at: (self codePointsIn: ((lines at: next) copyUpTo: $;))
						ifPresent: [ :elements | elements ifNotEmpty: [ starts at: elements first first ifAbsentPut: [ name ] ] ] ] ].
	names ifNotEmpty: [ self error: 'Groups without a first character: ' , names asString ].
	^ starts
]

{ #category : 'reading' }
CollationDataGenerator >> readGroups [
	"Give a rank to each regular primary weight, and one to the start of each group. The file FractionalUCA.txt marks a start with a line for U+FDD1 before the first character of the group."

	| starts primaries rank |
	starts := self readGroupStarts.
	primaries := Set new.
	entries do: [ :entry |
			entry value do: [ :element |
				((element first between: 16r200 and: 16rFAFF) and: [ element second > 0 ]) ifTrue: [ primaries add: element first ] ] ].
	groups := OrderedDictionary new.
	ranks := Dictionary new.
	rank := 0.
	primaries asArray sort do: [ :primary |
			starts at: primary ifPresent: [ :names |
					rank := rank + 1.
					groups at: names put: (CollationWeights primaryOfRank: rank).
					names = 'digit' ifTrue: [ digitsRank := rank := rank + 1 ] ].
			ranks at: primary put: (rank := rank + 1) ].
	self addImplicitGroups
]

{ #category : 'reading' }
CollationDataGenerator >> readTable [

	| variable |
	entries := OrderedCollection new.
	variable := self readEntriesOf: unicode / 'uca' / 'allkeys.txt' into: entries.
	self checkTableOfCLDR.
	self readGroups.
	lastVariableRank := ranks at: variable
]

{ #category : 'implicit weights' }
CollationDataGenerator >> runsOf: sortedCodePoints [
	"Answer the longest intervals of consecutive numbers."

	| runs first last |
	runs := OrderedCollection new.
	sortedCodePoints do: [ :each |
			each - 1 = last ifFalse: [
					first ifNotNil: [ runs add: (first to: last) ].
					first := each ].
			last := each ].
	first ifNotNil: [ runs add: (first to: last) ].
	^ runs asArray
]

{ #category : 'reading' }
CollationDataGenerator >> scriptCodeAt: codePoint [
	"The scripts whose characters have a weight of their own in no table."

	^ (#( #( 16r17000 'Tang' ) #( 16r18800 'Tang' ) #( 16r18B00 'Kits' ) #( 16r18D00 'Tang' ) #( 16r18E00 'Jurc' )
	      #( 16r1B170 'Nshu' ) #( 16r3D000 'Seal' ) ) reversed detect: [ :each | codePoint >= each first ]) second
]

{ #category : 'other data' }
CollationDataGenerator >> scripts [
	"See `CollationScripts>>readFrom:`."

	| writer |
	writer := CollationPackedWriter new.
	writer
		nextPut: lastVariableRank;
		nextPut: digitsRank;
		nextPut: groups size.
	groups keysAndValuesDo: [ :name :primary |
			writer
				nextPutCodePoints: name;
				nextPut: primary ].
	^ writer
]

{ #category : 'initialization' }
CollationDataGenerator >> setDirectory: aFileReference unicode: unicodeVersion cldr: cldrVersion [

	unicode := aFileReference / 'unicode' / unicodeVersion.
	cldr := aFileReference / 'cldr' / cldrVersion
]

{ #category : 'implicit weights' }
CollationDataGenerator >> siniformRanges [
	"The table of Unicode gives a base weight to each block of these scripts. Unassigned characters of the blocks do not take part. The characters follow each other by base weight, then by code point, with one number before each script."

	| assigned ranges number previous |
	assigned := self assignedCodePoints.
	ranges := OrderedCollection new.
	(unicode / 'uca' / 'allkeys.txt' readStreamDo: [ :stream | stream upToEnd lines ])
		select: [ :line | line beginsWith: '@implicitweights' ]
		thenDo: [ :line |
				| fields block |
				fields := (line copyAfter: $ ) splitOn: $;.
				block := self rangeIn: fields first.
				(self runsOf: (block select: [ :each | assigned includes: each ])) do: [ :run |
						ranges add: {
								(Integer readFrom: (fields second trimBoth first: 4) base: 16).
								run first.
								run last } ] ].
	number := FirstSiniformNumber.
	^ (ranges asArray sort: [ :a :b |
			   a first = b first
				   ifTrue: [ a second < b second ]
				   ifFalse: [ a first < b first ] ]) collect: [ :range |
			  | code result |
			  code := self scriptCodeAt: range second.
			  code = previous ifFalse: [ number := number + 1 ].
			  previous := code.
			  result := {
				            range second.
				            range third.
				            number }.
			  number := number + range third - range second + 1.
			  result ]
]

{ #category : 'implicit weights' }
CollationDataGenerator >> unifiedIdeographs [

	^ self codePointsWithProperty: 'Unified_Ideograph'
]

{ #category : 'other data' }
CollationDataGenerator >> writeDigitsOf: characters on: writer [
	"Write the code points of the zeros. The other nine digits always follow."

	| zeros previous |
	zeros := (characters select: [ :fields | fields third = 'Nd' and: [ (fields at: 7) = '0' ] ]) keys sort.
	zeros do: [ :zero |
			1 to: 9 do: [ :digit |
					((characters at: zero + digit) at: 7) = digit asString ifFalse: [
						self error: ('The digits after {1} are not in order' format: { zero hex }) ] ] ].
	writer nextPut: zeros size.
	previous := 0.
	zeros do: [ :zero |
			writer nextPut: zero - previous.
			previous := zero ]
]

{ #category : 'mappings' }
CollationDataGenerator >> writeElement: element afterRank: rank on: writer [
	"Answer the rank of this element, or the rank before it when it has none."

	| newRank |
	element first = 0 ifTrue: [
			writer
				nextPut: 0;
				nextPut: element second - 16r20;
				nextPut: element third.
			^ rank ].
	element second = 16r20 ifFalse: [ self error: 'An element with a primary weight has another secondary weight than 0020' ].
	element first isCharacter ifTrue: [
			writer
				nextPut: 1;
				nextPut: element first codePoint;
				nextPut: element third.
			^ rank ].
	newRank := ranks at: element first.
	writer
		nextPutSigned: newRank - rank + (newRank >= rank
					 ifTrue: [ 1 ]
					 ifFalse: [ 0 ]);
		nextPut: element third.
	^ newRank
]

{ #category : 'mappings' }
CollationDataGenerator >> writeMappings: mappings on: writer [
	"See `CollationTable>>readMappingsFrom:do:`."

	| previous |
	writer nextPut: mappings size.
	previous := 0.
	(mappings asArray sort: [ :a :b | a key < b key ]) do: [ :mapping |
			| string elements rank |
			string := mapping key.
			elements := self joinImplicitPairsIn: mapping value.
			writer
				nextPut: string first codePoint - previous;
				nextPut: elements size * 4 + string size - 1.
			previous := string first codePoint.
			string allButFirstDo: [ :each | writer nextPut: each codePoint ].
			rank := 0.
			elements do: [ :element | rank := self writeElement: element afterRank: rank on: writer ] ]
]

{ #category : 'other data' }
CollationDataGenerator >> writeRunsOf: classes on: writer [
	"Write the combining classes that are not 0. A character that has a decomposition does not need one."

	| runs previous |
	runs := OrderedCollection new.
	(classes associations select: [ :each | each value > 0 ] thenCollect: [ :each | each ]) sort do: [ :each |
			(runs isNotEmpty and: [ runs last second = (each key - 1) and: [ runs last third = each value ] ])
				ifTrue: [ runs last at: 2 put: each key ]
				ifFalse: [
						runs add: {
								each key.
								each key.
								each value } ] ].
	writer nextPut: runs size.
	previous := 0.
	runs do: [ :run |
			writer
				nextPut: run first - previous;
				nextPut: run second - run first;
				nextPut: run third.
			previous := run second ]
]
