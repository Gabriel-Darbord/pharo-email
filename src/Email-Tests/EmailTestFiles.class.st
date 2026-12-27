"
I find the files that the repository keeps for the tests, in its directories `data` and `docs`:

```smalltalk
EmailTestFiles directory / 'data' / 'mime4j'
```

I look in the repositories that this package was loaded from, on disk or by Iceberg. When the files are elsewhere, say where the root of the repository is:

```smalltalk
EmailTestFiles directory: 'some/path' asFileReference
```

I signal an error when I find nothing: a test without its files must not pass.
"
Class {
	#name : 'EmailTestFiles',
	#superclass : 'Object',
	#classInstVars : [
		'directory'
	],
	#category : 'Email-Tests-Support',
	#package : 'Email-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
EmailTestFiles class >> bytesOf: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'accessing' }
EmailTestFiles class >> directory [
	"The root of the repository."

	^ directory ifNil: [ directory := self findDirectory ]
]

{ #category : 'accessing' }
EmailTestFiles class >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'private' }
EmailTestFiles class >> findDirectory [

	self sourceDirectories do: [ :each |
			{
				each.
				each parent } do: [ :root | (root / 'data' / 'mime4j') exists ifTrue: [ ^ root ] ] ].
	^ self error: 'No repository of this package has the directory data/mime4j. Give its root to EmailTestFiles class>>directory:.'
]

{ #category : 'accessing' }
EmailTestFiles class >> mime4jMessages [
	"The files with the test messages of Apache James Mime4J, in the order of their names."

	| root |
	root := self directory / 'data' / 'mime4j'.
	^ ((root / 'mimetools-testmsgs') files , (root / 'testmsgs') files select: [ :each | each extension = 'msg' ]) sort: [ :a :b |
		  a pathString < b pathString ]
]

{ #category : 'accessing' }
EmailTestFiles class >> pythonMessages [
	"The files with the test messages of the package email of Python."

	^ ((self directory / 'data' / 'cpython') files select: [ :each | each extension = 'txt' ]) sort: [ :a :b |
		  a pathString < b pathString ]
]

{ #category : 'private' }
EmailTestFiles class >> sourceDirectories [
	"The directories this package may have been loaded from: those of its Monticello repositories, then those of Iceberg."

	| repositories |
	repositories := self package mcWorkingCopy repositoryGroup repositories select: [ :each | each isKindOf: MCDirectoryRepository ].
	^ (repositories collect: [ :each | each directory asFileReference ]) , (IceRepository registry
		   select: [ :each | each location isNotNil and: [ each includesPackageNamed: self package name ] ]
		   thenCollect: [ :each | each location asFileReference ])
]

{ #category : 'accessing' }
EmailTestFiles class >> textOf: aString [
	"The text of a file of data/dkimpy."

	^ (self directory / 'data' / 'dkimpy' / aString) contents
]
