"
I find the files of Unicode and CLDR that the repository keeps in its directory `data`, for the tests.

```smalltalk
CollationDataFiles unicode / 'uca' / 'allkeys.txt'
```

I look in the repositories this package was loaded from, on disk or by Iceberg. When the files are elsewhere, say where the directory `data` is:

```smalltalk
CollationDataFiles directory: 'some/path/data' asFileReference
```

I signal an error when I find nothing: a test without its files must not pass.
"
Class {
	#name : 'CollationDataFiles',
	#superclass : 'Object',
	#classInstVars : [
		'directory'
	],
	#category : 'Collation-Tests-Support',
	#package : 'Collation-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
CollationDataFiles class >> cldr [

	^ self directory / 'cldr' / CollationRootData cldrVersion
]

{ #category : 'accessing' }
CollationDataFiles class >> directory [

	^ directory ifNil: [ directory := self findDirectory ]
]

{ #category : 'accessing' }
CollationDataFiles class >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'private' }
CollationDataFiles class >> findDirectory [

	self sourceDirectories do: [ :each |
			{
				each.
				each parent } do: [ :root | (root / 'data' / 'unicode' / CollationRootData unicodeVersion) exists ifTrue: [ ^ root / 'data' ] ] ].
	^ self error: 'No repository of this package has the directory data. Give it to CollationDataFiles class>>directory:.'
]

{ #category : 'accessing' }
CollationDataFiles class >> repositoryDirectory [

	^ self directory parent
]

{ #category : 'private' }
CollationDataFiles class >> sourceDirectories [
	"Answer the directories this package may have been loaded from: those of its Monticello repositories, then those of Iceberg."

	| repositories |
	repositories := self package mcWorkingCopy repositoryGroup repositories select: [ :each | each isKindOf: MCDirectoryRepository ].
	^ (repositories collect: [ :each | each directory asFileReference ]) , (IceRepository registry
		   select: [ :each | each location isNotNil and: [ each includesPackageNamed: self package name ] ]
		   thenCollect: [ :each | each location asFileReference ])
]

{ #category : 'accessing' }
CollationDataFiles class >> unicode [
	"The files of the version of Unicode that `CollationRootData` names."

	^ self directory / 'unicode' / CollationRootData unicodeVersion
]
