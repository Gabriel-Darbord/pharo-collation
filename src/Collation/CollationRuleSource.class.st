"
I give the rules of a language to who asks for them by name. I have none myself: the package Collation-Languages has a subclass that knows those of CLDR.
"
Class {
	#name : 'CollationRuleSource',
	#superclass : 'Object',
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'accessing' }
CollationRuleSource class >> current [
	"Answer the source of a loaded package, or one without rules."

	^ self subclasses ifEmpty: [ self new ] ifNotEmpty: [ :classes | classes first default ]
]

{ #category : 'class initialization' }
CollationRuleSource class >> reset [
	"Forget what was read from the data."

	
]

{ #category : 'accessing' }
CollationRuleSource >> languageFor: aTag kind: aKind [
	"Answer an object that understands `collator`."

	^ CollationLanguageError signal: 'The rules of the languages are not loaded. They are in the group Languages of the baseline.'
]

{ #category : 'accessing' }
CollationRuleSource >> rulesForImport: aTag ifAbsent: aBlock [

	^ aBlock value
]
