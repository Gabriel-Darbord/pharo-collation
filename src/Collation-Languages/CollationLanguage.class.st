"
I am the order that a language has, once `CollationLanguages` has found where its rules are.

```smalltalk
(CollationLanguages default languageFor: 'zh-TW' kind: nil) kind. ""'stroke'""
```

tag: the `CollationLanguageTag` that was asked for.
locale: the locale that has the rules: that of the tag, or one of its parents.
kind: the kind of order that was found.
"
Class {
	#name : 'CollationLanguage',
	#superclass : 'Object',
	#instVars : [
		'tag',
		'locale',
		'kind',
		'source'
	],
	#category : 'Collation-Languages-Languages',
	#package : 'Collation-Languages',
	#tag : 'Languages'
}

{ #category : 'instance creation' }
CollationLanguage class >> tag: aLanguageTag locale: aLocale kind: aKind source: aRuleSource [

	^ self basicNew
		  setTag: aLanguageTag
		  locale: aLocale
		  kind: aKind
		  source: aRuleSource
]

{ #category : 'options' }
CollationLanguage >> at: value in: names of: aKey from: results [

	^ results at: (names indexOf: value ifAbsent: [
				   ^ CollationOptionError signal: ('{1} is no value of the option {2} of a language tag. The values are {3}.' format: {
							      value.
							      aKey.
							      (', ' join: names) }) ])
]

{ #category : 'options' }
CollationLanguage >> booleanOf: value of: aKey [

	^ self
		  at: value
		  in: #( 'true' 'yes' 'false' 'no' )
		  of: aKey
		  from: #( true true false false )
]

{ #category : 'accessing' }
CollationLanguage >> collator [
	"Answer a new collator, with the options of the rules and those of the tag."

	| collator options |
	collator := (source collatorOf: locale kind: kind) copy.
	collator language: self.
	tag keywords ifNotEmpty: [ :keywords |
			options := collator options copy.
			keywords keysAndValuesDo: [ :key :values | self setOption: key to: values in: options ].
			collator options: options ].
	^ collator
]

{ #category : 'accessing' }
CollationLanguage >> kind [

	^ kind
]

{ #category : 'accessing' }
CollationLanguage >> locale [

	^ locale
]

{ #category : 'printing' }
CollationLanguage >> printNameOn: aStream [

	aStream
		nextPutAll: locale;
		space;
		nextPutAll: kind
]

{ #category : 'printing' }
CollationLanguage >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	self printNameOn: aStream.
	aStream nextPut: $)
]

{ #category : 'accessing' }
CollationLanguage >> rules [

	^ source rulesOf: locale kind: kind
]

{ #category : 'options' }
CollationLanguage >> setOption: aKey to: values in: options [
	"UTS #35, part 5, section 3.3: the names of the options in a tag."

	| value |
	value := values ifEmpty: [ 'true' ] ifNotEmpty: [ values first ].
	aKey
		caseOf: {
				([ 'ks' ] -> [
					 options strength: (self
							  at: value
							  in: #( 'level1' 'level2' 'level3' 'level4' 'identic' )
							  of: aKey
							  from: CollationOptions strengths) ]).
				([ 'ka' ] -> [
					 options shifted: (self
							  at: value
							  in: #( 'noignore' 'shifted' )
							  of: aKey
							  from: #( false true )) ]).
				([ 'kv' ] -> [ options maxVariable: value ]).
				([ 'kf' ] -> [
					 options caseFirst: (self
							  at: value
							  in: #( 'false' 'lower' 'upper' )
							  of: aKey
							  from: #( #off #lower #upper )) ]).
				([ 'kc' ] -> [ options caseLevel: (self booleanOf: value of: aKey) ]).
				([ 'kb' ] -> [ options backwards: (self booleanOf: value of: aKey) ]).
				([ 'kn' ] -> [ options numeric: (self booleanOf: value of: aKey) ]).
				([ 'kr' ] -> [
					 options scriptOrder: (values collect: [ :each |
								  each size = 4
									  ifTrue: [ each capitalized ]
									  ifFalse: [ each ] ]) ]) }
		otherwise: [ ]
]

{ #category : 'initialization' }
CollationLanguage >> setTag: aLanguageTag locale: aLocale kind: aKind source: aRuleSource [

	tag := aLanguageTag.
	locale := aLocale.
	kind := aKind.
	source := aRuleSource
]

{ #category : 'accessing' }
CollationLanguage >> tag [

	^ tag
]
