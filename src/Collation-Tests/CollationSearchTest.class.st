"
I test the search of a string in a text, and the place that it answers.
"
Class {
	#name : 'CollationSearchTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Core',
	#package : 'Collation-Tests',
	#tag : 'Core'
}

{ #category : 'helpers' }
CollationSearchTest >> assert: aString isIn: aText at: places [

	self
		assert: aString
		isIn: aText
		at: places
		for: self collator
]

{ #category : 'helpers' }
CollationSearchTest >> assert: aString isIn: aText at: places for: aCollator [
	"Each place has its first and its last index."

	self
		assertCollection: ((aCollator intervalsOf: aString in: aText) collect: [ :each |
					 {
						 each first.
						 each last } ])
		equals: places
]

{ #category : 'helpers' }
CollationSearchTest >> collator [

	^ Collator root
		  strength: #primary;
		  yourself
]

{ #category : 'helpers' }
CollationSearchTest >> mark: codePoint [

	^ String with: (Character value: codePoint)
]

{ #category : 'tests' }
CollationSearchTest >> testContraction [

	| slovak |
	slovak := (Collator forLanguage: 'sk')
		          strength: #primary;
		          yourself.
	self
		assert: 'c'
		isIn: 'chata, cena'
		at: #( #( 8 8 ) )
		for: slovak.
	self
		assert: 'h'
		isIn: 'chata, hora'
		at: #( #( 8 8 ) )
		for: slovak.
	self assert: 'h' isIn: 'chata, hora' at: #( #( 2 2 ) #( 8 8 ) )
]

{ #category : 'tests' }
CollationSearchTest >> testEmptyPattern [

	self assert: '' isIn: 'abc' at: #(  ).
	self assert: (self mark: 16r301) isIn: 'abc' at: #(  )
]

{ #category : 'tests' }
CollationSearchTest >> testExpansion [
	"One character of the text can be equal to two, but not to a part of them."

	self assert: 'oe' isIn: 'un œuf' at: #( #( 4 4 ) ).
	self assert: 'o' isIn: 'un œuf' at: #(  ).
	self assert: 'œuf' isIn: 'un oeuf' at: #( #( 4 7 ) ).
	self assert: 'strasse' isIn: 'Hauptstraße' at: #( #( 6 11 ) )
]

{ #category : 'tests' }
CollationSearchTest >> testHangul [
	"A syllable is not cut."

	| ga gag |
	ga := self mark: 16rAC00.
	gag := self mark: 16rAC01.
	self assert: ga isIn: gag , ga at: #( #( 2 2 ) ).
	self assert: ga isIn: (CollationNormalizer default normalize: gag) at: #(  )
]

{ #category : 'tests' }
CollationSearchTest >> testIgnoredPunctuation [

	| collator |
	collator := self collator
		            shifted: true;
		            yourself.
	self
		assert: 'coop'
		isIn: 'A co-op.'
		at: #( #( 3 7 ) )
		for: collator.
	self
		assert: 'co-op'
		isIn: 'A coop.'
		at: #( #( 3 6 ) )
		for: collator.
	self
		assert: 'co-op'
		isIn: 'A coop, a co-op'
		at: #( #( 11 15 ) )
		for: (collator
				 strength: #quaternary;
				 yourself)
]

{ #category : 'tests' }
CollationSearchTest >> testLanguages [

	self
		assert: 'a'
		isIn: 'ä'
		at: #( #( 1 1 ) )
		for: ((Collator forLanguage: 'de')
				 strength: #primary;
				 yourself).
	self
		assert: 'a'
		isIn: 'ä'
		at: #(  )
		for: ((Collator forLanguage: 'sv')
				 strength: #primary;
				 yourself)
]

{ #category : 'tests' }
CollationSearchTest >> testMarks [
	"A mark goes with its letter, and the indexes are those of the text as it is."

	| text |
	text := 'ae' , (self mark: 16r301) , (self mark: 16r323) , 'b'.
	self assert: 'e' isIn: text at: #( #( 2 4 ) ).
	self assert: 'eb' isIn: text at: #( #( 2 5 ) ).
	self
		assert: 'e'
		isIn: text
		at: #(  )
		for: Collator root.
	self
		assert: 'ẹ'
		isIn: text
		at: #(  )
		for: Collator root.
	self
		assert: 'ẹ' , (self mark: 16r301)
		isIn: text
		at: #( #( 2 4 ) )
		for: Collator root
]

{ #category : 'tests' }
CollationSearchTest >> testNumbers [
	"A number is not found in a longer one."

	| collator |
	collator := self collator
		            numeric: true;
		            yourself.
	self
		assert: '12'
		isIn: '112 a012 12'
		at: #( #( 6 8 ) #( 10 11 ) )
		for: collator.
	self assert: '12' isIn: '112' at: #( #( 2 3 ) )
]

{ #category : 'tests' }
CollationSearchTest >> testPlacesAreEqualToTheString [

	| text |
	text := 'Le cœur a ses raisons que la raison ne connaît point. LA RAISON, laraison; la-raison'.
	#( #primary #secondary #tertiary #quaternary #identical ) do: [ :strength |
			| collator |
			collator := (Collator forLanguage: 'fr')
				            strength: strength;
				            shifted: true;
				            yourself.
			#( 'la raison' 'coeur' 'RAISON' 'connait' ) do: [ :string |
					(collator intervalsOf: string in: text) do: [ :each |
						self assert: (collator is: string equalTo: (text copyFrom: each first to: each last)) ] ] ]
]

{ #category : 'tests' }
CollationSearchTest >> testStartingAt [

	| search |
	search := self collator searchFor: 'a'.
	self assert: (search intervalIn: 'Banana' startingAt: 3) equals: (4 to: 4).
	self assert: (search intervalIn: 'Banana') equals: (2 to: 2).
	self assert: (search intervalIn: 'Banana' startingAt: 7) isNil.
	self assert: (self collator intervalOf: 'x' in: 'Banana') isNil
]

{ #category : 'tests' }
CollationSearchTest >> testStrengths [

	| collator |
	collator := self collator.
	self
		assert: 'e'
		isIn: 'eEéÉ'
		at: #( #( 1 1 ) #( 2 2 ) #( 3 3 ) #( 4 4 ) )
		for: collator.
	self
		assert: 'e'
		isIn: 'eEéÉ'
		at: #( #( 1 1 ) #( 2 2 ) )
		for: (collator
				 strength: #secondary;
				 yourself).
	self
		assert: 'e'
		isIn: 'eEéÉ'
		at: #( #( 1 1 ) )
		for: (collator
				 strength: #tertiary;
				 yourself).
	self
		assert: 'e'
		isIn: 'eEéÉ'
		at: #( #( 1 1 ) #( 3 3 ) )
		for: (collator
				 strength: #primary;
				 caseLevel: true;
				 yourself).
	self
		assert: 'É'
		isIn: 'eEéÉ'
		at: #( #( 4 4 ) )
		for: (Collator root
				 strength: #identical;
				 yourself)
]

{ #category : 'tests' }
CollationSearchTest >> testWithoutAccentsOrCase [

	self assert: 'ete' isIn: 'Un été, des ÉTÉS' at: #( #( 4 6 ) #( 13 15 ) ).
	self assert: 'ÉTÉ' isIn: 'etetete' at: #( #( 1 3 ) #( 5 7 ) ).
	self assert: 'ete' isIn: 'et' at: #(  )
]
