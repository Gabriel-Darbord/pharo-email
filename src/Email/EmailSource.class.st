"
I hold the bytes that a message was read from. A message keeps offsets into me and not a copy of its bytes. My subclasses have the bytes in memory, or in a file.

An offset counts the bytes before a place, so the first byte is at offset 0. An interval holds its first offset and stops before its second one.

```smalltalk
(EmailSource bytes: 'Subject: Hello' asByteArray) copyFrom: 9 to: 14. ""#[72 101 108 108 111]""
```
"
Class {
	#name : 'EmailSource',
	#superclass : 'Object',
	#category : 'Email-Sources',
	#package : 'Email',
	#tag : 'Sources'
}

{ #category : 'accessing' }
EmailSource class >> blockSize [
	"How many bytes are in memory at once when a large interval is read. A multiple of 4, so that each block of clean base64 can be decoded alone."

	^ 65536
]

{ #category : 'instance creation' }
EmailSource class >> bytes: aByteArray [

	^ EmailByteSource on: aByteArray
]

{ #category : 'instance creation' }
EmailSource class >> file: aFileReference [

	^ EmailFileSource on: aFileReference
]

{ #category : 'enumerating' }
EmailSource >> blocksFrom: start to: stop do: aBlock [
	"Give the bytes of the interval to aBlock, one block after the other."

	start to: stop - 1 by: self class blockSize do: [ :offset |
	aBlock value: (self copyFrom: offset to: (offset + self class blockSize min: stop)) ]
]

{ #category : 'accessing' }
EmailSource >> copyFrom: start to: stop [
	"The bytes after offset `start` and up to offset `stop`."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
EmailSource >> from: start to: stop [
	"A source with a part of my bytes."

	^ EmailPartialSource new setSource: self start: start stop: stop
]

{ #category : 'accessing' }
EmailSource >> lineAt: anOffset [
	"The number of the line that has the byte at anOffset. The first line is 1."

	| lineFeeds returns |
	lineFeeds := returns := 0.
	self blocksFrom: 0 to: (anOffset min: self size) do: [ :bytes |
			lineFeeds := lineFeeds + (bytes occurrencesOf: 10).
			returns := returns + (bytes occurrencesOf: 13) ].
	^ 1 + (lineFeeds = 0
		   ifTrue: [ returns ]
		   ifFalse: [ lineFeeds ])
]

{ #category : 'accessing' }
EmailSource >> segment [
	"All of me."

	^ EmailSegment source: self start: 0 stop: self size
]

{ #category : 'accessing' }
EmailSource >> size [

	^ self subclassResponsibility
]
