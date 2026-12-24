"
I make lists of names and measure how long it takes to sort them. The page `docs/performance.md` says what the numbers mean.

```smalltalk
CollationBenchmark new report
```

The names are not those of real people: I put syllables together. The same number of names gives the same names each time.
"
Class {
	#name : 'CollationBenchmark',
	#superclass : 'Object',
	#instVars : [
		'random'
	],
	#category : 'Collation-Tests-Support',
	#package : 'Collation-Tests',
	#tag : 'Support'
}

{ #category : 'names' }
CollationBenchmark >> accentedNames: aNumber [
	"One syllable in three or so has a letter with a mark."

	^ self names: aNumber syllables: self syllables , self accentedSyllables
]

{ #category : 'accessing' }
CollationBenchmark >> accentedSyllables [

	^ #( 'é' 'ré' 'ël' 'ño' 'ö' 'ås' 'çu' 'ü' 'lè' 'ø' 'œ' 'žo' 'ł' )
]

{ #category : 'initialization' }
CollationBenchmark >> initialize [

	super initialize.
	random := Random seed: 42
]

{ #category : 'names' }
CollationBenchmark >> koreanNames: aNumber [
	"Three syllables. The quick comparison has no answer for them."

	random := Random seed: 42.
	^ (1 to: aNumber) collect: [ :each |
		  ((1 to: 3) collect: [ :index | Character value: 16rABFF + (random nextInteger: 11172) ]) as: WideString ]
]

{ #category : 'names' }
CollationBenchmark >> names: aNumber syllables: syllables [

	random := Random seed: 42.
	^ (1 to: aNumber) collect: [ :each | (self wordOf: syllables) , ' ' , (self wordOf: syllables) ]
]

{ #category : 'names' }
CollationBenchmark >> plainNames: aNumber [
	"Answer strings of ASCII such as `Berta Linson`."

	^ self names: aNumber syllables: self syllables
]

{ #category : 'measuring' }
CollationBenchmark >> report [
	"Answer a text with one line for each way to sort 100,000 names, then for each way to load the tables."

	^ String streamContents: [ :stream |
			  {
				  ('ASCII' -> (self plainNames: 100000)).
				  ('Accents' -> (self accentedNames: 100000)).
				  ('Korean' -> (self koreanNames: 100000)) } do: [ :association |
					  self waysToSort do: [ :way |
						  self write: association key , ', ' , way key time: (self timeOf: [ way value value: association value ]) on: stream ] ].
			  self tablesToLoad do: [ :each | self write: 'Load ' , each key time: (self timeToLoad: each value) on: stream ] ]
]

{ #category : 'accessing' }
CollationBenchmark >> syllables [

	^ #( 'an' 'ber' 'cho' 'da' 'el' 'fre' 'gar' 'ha' 'is' 'jo' 'ka' 'lin' 'mar' 'na' 'o' 'pe' 'que' 'ri' 'son' 'ta' 'u' 'vi' 'wal'
	     'xi' 'ya' 'zo' )
]

{ #category : 'measuring' }
CollationBenchmark >> tablesToLoad [

	^ {
		  ('the root order' -> [ Collator root collate: 'œ' with: 'é' ]).
		  ('the root order and Swedish' -> [ (Collator forLanguage: 'sv') collate: 'œ' with: 'é' ]).
		  ('the root order and Chinese by pinyin' -> [ (Collator forLanguage: 'zh') collate: 'œ' with: 'é' ]).
		  ('the root order and Chinese by stroke' -> [ (Collator forLanguage: 'zh-Hant') collate: 'œ' with: 'é' ]) }
]

{ #category : 'measuring' }
CollationBenchmark >> timeOf: aBlock [
	"Answer the shortest of five runs, in milliseconds."

	^ ((1 to: 5) collect: [ :each |
			   Smalltalk garbageCollect.
			   aBlock timeToRun ]) min asMilliSeconds
]

{ #category : 'measuring' }
CollationBenchmark >> timeToLoad: aBlock [
	"Each run begins without the tables."

	^ ((1 to: 5) collect: [ :each |
			   Collator resetTables.
			   Smalltalk garbageCollect.
			   aBlock timeToRun ]) min asMilliSeconds
]

{ #category : 'measuring' }
CollationBenchmark >> waysToSort [

	| root french swedish |
	root := Collator root.
	french := Collator forLanguage: 'fr'.
	swedish := Collator forLanguage: 'sv'.
	^ {
		  ('names sorted' -> [ :names | names sorted ]).
		  ('names sorted: root' -> [ :names | names sorted: root ]).
		  ('names sorted: french' -> [ :names | names sorted: french ]).
		  ('names sorted: swedish' -> [ :names | names sorted: swedish ]).
		  ('root sorted: names' -> [ :names | root sorted: names ]) }
]

{ #category : 'names' }
CollationBenchmark >> wordOf: syllables [

	^ (String streamContents: [ :stream |
		   (random nextInteger: 3) + 1 timesRepeat: [ stream nextPutAll: (syllables at: (random nextInteger: syllables size)) ] ])
		  capitalized
]

{ #category : 'measuring' }
CollationBenchmark >> write: aName time: aNumber on: aStream [

	aStream
		nextPutAll: aName;
		nextPutAll: ': ';
		print: aNumber;
		nextPutAll: ' ms';
		cr
]
