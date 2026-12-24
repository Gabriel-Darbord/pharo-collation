"
I test what a user asks of a collator: to sort, to compare, to make keys, to find a string, and the options. `CollationIcuTest` compares the options with another implementation.
"
Class {
	#name : 'CollatorTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Core',
	#package : 'Collation-Tests',
	#tag : 'Core'
}

{ #category : 'helpers' }
CollatorTest >> assert: strings areInOrderFor: aCollator [
	"The strings differ for the collator. Their keys sort as they do."

	self assertCollection: (strings reversed sorted: aCollator) asArray equals: strings.
	self
		assertCollection: (strings reversed sorted: [ :a :b | (aCollator keyOf: a) <= (aCollator keyOf: b) ]) asArray
		equals: strings.
	strings overlappingPairsDo: [ :a :b | self deny: (aCollator is: a equalTo: b) ]
]

{ #category : 'helpers' }
CollatorTest >> collator [

	^ Collator root
]

{ #category : 'helpers' }
CollatorTest >> randomStrings: aNumber [
	"Strings of few characters, so that many pairs are almost equal."

	| random characters |
	random := Random seed: 7.
	characters := 'aAbBcChHzZéÉeE -_19' asArray
	              ,
		              (#( 16r301 16r308 16r30C 16r323 16r327 16r3B1 16r3C9 16r416 16r5D0 16r4E00 16r4E8C 16rAC01 16r1100 16r1161 16r11A8
		                  16rFFFE 16r1F600 16r200D 0 ) collect: [ :each | Character value: each ]).
	^ (1 to: aNumber) collect: [ :each |
		  ((1 to: (random nextInteger: 5) - 1) collect: [ :index | characters at: (random nextInteger: characters size) ]) as: String ]
]

{ #category : 'tests options' }
CollatorTest >> testBackwards [

	self assert: #( 'cote' 'côte' 'coté' 'côté' ) areInOrderFor: (self collator
			 backwards: true;
			 yourself)
]

{ #category : 'tests options' }
CollatorTest >> testCaseFirst [

	self assert: #( 'a' 'A' 'á' 'b' 'B' ) areInOrderFor: self collator.
	self assert: #( 'A' 'a' 'á' 'B' 'b' ) areInOrderFor: (self collator
			 caseFirst: #upper;
			 yourself).
	self assert: #( 'a' 'A' 'á' 'b' 'B' ) areInOrderFor: (self collator
			 caseFirst: #lower;
			 yourself)
]

{ #category : 'tests options' }
CollatorTest >> testCaseLevel [
	"The case counts, the accents do not."

	| collator |
	collator := self collator
		            strength: #primary;
		            caseLevel: true;
		            yourself.
	self assert: (collator is: 'role' equalTo: 'rôle').
	self deny: (collator is: 'role' equalTo: 'Role')
]

{ #category : 'tests sorting' }
CollatorTest >> testEqualStringsKeepTheirOrder [

	| collator |
	collator := self collator
		            strength: #primary;
		            yourself.
	self assertCollection: (#( 'É' 'e' 'E' 'é' ) sorted: collator) equals: #( 'É' 'e' 'E' 'é' )
]

{ #category : 'tests sorting' }
CollatorTest >> testEquality [

	self assert: self collator equals: self collator.
	self assert: self collator hash equals: self collator hash.
	self deny: self collator equals: (self collator
			 strength: #primary;
			 yourself).
	self deny: self collator equals: Collator ducet
]

{ #category : 'tests keys' }
CollatorTest >> testKey [

	| collator key |
	collator := self collator.
	key := collator keyOf: 'été'.
	self assert: key < (collator keyOf: 'zebra').
	self assert: key equals: (collator keyOf: 'été').
	self assert: key hash equals: (collator keyOf: 'été') hash.
	self assert: (CollationKey fromBytes: key bytes) equals: key.
	self assert: key bytes class equals: ByteArray
]

{ #category : 'tests keys' }
CollatorTest >> testKeysCompareAsStrings [
	"With all the options, on strings that are almost equal."

	| strings |
	strings := self randomStrings: 400.
	{
		self collator.
		(self collator
			 strength: #identical;
			 yourself).
		(self collator
			 strength: #identical;
			 shifted: true;
			 yourself).
		(self collator
			 strength: #quaternary;
			 shifted: true;
			 scriptOrder: #( 'Grek' 'punct' );
			 yourself).
		(self collator
			 backwards: true;
			 caseLevel: true;
			 caseFirst: #upper;
			 yourself).
		(self collator
			 strength: #primary;
			 caseLevel: true;
			 caseFirst: #upper;
			 yourself).
		(self collator
			 caseFirst: #upper;
			 numeric: true;
			 yourself).
		(Collator ducet
			 strength: #quaternary;
			 yourself).
		(Collator forLanguage: 'ja').
		(Collator forLanguage: 'zh-u-co-stroke-kb').
		(Collator forLanguage: 'cs') } do: [ :collator |
			| keys |
			keys := strings collect: [ :each | collator keyOf: each ].
			1 to: strings size do: [ :index |
					1 to: strings size by: 7 do: [ :other |
							| order |
							order := collator collate: (strings at: index) with: (strings at: other).
							self assert: (keys at: index) < (keys at: other) equals: order < 0.
							self assert: (keys at: index) = (keys at: other) equals: order = 0 ] ] ]
]

{ #category : 'tests keys' }
CollatorTest >> testKeysOfLongRuns [
	"One byte counts up to 32 characters with common weights."

	self
		assert: ((#( 31 32 33 64 65 100 ) flatCollect: [ :size |
					  | string |
					  string := String new: size withAll: $a.
					  {
						  string.
						  (string , 'A').
						  (string , 'á').
						  (string , 'áa') } ]) sorted: self collator)
		areInOrderFor: self collator
]

{ #category : 'tests options' }
CollatorTest >> testMaxVariable [

	| collator |
	collator := self collator
		            shifted: true;
		            maxVariable: #space;
		            yourself.
	self assert: (collator is: 'co op' equalTo: 'coop').
	self deny: (collator is: 'co-op' equalTo: 'coop').
	collator maxVariable: #symbol.
	self assert: (collator is: 'co+op' equalTo: 'coop').
	self should: [ collator maxVariable: #digit ] raise: CollationOptionError
]

{ #category : 'tests options' }
CollatorTest >> testNumeric [

	| collator |
	collator := self collator
		            numeric: true;
		            yourself.
	self assert: #( 'file2' 'file10' 'file11a' 'file100' ) areInOrderFor: collator.
	self assert: #( 'file10' 'file100' 'file11a' 'file2' ) areInOrderFor: self collator.
	self assert: (collator is: 'file007' equalTo: 'file7').
	self
		assert: {
				'9'.
				(String new: 300 withAll: $8).
				(String new: 300 withAll: $9).
				(String new: 301 withAll: $1) }
		areInOrderFor: collator
]

{ #category : 'tests keys' }
CollatorTest >> testQuickComparison [
	"What the quick comparison answers is what the complete one answers."

	| strings |
	strings := self randomStrings: 600.
	{
		self collator.
		(Collator forLanguage: 'cs').
		(Collator forLanguage: 'sv').
		(Collator forLanguage: 'de' kind: 'phonebook').
		(self collator
			 shifted: true;
			 numeric: true;
			 yourself) } do: [ :collator |
			| quick |
			quick := CollationQuickComparison
				         table: collator table
				         reordering: (CollationReordering on: collator table scripts names: #(  ))
				         numeric: collator options numeric
				         variableTop: (collator options shifted
						          ifTrue: [ collator table variableTop ]
						          ifFalse: [ 0 ]).
			strings doWithIndex: [ :string :index |
					1 to: strings size by: 11 do: [ :each |
							(quick collate: string with: (strings at: each)) ifNotNil: [ :answer |
								self assert: answer equals: ((collator keyOf: string) threeWayCompareTo: (collator keyOf: (strings at: each))) ] ] ] ]
]

{ #category : 'tests options' }
CollatorTest >> testScriptOrder [

	self assert: #( '1' 'b' 'я' 'ω' ) reversed areInOrderFor: (self collator
			 scriptOrder: #( 'Grek' 'Cyrl' 'Latn' 'digit' );
			 yourself).
	self assert: #( 'b' 'я' '1' ) areInOrderFor: (self collator
			 scriptOrder: #( 'others' 'digit' );
			 yourself).
	self should: [ self collator scriptOrder: #( 'Grek' 'Grek' ) ] raise: CollationOptionError
]

{ #category : 'tests options' }
CollatorTest >> testShifted [

	| collator |
	collator := self collator
		            shifted: true;
		            yourself.
	self assert: (collator is: 'co-op' equalTo: 'coop').
	self deny: (collator is: 'co+op' equalTo: 'coop').
	collator strength: #quaternary.
	self assert: #( 'co op' 'co-op' 'coop' 'co-ops' ) areInOrderFor: collator.
	self assert: #( 'co op' 'co-op' 'co-ops' 'coop' ) areInOrderFor: self collator
]

{ #category : 'tests sorting' }
CollatorTest >> testSortBlock [

	| collator names |
	collator := self collator.
	names := #( 'b' 'A' 'c' 'a' ).
	self assertCollection: (names sorted: collator) equals: #( 'a' 'A' 'b' 'c' ).
	self
		assertCollection: (names asOrderedCollection
				 sort: collator;
				 yourself)
		equals: #( 'a' 'A' 'b' 'c' ) asOrderedCollection.
	self assertCollection: (names asSortedCollection: collator) asArray equals: #( 'a' 'A' 'b' 'c' ).
	self assertCollection: (names sorted: collator reversed) equals: #( 'c' 'b' 'A' 'a' )
]

{ #category : 'tests sorting' }
CollatorTest >> testSortFunctions [
	"What Pharo makes of a sort function works with a collator."

	| people |
	self assertCollection: (#( 'b' nil 'a' ) sorted: self collator undefinedFirst) equals: #( nil 'a' 'b' ).
	people := {
		          ('Zoé' -> 'Eric').
		          ('Émile' -> 'Eric').
		          ('Abel' -> 'Zoé') }.
	self
		assertCollection: ((people sorted: (PropertySortFunction property: #value collatedWith: self collator)
				  , (PropertySortFunction property: #key collatedWith: self collator)) collect: [ :each | each key ])
		equals: #( 'Émile' 'Zoé' 'Abel' )
]

{ #category : 'tests sorting' }
CollatorTest >> testSortedByKeys [

	self assertCollection: (self collator sorted: #( 'b' 'A' 'c' 'a' ) asOrderedCollection) equals: #( 'a' 'A' 'b' 'c' ).
	self
		assertCollection: (self collator
				 sorted: {
						 (1 -> 'b').
						 (2 -> 'a').
						 (3 -> 'a') }
				 by: #value)
		equals: {
				(2 -> 'a').
				(3 -> 'a').
				(1 -> 'b') }
]

{ #category : 'tests options' }
CollatorTest >> testStrength [

	| collator |
	collator := self collator
		            strength: #primary;
		            yourself.
	self assert: (collator is: 'ete' equalTo: 'ÉTÉ').
	collator strength: #secondary.
	self assert: (collator is: 'ete' equalTo: 'ETE').
	self deny: (collator is: 'ete' equalTo: 'été').
	collator strength: #tertiary.
	self deny: (collator is: 'ete' equalTo: 'ETE').
	self assert: (collator is: 'a' equalTo: 'a' , (String with: (Character value: 16r00AD))).
	collator strength: #identical.
	self deny: (collator is: 'a' equalTo: 'a' , (String with: (Character value: 16r00AD))).
	self assert: (collator is: 'é' equalTo: 'e' , (String with: (Character value: 16r301)))
]

{ #category : 'tests sorting' }
CollatorTest >> testStringsKeepTheirOwnOrder [

	self assertCollection: #( 'b' 'A' 'c' 'a' ) sorted equals: #( 'A' 'a' 'b' 'c' ).
	self assert: 'Z' < 'a'
]

{ #category : 'tests options' }
CollatorTest >> testWrongOptions [

	self should: [ self collator strength: #strong ] raise: CollationOptionError.
	self should: [ self collator caseFirst: #title ] raise: CollationOptionError.
	self should: [ self collator scriptOrder: #( 'Klingon' ) ] raise: CollationOptionError
]
