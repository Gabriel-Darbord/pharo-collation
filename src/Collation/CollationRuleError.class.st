"
I am signaled when a rule cannot be read or applied. I know where the rule is.

```smalltalk
[ Collator forRules: '&a < b <' ] on: CollationRuleError do: [ :error | error place position ]. ""9""
```

place: a `CollationRulePlace`.
"
Class {
	#name : 'CollationRuleError',
	#superclass : 'Error',
	#instVars : [
		'place'
	],
	#category : 'Collation-Rules',
	#package : 'Collation',
	#tag : 'Rules'
}

{ #category : 'signaling' }
CollationRuleError class >> signal: aString at: aRulePlace [

	^ self new
		  place: aRulePlace;
		  signal: aString
]

{ #category : 'accessing' }
CollationRuleError >> messageText [

	^ place ifNil: [ super messageText ] ifNotNil: [
			  '{1}, at {2}' format: {
					  super messageText.
					  place } ]
]

{ #category : 'accessing' }
CollationRuleError >> place [

	^ place
]

{ #category : 'accessing' }
CollationRuleError >> place: aRulePlace [

	place := aRulePlace
]
