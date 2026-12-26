"
I write a message on a binary stream. What was read and not changed is copied as it is. What is new is given to me with CRLF at the end of its lines, and I write the line ends that the message has: a message that was read with LF stays a message with LF.

```smalltalk
ByteArray streamContents: [ :stream |
	(EmailWriter on: stream lineEnd: String lf)
		nextPutAll: 'Subject: Hello';
		newLine ]
```
"
Class {
	#name : 'EmailWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'lineEnd'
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
	"Write the bytes as they were read."

	aSegment blocksDo: [ :bytes | stream nextPutAll: bytes ]
]

{ #category : 'writing' }
EmailWriter >> copy: aSource from: start to: stop [

	aSource blocksFrom: start to: stop do: [ :bytes | stream nextPutAll: bytes ]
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
EmailWriter >> setStream: aBinaryStream lineEnd: aByteArray [

	stream := aBinaryStream.
	lineEnd := aByteArray
]
