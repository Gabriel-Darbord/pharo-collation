"
I know the orders of the languages of CLDR. I read the rules of a language when somebody first asks for it, and I keep its table.

```smalltalk
(CollationLanguages default kindsOf: 'de') asArray. ""#('emoji' 'eor' 'phonebook' 'search' 'standard')""
```

kinds: for each file of CLDR, the names of the kinds of order that it has. A file without any says that the root order is right for the language.
defaultKinds: the kind that a language has when nothing else is asked, if it is not `standard`.
parents: the parent of a locale, when it is not the locale with one part less.
aliases: the names of today for old codes of languages.
scripts: the script of a language in some regions, when it is not its usual one.
smallRules: the rules by locale and kind, those of the biggest files left out.
collators: those that I have made, by locale and kind.
"
Class {
	#name : 'CollationLanguages',
	#superclass : 'CollationRuleSource',
	#instVars : [
		'kinds',
		'defaultKinds',
		'parents',
		'aliases',
		'scripts',
		'smallRules',
		'collators'
	],
	#classInstVars : [
		'default'
	],
	#category : 'Collation-Languages-Languages',
	#package : 'Collation-Languages',
	#tag : 'Languages'
}

{ #category : 'accessing' }
CollationLanguages class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'accessing kinds' }
CollationLanguages class >> kindAliases [
	"The short names of BCP 47."

	^ Dictionary newFromPairs: #( 'phonebk' 'phonebook' 'trad' 'traditional' 'dict' 'dictionary' 'gb2312' 'gb2312han' )
]

{ #category : 'accessing kinds' }
CollationLanguages class >> oldKinds [
	"Names that CLDR has kept without any rules."

	^ #( 'big5han' 'direct' 'ducet' 'gb2312han' 'reformed' )
]

{ #category : 'class initialization' }
CollationLanguages class >> reset [

	default := nil
]

{ #category : 'rules' }
CollationLanguages >> collatorOf: aLocale kind: aKind [
	"Answer the collator that I keep. Whoever gives it to a user makes a copy."

	| name |
	name := aLocale , ' ' , aKind.
	^ collators at: name ifAbsent: [
			  | tailoring collator |
			  tailoring := CollationTailoring new.
			  CollationRuleParser parse: (self rulesOf: aLocale kind: aKind) for: tailoring source: name.
			  collator := Collator on: tailoring finish options: tailoring options.
			  collators := collators copy
				               at: name put: collator;
				               yourself.
			  collator ]
]

{ #category : 'initialization' }
CollationLanguages >> initialize [

	super initialize.
	kinds := self readWords: CollationLanguageData kinds.
	defaultKinds := self readWords: CollationLanguageData defaultKinds.
	parents := self readWords: CollationLanguageData parents.
	aliases := self readWords: CollationLanguageData aliases.
	scripts := self readWords: CollationLanguageData scripts.
	collators := Dictionary new
]

{ #category : 'choosing' }
CollationLanguages >> isPrivate: aKind [
	"Rules that only other rules import."

	^ aKind beginsWith: 'private-'
]

{ #category : 'choosing' }
CollationLanguages >> kindNamed: aName [
	"Answer nil when no name is given."

	| name |
	aName ifNil: [ ^ nil ].
	name := aName asString asLowercase.
	name := self class kindAliases at: name ifAbsent: [ name ].
	((self isPrivate: name) not and: [
		 (self class oldKinds includes: name) or: [ kinds anySatisfy: [ :each | each includes: name ] ] ]) ifFalse: [
		^ CollationLanguageError signal: ('No language has an order named {1}' format: { aName }) ].
	^ name
]

{ #category : 'accessing' }
CollationLanguages >> kindsOf: aTag [
	"Answer the names of the orders that a language has, with those of its parents, sorted. The orders of the root, such as `eor` and `emoji`, are there for all languages."

	| result |
	result := Set new.
	(self localesFrom: (CollationLanguageTag on: aTag)) do: [ :each | result addAll: (kinds at: each ifAbsent: [ #(  ) ]) ].
	^ (result reject: [ :each | self isPrivate: each ]) asArray sort
]

{ #category : 'accessing' }
CollationLanguages >> languageFor: aTag kind: aKind [

	| tag |
	tag := CollationLanguageTag on: aTag.
	^ self languageFor: tag kindNamed: (self kindNamed: (aKind ifNil: [ tag kind ]))
]

{ #category : 'choosing' }
CollationLanguages >> languageFor: aLanguageTag kindNamed: aName [
	"UTS #35, part 5, section 3.1.2: look for the kind in the language and its parents. Then a kind of search becomes `search`. Then comes the usual kind of the language, then `standard`, then the root order alone."

	| locales usual wanted |
	locales := self localesFrom: aLanguageTag.
	usual := locales
		         detect: [ :each | defaultKinds includesKey: each ]
		         ifFound: [ :each | (defaultKinds at: each) first ]
		         ifNone: [ 'standard' ].
	wanted := OrderedCollection new.
	aName ifNotNil: [
			wanted add: aName.
			(aName beginsWith: 'search') ifTrue: [ wanted add: 'search' ] ].
	wanted
		add: usual;
		add: 'standard'.
	wanted do: [ :kind |
			locales detect: [ :each | (kinds at: each ifAbsent: [ #(  ) ]) includes: kind ] ifFound: [ :locale |
					^ CollationLanguage
						  tag: aLanguageTag
						  locale: locale
						  kind: kind
						  source: self ] ].
	^ CollationLanguage
		  tag: aLanguageTag
		  locale: 'root'
		  kind: 'standard'
		  source: self
]

{ #category : 'accessing' }
CollationLanguages >> languages [
	"Answer the names of the locales that CLDR has a file for, sorted."

	^ kinds keys sort
]

{ #category : 'choosing' }
CollationLanguages >> localesFrom: aLanguageTag [
	"Answer the locale and its parents, the root last."

	| tag result locale |
	tag := aLanguageTag copy.
	self replaceAliasIn: tag.
	tag script ifNil: [
		tag region ifNotNil: [ :region | scripts at: tag language , '_' , region ifPresent: [ :words | tag script: words first ] ] ].
	result := OrderedCollection new.
	tag localesToTry do: [ :each |
			result add: each.
			locale := each.
			[ parents includesKey: locale ] whileTrue: [
					locale := (parents at: locale) first.
					result add: locale.
					(parents includesKey: locale) ifFalse: [
							(CollationLanguageTag on: locale) localesToTry allButFirstDo: [ :parent |
									locale := parent.
									result add: parent ] ] ].
			locale = each ifFalse: [
					^ result
						  add: 'root';
						  yourself ] ].
	result last = 'root' ifFalse: [ result add: 'root' ].
	^ result
]

{ #category : 'initialization' }
CollationLanguages >> readWords: aString [
	"Read lines of words: a name, then what belongs to it."

	^ aString lines
		  collect: [ :line |
				  | words |
				  words := line substrings: ' '.
				  words first -> words allButFirst ]
		  as: Dictionary
]

{ #category : 'choosing' }
CollationLanguages >> replaceAliasIn: aLanguageTag [
	"An old code can also stand for a language with a script."

	| names |
	names := aLanguageTag region ifNil: [ { aLanguageTag language } ] ifNotNil: [ :region |
			         {
				         (aLanguageTag language , '_' , region).
				         aLanguageTag language } ].
	names do: [ :each |
			aliases at: each ifPresent: [ :words |
					| other |
					other := CollationLanguageTag on: words first.
					aLanguageTag language: other language.
					aLanguageTag script ifNil: [ aLanguageTag script: other script ].
					^ self ] ]
]

{ #category : 'accessing' }
CollationLanguages >> rulesForImport: aTag ifAbsent: aBlock [

	| tag kind |
	tag := CollationLanguageTag on: aTag.
	kind := tag kind ifNil: [ 'standard' ] ifNotNil: [ :name | self class kindAliases at: name ifAbsent: [ name ] ].
	^ self
		  rulesOf:
		  ((self localesFrom: tag) detect: [ :each | (kinds at: each ifAbsent: [ #(  ) ]) includes: kind ] ifNone: [ ^ aBlock value ])
		  kind: kind
]

{ #category : 'rules' }
CollationLanguages >> rulesOf: aLocale kind: aKind [
	"Answer the text of the rules, without the comments of CLDR."

	| name |
	name := aLocale , ' ' , aKind.
	^ (CollationLanguageData rulesAt: name) ifNil: [
		  (smallRules ifNil: [ smallRules := CollationLanguageData smallRules ]) at: name ifAbsent: [ '' ] ]
]
