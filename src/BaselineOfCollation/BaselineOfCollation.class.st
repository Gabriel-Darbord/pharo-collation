"
I load the packages of Collation. None of them needs another project.

- `Core`: the algorithm, the table of Unicode, the root order of CLDR, and the reader of rules;
- `Languages`: Core, and the rules of the languages of CLDR;
- `Generator`: Languages, and the reader of the files of Unicode and CLDR that writes the data of the other packages;
- `Tests`: all of it, and the tests;
- `default`: Languages.

```smalltalk
Metacello new
	baseline: 'Collation';
	repository: 'github://Gabriel-Darbord/pharo-collation:main/src';
	load
```
"
Class {
	#name : 'BaselineOfCollation',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfCollation',
	#package : 'BaselineOfCollation'
}

{ #category : 'baselines' }
BaselineOfCollation >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Collation' with: [ spec postLoadDoIt: #resetTables ];
				package: 'Collation-Languages' with: [ spec requires: #( 'Collation' ) ];
				package: 'Collation-Generator' with: [ spec requires: #( 'Collation-Languages' ) ];
				package: 'Collation-Tests' with: [ spec requires: #( 'Collation-Generator' ) ].
			spec
				group: 'Core' with: #( 'Collation' );
				group: 'Languages' with: #( 'Collation-Languages' );
				group: 'Generator' with: #( 'Collation-Generator' );
				group: 'Tests' with: #( 'Collation-Tests' );
				group: 'default' with: #( 'Languages' ) ]
]

{ #category : 'actions' }
BaselineOfCollation >> resetTables [
	"An image that has used an older version keeps the tables made from its data. Metacello sends this after it loads the package Collation."

	self class environment at: #Collator ifPresent: [ :collatorClass | collatorClass resetTables ]
]
