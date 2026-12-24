"
I leave every group where the root order has it.
"
Class {
	#name : 'CollationNoReordering',
	#superclass : 'CollationReordering',
	#category : 'Collation-Core',
	#package : 'Collation',
	#tag : 'Core'
}

{ #category : 'testing' }
CollationNoReordering >> isNone [

	^ true
]

{ #category : 'accessing' }
CollationNoReordering >> weightOf: primary [

	^ primary
]
