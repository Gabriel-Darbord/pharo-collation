"
I run the examples of the class comments, of the README and of the pages in `docs`. An example is a block of code marked `smalltalk`. A line that ends with a comment, after its full stop, says what the lines up to there print:

    3 + 4. """"7""""

An example without such a line is only compiled.
"
Class {
	#name : 'CollationExamplesTest',
	#superclass : 'TestCase',
	#category : 'Collation-Tests-Documentation',
	#package : 'Collation-Tests',
	#tag : 'Documentation'
}

{ #category : 'accessing' }
CollationExamplesTest >> defaultTimeLimit [

	^ 2 minutes
]

{ #category : 'helpers' }
CollationExamplesTest >> examplesIn: aString [
	"Answer the lines of each example."

	| examples current |
	examples := OrderedCollection new.
	aString lines do: [ :line |
			current ifNil: [ line = '```smalltalk' ifTrue: [ current := OrderedCollection new ] ] ifNotNil: [
					line = '```'
						ifTrue: [
								examples add: current.
								current := nil ]
						ifFalse: [ current add: line ] ] ].
	^ examples
]

{ #category : 'helpers' }
CollationExamplesTest >> resultIn: aLine [
	"Answer the text of the comment that ends the line, or nil."

	| start |
	start := aLine findString: '. "'.
	^ (start > 0 and: [ aLine endsWith: '"' ]) ifTrue: [ aLine copyFrom: start + 3 to: aLine size - 1 ]
]

{ #category : 'helpers' }
CollationExamplesTest >> runExamplesIn: aString of: aSource [
	"Answer the number of results that were checked."

	| count |
	count := 0.
	(self examplesIn: aString) do: [ :lines |
			self class compiler compile: 'example' , String cr , (String cr join: lines).
			lines doWithIndex: [ :line :index |
					(self resultIn: line) ifNotNil: [ :result |
							| answer |
							answer := (self class compiler evaluate: (String cr join: (lines first: index))) printString.
							self
								assert: {
										aSource.
										line.
										answer }
								equals: {
										aSource.
										line.
										result }.
							count := count + 1 ] ] ].
	^ count
]

{ #category : 'tests' }
CollationExamplesTest >> testClassComments [

	#( Collator CollationSearch CollationKey CollationLanguages CollationLanguage CollationLanguageTag CollationReordering
	   CollationRuleParser CollationNormalizer ) do: [ :name |
		self assert: (self runExamplesIn: (self class environment at: name) comment of: name) > 0 ].
	{
		Collator.
		CollationLanguages.
		CollationDataGenerator.
		self class } do: [ :each | each package definedClasses do: [ :class | self runExamplesIn: class comment of: class name ] ]
]

{ #category : 'tests' }
CollationExamplesTest >> testPackagesExtendNoOtherClass [
	"To load the library changes no class of the image, so it changes no order there."

	{
		Collator.
		CollationLanguages.
		CollationDataGenerator } do: [ :each | self assertEmpty: each package extensionMethods ]
]

{ #category : 'tests' }
CollationExamplesTest >> testPages [

	| directory |
	directory := CollationDataFiles repositoryDirectory.
	self assert: (self runExamplesIn: (directory / 'README.md') contents of: 'README.md') > 0.
	self assert: (self runExamplesIn: (directory / 'docs' / 'usage.md') contents of: 'usage.md') > 0.
	(directory / 'docs') files do: [ :each | self runExamplesIn: each contents of: each basename ]
]
