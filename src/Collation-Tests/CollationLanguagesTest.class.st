"
I test how a language is found by its name, and the orders of a few of them. `CollationIcuTest` compares all of them with another implementation.
"
Class {
	#name : 'CollationLanguagesTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Languages',
	#package : 'Collation-Tests',
	#tag : 'Languages'
}

{ #category : 'helpers' }
CollationLanguagesTest >> assert: strings areInOrderOf: aTag [

	self assertCollection: (strings reversed sorted: (Collator forLanguage: aTag)) asArray equals: strings
]

{ #category : 'helpers' }
CollationLanguagesTest >> assert: aTag gives: aString [

	self assert: aTag kind: nil gives: aString
]

{ #category : 'helpers' }
CollationLanguagesTest >> assert: aClass hasValues: associations [
	"Compare the packed data without its compression, because the versions of Pharo do not all write the same gzip."

	associations do: [ :each |
		self assert: (self unpack: (aClass perform: each key) of: each key) equals: (self unpack: each value of: each key) ]
]

{ #category : 'helpers' }
CollationLanguagesTest >> assert: aTag kind: aKind gives: aString [

	| language |
	language := self languageFor: aTag kind: aKind.
	self assert: language locale , ' ' , language kind equals: aString
]

{ #category : 'helpers' }
CollationLanguagesTest >> filesOfRules [

	^ (CollationDataFiles cldr / 'collation') files select: [ :each | each extension = 'xml' ]
]

{ #category : 'helpers' }
CollationLanguagesTest >> languageFor: aTag kind: aKind [

	^ CollationLanguages default languageFor: aTag kind: aKind
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testAllRulesAreRead [
	"The rules of all the files, with those that CLDR marks as a proposal and does not use."

	| count |
	count := 0.
	self filesOfRules do: [ :file |
			(CollationLanguagesGenerator on: CollationDataFiles directory cldr: CollationRootData cldrVersion)
				rulesIn: file
				do: [ :kind :isProposed :rules |
						Collator forRules: rules.
						count := count + 1 ] ].
	self assert: count > CollationLanguages default languages size
]

{ #category : 'tests order' }
CollationLanguagesTest >> testChinese [
	"The pinyin of the three is ding, san, yi. They have 2, 3 and 1 strokes."

	self assert: #( '丁' '三' '一' ) areInOrderOf: 'zh'.
	self assert: #( '一' '丁' '三' ) areInOrderOf: 'zh-u-co-stroke'.
	self assert: #( '一' '丁' '三' ) areInOrderOf: 'zh-Hant'
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testCollatorsAreIndependent [
	"The two share a table, not their options."

	(Collator forLanguage: 'fr') strength: #primary.
	self assert: (Collator forLanguage: 'fr') options strength equals: 3
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testErrorsInImport [
	"A name that is no language tag is an error of the rules, with its place."

	{
		('&a<b [import de--AT]' -> 'de--AT is no language tag').
		('&a<b [import de-AT-CH]' -> 'de-AT-CH is no language tag').
		('&a<b [import de-u-co-nothing]' -> 'No rules have the name').
		('&a<b [import ]' -> 'missing').
		('&a<b [import]' -> 'missing') } do: [ :each |
			self should: [ Collator forRules: each key ] raise: CollationRuleError withExceptionDo: [ :error |
					self assert: error place position equals: 6.
					self assert: (error messageText includesSubstring: each value) ] ]
]

{ #category : 'tests order' }
CollationLanguagesTest >> testFrench [

	self
		assertCollection:
			(#( 'Eric' 'Zoé' 'cote' 'coté' 'côte' 'eric' 'ete' 'zebra' 'Ångström' 'Éric' 'été' 'œuf' ) sorted: (Collator forLanguage: 'fr'))
				asArray
		equals: #( 'Ångström' 'cote' 'coté' 'côte' 'eric' 'Eric' 'Éric' 'ete' 'été' 'œuf' 'zebra' 'Zoé' )
]

{ #category : 'tests order' }
CollationLanguagesTest >> testFrenchOfCanada [
	"The last accent counts first."

	self assert: #( 'cote' 'coté' 'côte' 'côté' ) areInOrderOf: 'fr'.
	self assert: #( 'cote' 'côte' 'coté' 'côté' ) areInOrderOf: 'fr-CA'
]

{ #category : 'tests order' }
CollationLanguagesTest >> testGermanPhoneBook [

	self assert: #( 'Ac' 'Ad' 'Äc' ) areInOrderOf: 'de-u-co-phonebk'.
	self assert: #( 'Ac' 'Äc' 'Ad' ) areInOrderOf: 'de'
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testImport [

	self assert: ((Collator forRules: '[import de-u-co-phonebk] &z<b') collate: 'b' with: 'z') equals: 1.
	self assert: ((Collator forRules: '[import de-u-co-phonebk] &z<b') collate: 'Äc' with: 'Ad') equals: 1.
	self should: [ Collator forRules: '[import de-u-co-nothing]' ] raise: CollationRuleError
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testKind [

	self assert: 'de' kind: 'phonebook' gives: 'de phonebook'.
	self assert: 'de' kind: 'phonebk' gives: 'de phonebook'.
	self assert: 'de-u-co-phonebk' gives: 'de phonebook'.
	self assert: 'de-CH-u-co-phonebk' gives: 'de phonebook'
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testKindOfTheParent [

	self assert: 'de-AT' kind: 'phonebook' gives: 'de_AT phonebook'.
	self assert: 'de-AT' kind: 'search' gives: 'de search'.
	self assert: 'fr' kind: 'search' gives: 'root search'.
	self assert: 'fr' kind: 'searchjl' gives: 'root search'
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testKindThatNoLanguageHas [

	self should: [ Collator forLanguage: 'fr' kind: 'phonebok' ] raise: CollationLanguageError.
	self should: [ Collator forLanguage: 'fr' kind: 'private-kana' ] raise: CollationLanguageError
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testKindThatTheLanguageDoesNotHave [

	self assert: 'fr' kind: 'phonebook' gives: 'root standard'.
	self assert: 'zh' kind: 'phonebook' gives: 'zh pinyin'.
	self assert: 'fr' kind: 'big5han' gives: 'root standard'
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testLanguages [

	self
		assertCollection: CollationLanguages default languages
		hasSameElements: (self filesOfRules collect: [ :each | each basenameWithoutExtension ]).
	self
		assertCollection: (CollationLanguages default kindsOf: 'de-CH') asArray
		equals: #( 'emoji' 'eor' 'phonebook' 'search' 'standard' )
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testOldNames [

	self assert: 'iw' gives: 'he standard'.
	self assert: 'sh' gives: 'sr_Latn standard'.
	self assert: 'cmn-TW' gives: 'zh stroke'
]

{ #category : 'tests tag' }
CollationLanguagesTest >> testOptionsInTag [

	| options |
	options := (Collator forLanguage: 'fr-u-ka-shifted-kb-kc-true-kf-upper-kn-yes-kr-digit-grek-ks-level4-kv-symbol') options.
	self assert: options strength equals: 4.
	self assert: options shifted.
	self assert: options backwards.
	self assert: options caseLevel.
	self assert: options caseFirst equals: #upper.
	self assert: options numeric.
	self assert: options scriptOrder equals: #( 'digit' 'Grek' ).
	self assert: options maxVariable equals: #symbol.
	self deny: (Collator forLanguage: 'fr-CA-u-kb-false') options backwards
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testParents [

	self assert: 'nb' gives: 'no standard'.
	self assert: 'nn-NO' gives: 'no standard'.
	self assert: 'yue' gives: 'zh stroke'.
	self assert: 'yue-CN' gives: 'zh pinyin'.
	self assert: 'sr-ME' gives: 'sr_Latn standard'.
	self assert: 'sr' gives: 'sr standard'
]

{ #category : 'tests order' }
CollationLanguagesTest >> testRootOrder [
	"A language that CLDR does not know has the root order."

	self assert: #( 'a' 'ä' 'b' 'z' ) areInOrderOf: 'xx'
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testRulesAreThoseOfTheFiles [

	| generator |
	generator := CollationLanguagesGenerator on: CollationDataFiles directory cldr: CollationRootData cldrVersion.
	self assert: CollationLanguageData hasValues: generator generatedValues
]

{ #category : 'tests order' }
CollationLanguagesTest >> testSpanish [

	self assert: #( 'chico' 'cuna' 'llama' 'luna' 'nz' 'ñu' 'o' ) areInOrderOf: 'es'.
	self assert: #( 'cuna' 'chico' 'luna' 'llama' 'nz' 'ñu' 'o' ) areInOrderOf: 'es-u-co-trad'
]

{ #category : 'tests order' }
CollationLanguagesTest >> testSwedishAndGerman [

	self assert: #( 'a' 'z' 'å' 'ä' 'ö' ) areInOrderOf: 'sv'.
	self assert: #( 'a' 'ä' 'b' 'o' 'ö' 'z' ) areInOrderOf: 'de'
]

{ #category : 'tests order' }
CollationLanguagesTest >> testSwedishNames [

	self
		assertCollection:
		(#( 'Öberg' 'Zoé' 'Ärlig' 'Andersson' 'Ångström' 'Eric' 'Olsson' 'Åberg' ) sorted: (Collator forLanguage: 'sv')) asArray
		equals: #( 'Andersson' 'Eric' 'Olsson' 'Zoé' 'Åberg' 'Ångström' 'Ärlig' 'Öberg' )
]

{ #category : 'tests rules' }
CollationLanguagesTest >> testTableIsThatOfTheFiles [

	| generator |
	generator := CollationDataGenerator
		             on: CollationDataFiles directory
		             unicode: CollationRootData unicodeVersion
		             cldr: CollationRootData cldrVersion.
	self assert: CollationRootData hasValues: generator generatedValues
]

{ #category : 'tests tag' }
CollationLanguagesTest >> testTag [

	| tag |
	tag := CollationLanguageTag on: 'ZH_hant-tw-x-anything'.
	self assert: tag language equals: 'zh'.
	self assert: tag script equals: 'Hant'.
	self assert: tag region equals: 'TW'.
	self assert: tag locale equals: 'zh_Hant_TW'.
	self assert: (CollationLanguageTag on: 'es-419') region equals: '419'.
	self assert: (CollationLanguageTag on: 'en-US-posix') locale equals: 'en_US_POSIX'.
	self assert: (CollationLanguageTag on: 'und') locale equals: 'root'
]

{ #category : 'tests tag' }
CollationLanguagesTest >> testTagWithExtensions [

	| tag |
	tag := CollationLanguageTag on: 'de-t-en-k0-u-co-phonebk-kn-kr-grek-latn'.
	self assert: tag kind equals: 'phonebk'.
	self assert: (tag keywords at: 'kn') asArray equals: #(  ).
	self assert: (tag keywords at: 'kr') asArray equals: #( 'grek' 'latn' )
]

{ #category : 'tests choice' }
CollationLanguagesTest >> testUsualKind [

	self assert: 'zh' gives: 'zh pinyin'.
	self assert: 'zh-Hans-CN' gives: 'zh pinyin'.
	self assert: 'zh-Hant' gives: 'zh stroke'.
	self assert: 'zh-TW' gives: 'zh stroke'.
	self assert: 'zh' kind: 'standard' gives: 'root standard'
]

{ #category : 'tests tag' }
CollationLanguagesTest >> testWrongOptionsInTag [

	self should: [ Collator forLanguage: 'fr-u-ks-level6' ] raise: CollationOptionError.
	self should: [ Collator forLanguage: 'fr-u-kn-maybe' ] raise: CollationOptionError.
	self should: [ Collator forLanguage: 'fr-u-kr-abcd' ] raise: CollationOptionError
]

{ #category : 'tests tag' }
CollationLanguagesTest >> testWrongTags [

	#( '' 'f' 'français' 'de-' 'de--AT' 'de-u' 'de-u-co-' 'de_é' '1' 'de-AT-CH' ) do: [ :each |
		self should: [ Collator forLanguage: each ] raise: CollationLanguageError ]
]

{ #category : 'helpers' }
CollationLanguagesTest >> unpack: aString of: aSelector [

	^ (aSelector beginsWith: 'packed')
		  ifTrue: [ (GZipReadStream on: aString base64Decoded) upToEnd ]
		  ifFalse: [ aString ]
]
