"
I test the rules that a user can write: their syntax, the order that they make, and the errors with their place.
"
Class {
	#name : 'CollationRulesTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Rules',
	#package : 'Collation-Tests',
	#tag : 'Rules'
}

{ #category : 'helpers' }
CollationRulesTest >> assert: aString and: anotherString areEqualWith: rules [

	self
		assert: ((Collator forRules: rules)
				 strength: #quaternary;
				 collate: aString with: anotherString)
		equals: 0
]

{ #category : 'helpers' }
CollationRulesTest >> assert: strings areInOrderWith: rules [
	"The strings differ from each other, and they are already in their order."

	| collator |
	collator := (Collator forRules: rules)
		            strength: #quaternary;
		            yourself.
	self assertCollection: (strings reversed sorted: collator) asArray equals: strings.
	strings overlappingPairsDo: [ :a :b | self assert: (collator collate: a with: b) equals: -1 ]
]

{ #category : 'helpers' }
CollationRulesTest >> assert: rules failsAt: position with: aString [

	self should: [ Collator forRules: rules ] raise: CollationRuleError withExceptionDo: [ :error |
			self assert: error place position equals: position.
			self assert: (error messageText includesSubstring: aString) ]
]

{ #category : 'tests order' }
CollationRulesTest >> testBefore [

	self assert: #( 'a' 'ĉ' 'b' ) areInOrderWith: '&[before 1]b<ĉ'.
	self assert: #( 'xa' 'ba' 'bb' ) areInOrderWith: '&[before 2]b<<x'.
	self assert: #( 'xa' 'ba' 'bb' ) areInOrderWith: '&[before 3]b<<<x'
]

{ #category : 'tests order' }
CollationRulesTest >> testBeforeHanCharacters [
	"The place is after the characters of all the other scripts."

	| han seal |
	han := String with: (Character value: 16r4E00).
	seal := String with: (Character value: 16r3D000).
	#( '&[before 1][last regular]<x<y' '&[before 1][top]<x<y' ) do: [ :rules |
			self
				assert: {
						'z'.
						seal.
						'x'.
						'y'.
						han }
				areInOrderWith: rules ]
]

{ #category : 'tests order' }
CollationRulesTest >> testCanonicalEquivalence [

	| composed |
	composed := String with: (Character value: 16rE5).
	self
		assert: {
				'z'.
				composed.
				'za' }
		areInOrderWith: '&z<<' , composed.
	self assert: ((Collator forRules: '&z<' , composed) collate: composed with: 'a' , (Character value: 16r30A) asString) equals: 0
]

{ #category : 'tests order' }
CollationRulesTest >> testCommentsAndSpace [

	self assert: #( 'a' 'z' 'b' ) areInOrderWith: '# a comment & < 
	& a # another
		< z'
]

{ #category : 'tests order' }
CollationRulesTest >> testContraction [

	self assert: #( 'c' 'cz' 'h' 'ch' 'Ch' 'CH' 'i' ) areInOrderWith: '&h<ch<<<Ch<<<CH'
]

{ #category : 'tests order' }
CollationRulesTest >> testContractionAcrossMarks [
	"A mark of another class stands between the two characters. The first one can be a character that the table of Unicode does not name."

	| acute dotBelow |
	acute := String with: (Character value: 16r301).
	dotBelow := String with: (Character value: 16r323).
	{
		'e'.
		(String with: (Character value: 16r4E00)).
		(String with: (Character value: 16r4E01)) } do: [ :each |
			self
				assert: {
						'a'.
						(each , acute).
						(each , dotBelow , acute).
						'b' }
				areInOrderWith: '&a<' , each , acute.
			self
				assert: {
						'b'.
						(each , dotBelow) }
				areInOrderWith: '&a<' , each , acute ]
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorShowsTheText [

	self
		should: [ Collator forRules: '&a < b < < c' ]
		raise: CollationRuleError
		withExceptionDo: [ :error |
		self assert: error messageText equals: 'Characters are missing, at character 10 of the rules: &a < b < >>>< c' ]
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorsInList [

	self assert: '&x<*a-' failsAt: 7 with: 'no character here'.
	self assert: '&x<*a-d-g' failsAt: 8 with: 'cannot start another'.
	self assert: '&x<*bd-f-h' failsAt: 9 with: 'cannot start another'
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorsInPlace [
	"The rule can be read, but the root order has nothing there."

	self assert: '&b < c &[last implicit] < b' failsAt: 8 with: 'Nothing can come after'.
	self assert: '&b < c &\u0300 < b' failsAt: 16 with: 'without a primary weight'
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorsInRelation [

	self assert: '&a < b < ' failsAt: 10 with: 'missing'.
	self assert: '&a < ''b' failsAt: 6 with: 'second quote'.
	self assert: '&a < \' failsAt: 7 with: 'after \'.
	self assert: '&a < \u00G0' failsAt: 6 with: 'no code point'.
	self assert: '&a < b$' failsAt: 7 with: 'begins with a reset'.
	self assert: '&a <* z-b' failsAt: 9 with: 'ends before'.
	self assert: '&a <* xé' failsAt: 7 with: 'cannot have U+00E9'.
	self assert: '&[before 2]a < b' failsAt: 14 with: 'another level'.
	self assert: '&[before 2]a << b < c' failsAt: 19 with: 'stronger'
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorsInReset [

	self assert: 'a < b' failsAt: 1 with: 'begins with a reset'.
	self assert: '&a' failsAt: 3 with: 'No relation'.
	self assert: '& < b' failsAt: 3 with: 'missing'.
	self assert: '&[last letter] < b' failsAt: 1 with: 'no place named last letter'.
	self assert: '&[before 4]a < b' failsAt: 1 with: 'is 1, 2 or 3'
]

{ #category : 'tests errors' }
CollationRulesTest >> testErrorsInSets [

	self assert: '[suppressContractions [a-' failsAt: 26 with: 'not a character of a set'.
	self assert: '[suppressContractions [a-{]]' failsAt: 26 with: 'not a character of a set'.
	self assert: '[suppressContractions [z-a]]' failsAt: 26 with: 'end after its start'.
	self assert: '[suppressContractions [a-a]]' failsAt: 26 with: 'end after its start'.
	self assert: '[optimize [ab z-\u0061]]' failsAt: 17 with: 'end after its start'.
	self assert: '[suppressContractions [ab-c-e]]' failsAt: 29 with: 'No character starts'.
	self assert: '[suppressContractions [a-c -b]]' failsAt: 29 with: 'No character starts'.
	self assert: '[suppressContractions [--a]]' failsAt: 26 with: 'No character starts'.
	self assert: '[suppressContractions [:Latn:]]' failsAt: 24 with: 'not a character of a set'
]

{ #category : 'tests order' }
CollationRulesTest >> testExpansion [

	self assert: #( 'ad' 'ae' 'ä' 'aez' 'äz' 'af' ) areInOrderWith: '&ae<<ä'.
	self assert: #( 'ad' 'ae' 'ä' 'af' ) areInOrderWith: '&a<<<ä/e'
]

{ #category : 'tests order' }
CollationRulesTest >> testIdentical [

	self assert: 'ab' and: 'xb' areEqualWith: '&a=x'
]

{ #category : 'tests order' }
CollationRulesTest >> testLastRuleWins [
	"A character that a second rule moves leaves its first place."

	self assert: #( 'a' 'b' 'c' 'x' 'd' ) areInOrderWith: '&a<x&c<x'.
	self assert: #( 'a' 'y' 'c' 'x' 'd' ) areInOrderWith: '&a<x<y&c<x'
]

{ #category : 'tests order' }
CollationRulesTest >> testLevels [

	self assert: #( 'a' 'e' 'E' 'ez' 'x' 'X' 'xz' 'ê' 'êz' 'f' ) areInOrderWith: '&e<x<<<X<ê'.
	self assert: #( 'a' 'b' 'v' 'w' 'x' ) areInOrderWith: ''.
	self assert: #( 'va' 'wa' 'Wa' 'vb' 'wb' ) areInOrderWith: '&v<<w<<<W'.
	self assert: #( 'va' 'wa' 'vb' ) areInOrderWith: '&v<<<<w'
]

{ #category : 'tests order' }
CollationRulesTest >> testList [

	self assert: #( 'z' 'á' 'b' 'c' 'd' 'x' ) areInOrderWith: '&z<á<*b-dx'.
	self assert: #( 'z' '0' '-' '9' ) areInOrderWith: '&z<*0''-''9'
]

{ #category : 'tests order' }
CollationRulesTest >> testManyCharactersInOnePlace [
	"Ten thousand characters find space between two letters."

	| strings |
	strings := (16r4E00 to: 16r4E00 + 9999) collect: [ :each | String with: (Character value: each) ].
	self assert: strings areInOrderWith: '&a<*\u4E00-\u750F'
]

{ #category : 'tests order' }
CollationRulesTest >> testMoreThanTheSpace [

	self assert: '&a<<<<b<<<<c<<<<d<<<<e' failsAt: 18 with: 'not enough space'
]

{ #category : 'tests order' }
CollationRulesTest >> testOldOperators [

	self assert: #( 'va' 'wa' 'xa' 'vb' ) areInOrderWith: '&v;w,x'
]

{ #category : 'tests options' }
CollationRulesTest >> testOptions [

	| options |
	options := (Collator forRules: '[strength 2][alternate shifted][maxVariable symbol][caseFirst upper][caseLevel on]
	[backwards 2][numericOrdering on][normalization on][reorder Grek digit]') options.
	self assert: options strength equals: 2.
	self assert: options shifted.
	self assert: options maxVariable equals: #symbol.
	self assert: options caseFirst equals: #upper.
	self assert: options caseLevel.
	self assert: options backwards.
	self assert: options numeric.
	self assert: options scriptOrder equals: #( 'Grek' 'digit' )
]

{ #category : 'tests options' }
CollationRulesTest >> testOptionsThatDoNotExist [

	self assert: '&a<b [colour red]' failsAt: 6 with: 'no option named colour'.
	self assert: '[strength 9]' failsAt: 1 with: '9 is no value of the option strength'.
	self assert: '[reorder Grek Abcd]' failsAt: 1 with: 'Abcd'
]

{ #category : 'tests order' }
CollationRulesTest >> testPositions [

	self assert: #( '-' '~' 'x' '1' 'a' ) areInOrderWith: '&[last variable]<''~''<x'.
	self
		assert: {
				'z'.
				'x'.
				(String with: (Character value: 16r4E00)) }
		areInOrderWith: '&[last regular]<x'.
	self assert: 'x' and: '' areEqualWith: '&[last tertiary ignorable]=x'.
	self
		assert: {
				'a'.
				'ax'.
				('a' , (Character value: 16r300) asString) }
		areInOrderWith: '&[first primary ignorable]<<x'
]

{ #category : 'tests order' }
CollationRulesTest >> testPrefix [
	"A sign that repeats the vowel before it."

	self assert: #( 'aa' 'a-' 'ab' ) areInOrderWith: '&a<<<a|''-'''
]

{ #category : 'tests order' }
CollationRulesTest >> testPrefixAndMarks [
	"The contraction after a prefix is found across another mark only when the first character has a rule of its own after this prefix."

	| acrossMark |
	acrossMark := 'pc' , (String with: (Character value: 16r323)) , (String with: (Character value: 16r302)).
	self
		assert: {
				'pb'.
				acrossMark.
				'pd' }
		areInOrderWith: '&x<p|\u0109'.
	self
		assert: {
				'pd'.
				'pc'.
				acrossMark.
				'py' }
		areInOrderWith: '&x<p|c<p|\u0109'
]

{ #category : 'tests order' }
CollationRulesTest >> testQuotesAndEscapes [

	self assert: #( 'a' '&' 'b' ) areInOrderWith: '&a<''&'''.
	self assert: #( 'a' '&' 'b' ) areInOrderWith: '&a<\&'.
	self assert: #( 'a' '''' 'b' ) areInOrderWith: '&a<'''''.
	self assert: #( 'a' 'x''y' 'b' ) areInOrderWith: '&a<''x''''y'''.
	self assert: #( 'a' 'é' 'b' ) areInOrderWith: '&a<\u00E9'.
	self
		assert: {
				'a'.
				(String with: (Character value: 16r1F600)).
				'b' }
		areInOrderWith: '&a<''\U0001F600'''
]

{ #category : 'tests order' }
CollationRulesTest >> testSpaceInBrackets [

	self assert: (Collator forRules: '[ strength  2 ]') options strength equals: 2.
	self assert: #( 'a' 'x' 'b' ) areInOrderWith: '&[ before  1 ]b<x'.
	self assert: '[ ]' failsAt: 1 with: 'no option'
]

{ #category : 'tests order' }
CollationRulesTest >> testUnusedContractions [

	self assert: #( 'cx' 'cz' 'h' ) areInOrderWith: '&h<cx [suppressContractions [c]]'.
	self assert: #( 'cx' 'cz' 'h' ) areInOrderWith: '&h<cx [suppressContractions [a-cx-z]]'.
	#( '[-c]' '[c-]' '[a-c-]' ) do: [ :set |
		self assert: #( '-x' '-z' 'cx' 'cz' 'h' ) areInOrderWith: '&h<cx<''-''x [suppressContractions ' , set , ']' ]
]
