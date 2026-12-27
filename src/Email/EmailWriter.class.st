"
I write a message on a binary stream. What was read and not changed is copied as it is. What is new is given to me with CRLF at the end of its lines, and I write the line ends that the message has: a message that was read with LF stays a message with LF.

```smalltalk
ByteArray streamContents: [ :stream |
	(EmailWriter on: stream lineEnd: String lf)
		nextPutAll: 'Subject: Hello';
		newLine ]
```

A part can come from another message, which has other line ends. `ownSource` is the source of the message that I write. When I copy lines from another source, they get the line ends of this message.
"
Class {
	#name : 'EmailWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'lineEnd',
		'ownSource'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
EmailWriter class >> on: aBinaryStream lineEnd: aString [

	^ self new setStream: aBinaryStream lineEnd: aString asByteArray
]

{ #category : 'writing' }
EmailWriter >> copy: aSegment [
	"Write lines that were read."

	self copy: aSegment source from: aSegment start to: aSegment stop
]

{ #category : 'writing' }
EmailWriter >> copy: aSource from: start to: stop [
	"The lines of this message keep their bytes. Those of another one get the line ends of this one."

	(self isOwnSource: aSource) ifFalse: [ ^ self copyLines: aSource from: start to: stop ].
	aSource blocksFrom: start to: stop do: [ :bytes | stream nextPutAll: bytes ]
]

{ #category : 'writing' }
EmailWriter >> copyBinary: aSegment [
	"Write bytes that are not lines."

	aSegment blocksDo: [ :bytes | stream nextPutAll: bytes ]
]

{ #category : 'private' }
EmailWriter >> copyLines: aSource from: start to: stop [
	"A CR at the end of a block waits: it belongs to the line end when the next block starts with LF."

	| isReturnWaiting |
	isReturnWaiting := false.
	aSource blocksFrom: start to: stop do: [ :block |
			| bytes |
			bytes := isReturnWaiting
				         ifTrue: [ #[ 13 ] , block ]
				         ifFalse: [ block ].
			isReturnWaiting := aSource lineEndByte = 10 and: [ bytes last = 13 ].
			self
				copyLinesOf: (isReturnWaiting
						 ifTrue: [ bytes allButLast ]
						 ifFalse: [ bytes ])
				endingWith: aSource lineEndByte ].
	isReturnWaiting ifTrue: [ stream nextPut: 13 ]
]

{ #category : 'private' }
EmailWriter >> copyLinesOf: aByteArray endingWith: aByte [

	| start end |
	start := 1.
	[ (end := aByteArray indexOf: aByte startingAt: start) > 0 ] whileTrue: [
			| stop |
			stop := end - 1.
			(aByte = 10 and: [ stop >= start and: [ (aByteArray at: stop) = 13 ] ]) ifTrue: [ stop := stop - 1 ].
			stream next: stop - start + 1 putAll: aByteArray startingAt: start.
			self newLine.
			start := end + 1 ].
	start <= aByteArray size ifTrue: [ stream next: aByteArray size - start + 1 putAll: aByteArray startingAt: start ]
]

{ #category : 'testing' }
EmailWriter >> isOwnSource: aSource [
	"Whether the bytes of aSource have the line ends of the message that I write."

	^ ownSource == aSource
]

{ #category : 'writing' }
EmailWriter >> newLine [

	stream nextPutAll: lineEnd
]

{ #category : 'writing' }
EmailWriter >> nextPutAll: aCollection [
	"Write bytes or ASCII characters without a line end."

	stream nextPutAll: aCollection asByteArray
]

{ #category : 'writing' }
EmailWriter >> nextPutLines: aByteArray [
	"Write bytes whose lines end with CRLF."

	| start end |
	lineEnd = #[ 13 10 ] ifTrue: [ ^ stream nextPutAll: aByteArray ].
	start := 1.
	[ (end := aByteArray indexOf: 13 startingAt: start) > 0 ] whileTrue: [
			stream next: end - start putAll: aByteArray startingAt: start.
			self newLine.
			start := end + 2 ].
	start <= aByteArray size ifTrue: [ stream next: aByteArray size - start + 1 putAll: aByteArray startingAt: start ]
]

{ #category : 'initialization' }
EmailWriter >> ownSource: aSource [
	"What the message was read from, or nil for a new one."

	ownSource := aSource
]

{ #category : 'initialization' }
EmailWriter >> setStream: aBinaryStream lineEnd: aByteArray [

	stream := aBinaryStream.
	lineEnd := aByteArray
]
