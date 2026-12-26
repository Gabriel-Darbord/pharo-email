"
I put an error in this project for a moment, to see whether a check finds it. A check that finds nothing says something only when it can find something.

```smalltalk
(EmailPlantedFault all collect: [ :each | each name ]). ""#('boundary-in-line' 'cut-letter' 'lost-line')""
```

#during: replaces one method while a block runs, and always puts the right one back. Nothing is recorded as a change of the code.
"
Class {
	#name : 'EmailPlantedFault',
	#superclass : 'Object',
	#instVars : [
		'name',
		'targetClass',
		'source'
	],
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'accessing' }
EmailPlantedFault class >> all [

	^ {
		  self boundaryInLine.
		  self cutLetter.
		  self lostLine }
]

{ #category : 'accessing' }
EmailPlantedFault class >> boundaryInLine [

	^ self name: 'boundary-in-line' in: EmailBoundaryTable source: 'bodyDelimitedBy: aLineReader
	"Wrong: the delimiter can be in the middle of the line."

	| line index |
	line := ByteArray streamContents: [ :stream |
		        index := 0.
		        [ (aLineReader byteAt: index) = -1 ] whileFalse: [
			        stream nextPut: (aLineReader byteAt: index).
			        index := index + 1 ] ].
	bodiesByLength do: [ :bodies |
		bodies do: [ :body |
			index := line asString findString: ''--'' , body boundary startingAt: 1 caseSensitive: true.
			index > 0 ifTrue: [
				isClosing := (line asString allButFirst: index + 1 + body boundary size) beginsWith: ''--''.
				^ body ] ] ].
	^ nil'
]

{ #category : 'accessing' }
EmailPlantedFault class >> cutLetter [

	^ self name: 'cut-letter' in: EmailFieldWriter source: 'putEncoded: aString
	"Wrong: a letter can have its bytes in two encoded words."

	| bytes |
	bytes := aString utf8Encoded.
	1 to: bytes size by: 40 do: [ :start |
		self putWord:
			''=?utf-8?B?'' , (bytes copyFrom: start to: (start + 39 min: bytes size)) base64Encoded , ''?='' ]'
]

{ #category : 'accessing' }
EmailPlantedFault class >> lostLine [

	^ self name: 'lost-line' in: EmailPart source: 'needsBlankLine
	"Wrong: a multipart has no empty line before its first part."

	^ self isMultipart not'
]

{ #category : 'instance creation' }
EmailPlantedFault class >> name: aString in: aClass source: anotherString [

	^ self new setName: aString class: aClass source: anotherString
]

{ #category : 'planting' }
EmailPlantedFault >> during: aBlock [

	| wrong right |
	wrong := targetClass compiler compile: source.
	right := targetClass compiledMethodAt: wrong selector.
	^ [
	  targetClass addSelectorSilently: wrong selector withMethod: wrong.
	  aBlock value ] ensure: [ targetClass addSelectorSilently: right selector withMethod: right ]
]

{ #category : 'accessing' }
EmailPlantedFault >> name [

	^ name
]

{ #category : 'initialization' }
EmailPlantedFault >> setName: aString class: aClass source: anotherString [

	name := aString.
	targetClass := aClass.
	source := anotherString
]
