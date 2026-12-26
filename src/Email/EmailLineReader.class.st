"
I go through the lines of a source, for EmailReader. I hold one block of the source, so a source of any size and a line of any length take the same memory.

After #nextLine, `start` is the offset of the line, `stop` the offset of its line end, and `next` the offset of the next line.

A line ends with LF, and a CR before it belongs to the line end. A CR alone ends a line only in a source without any LF, as Pharo writes texts.

```smalltalk
| lines |
lines := EmailLineReader on: (EmailSource bytes: 'one' asByteArray , #[ 13 10 ] , 'two' asByteArray).
lines nextLine. ""true""
lines stop. ""3""
lines next. ""5""
```
"
Class {
	#name : 'EmailLineReader',
	#superclass : 'Object',
	#instVars : [
		'source',
		'limit',
		'buffer',
		'base',
		'lineEnd',
		'start',
		'stop',
		'next',
		'previousStop'
	],
	#category : 'Email-Reading',
	#package : 'Email',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
EmailLineReader class >> on: aSource [

	^ self new setSource: aSource
]

{ #category : 'accessing' }
EmailLineReader >> byteAt: anIndex [
	"The byte of the line at anIndex, where the first one is at 0. Answer -1 after the end of the line, and after the first block of a very long line."

	| offset |
	offset := start + anIndex.
	^ (offset < stop and: [ offset - base < buffer size ])
		  ifTrue: [ buffer at: offset - base + 1 ]
		  ifFalse: [ -1 ]
]

{ #category : 'accessing' }
EmailLineReader >> fieldName [
	"The name of the field that starts on the line, or nil when no field starts there. The name has printable ASCII characters only. RFC 5322, 4.5 allows white space before the colon."

	| size index |
	size := 0.
	[ (self byteAt: size) between: 33 and: 126 ] whileTrue: [
			(self byteAt: size) = 58 ifTrue: [ ^ self nameOfSize: size ].
			size := size + 1 ].
	index := size.
	[ (self byteAt: index) = 32 or: [ (self byteAt: index) = 9 ] ] whileTrue: [ index := index + 1 ].
	^ (self byteAt: index) = 58 ifTrue: [ self nameOfSize: size ]
]

{ #category : 'private' }
EmailLineReader >> findEndOfLine [
	"The offset of the byte that ends the line, or the end of the source. The buffer then has the start of the line."

	| index |
	index := buffer indexOf: lineEnd startingAt: start - base + 1.
	index = 0 ifTrue: [
			self loadBufferFrom: start.
			index := buffer indexOf: lineEnd startingAt: 1 ].
	^ index = 0
		  ifTrue: [ self findEndOfLongLine ]
		  ifFalse: [ base + index - 1 ]
]

{ #category : 'private' }
EmailLineReader >> findEndOfLongLine [

	| offset |
	offset := base + buffer size.
	source blocksFrom: offset to: limit do: [ :bytes |
			| index |
			index := bytes indexOf: lineEnd startingAt: 1.
			index > 0 ifTrue: [ ^ offset + index - 1 ].
			offset := offset + bytes size ].
	^ limit
]

{ #category : 'private' }
EmailLineReader >> findLineEnd [
	"The byte that ends a line: LF when the source has one."

	source blocksFrom: 0 to: limit do: [ :bytes | (bytes indexOf: 10 startingAt: 1) > 0 ifTrue: [ ^ 10 ] ].
	^ 13
]

{ #category : 'testing' }
EmailLineReader >> isBlank [

	^ start = stop
]

{ #category : 'accessing' }
EmailLineReader >> lineEnd [
	"The byte that ends the lines."

	^ lineEnd
]

{ #category : 'private' }
EmailLineReader >> loadBufferFrom: anOffset [

	base := anOffset.
	buffer := source copyFrom: base to: (base + source class blockSize min: limit)
]

{ #category : 'private' }
EmailLineReader >> nameOfSize: aSize [

	aSize = 0 ifTrue: [ ^ nil ].
	^ (buffer copyFrom: start - base + 1 to: start - base + aSize) asString
]

{ #category : 'accessing' }
EmailLineReader >> next [
	"The offset of the next line."

	^ next
]

{ #category : 'accessing' }
EmailLineReader >> nextLine [
	"Go to the next line. Answer false when there is none."

	| end |
	next < limit ifFalse: [ ^ false ].
	previousStop := stop.
	start := next.
	end := self findEndOfLine.
	stop := end.
	next := end + 1 min: limit.
	(lineEnd = 10 and: [ end > start and: [ end < limit and: [ (self sourceByteAt: end - 1) = 13 ] ] ]) ifTrue: [ stop := end - 1 ].
	^ true
]

{ #category : 'accessing' }
EmailLineReader >> previousStop [
	"The offset where the previous line ended."

	^ previousStop
]

{ #category : 'initialization' }
EmailLineReader >> setSource: aSource [

	source := aSource.
	limit := aSource size.
	buffer := #[  ].
	base := start := stop := next := previousStop := 0.
	lineEnd := self findLineEnd
]

{ #category : 'private' }
EmailLineReader >> sourceByteAt: anOffset [

	| index |
	index := anOffset - base + 1.
	^ index <= buffer size
		  ifTrue: [ buffer at: index ]
		  ifFalse: [ (source copyFrom: anOffset to: anOffset + 1) first ]
]

{ #category : 'accessing' }
EmailLineReader >> start [
	"The offset of the first byte of the line."

	^ start
]

{ #category : 'testing' }
EmailLineReader >> startsWith: aByteArray [

	1 to: aByteArray size do: [ :index | (self byteAt: index - 1) = (aByteArray at: index) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'testing' }
EmailLineReader >> startsWithSpace [

	| byte |
	byte := self byteAt: 0.
	^ byte = 32 or: [ byte = 9 ]
]

{ #category : 'accessing' }
EmailLineReader >> stop [
	"The offset of the line end."

	^ stop
]
