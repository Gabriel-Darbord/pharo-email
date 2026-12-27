"
I read a mailbox file (`mbox`, RFC 4155): many messages one after the other, with a line `From ` before each.

```smalltalk
| mailbox |
mailbox := EmailMailbox bytes: 'From ana@example.org Fri Nov 21 09:55:06 1997
Subject: one

First.

From bob@example.org Fri Nov 21 10:00:00 1997
Subject: two

Second.
' asByteArray.
mailbox messages collect: [ :each | each subject ]. ""#('one' 'two')""
```

A line starts a message when it starts with `From `, has a time in it, and follows an empty line or nothing. So a sentence that starts with `From ` stays in its message.

With #file:, the messages keep their contents in the file. #messagesDo: goes through a large file without having all messages in memory.

Many programs write `>From ` for a line that starts with `From ` in a message. #unquoteFromLines removes this `>`. I do not do it without being asked, because the file does not say whether the sender wrote it.
"
Class {
	#name : 'EmailMailbox',
	#superclass : 'Object',
	#instVars : [
		'source',
		'unquotes'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'instance creation' }
EmailMailbox class >> bytes: aByteArray [

	^ self new setSource: (EmailSource bytes: aByteArray)
]

{ #category : 'instance creation' }
EmailMailbox class >> file: aFileReference [
	"The file must stay as it is as long as the messages are used."

	^ self new setSource: (EmailSource file: aFileReference)
]

{ #category : 'testing' }
EmailMailbox >> isQuoted: aLineReader [
	"Whether the line starts with `>From `, or with more than one `>`."

	| index |
	index := 0.
	[ (aLineReader byteAt: index) = 62 ] whileTrue: [ index := index + 1 ].
	index = 0 ifTrue: [ ^ false ].
	#[ 70 114 111 109 32 ] do: [ :byte |
			(aLineReader byteAt: index) = byte ifFalse: [ ^ false ].
			index := index + 1 ].
	^ true
]

{ #category : 'testing' }
EmailMailbox >> isSeparator: aLineReader [
	"Whether the line starts with `From ` and has a time. Different programs write different things after the address."

	| previous index byte |
	(aLineReader startsWith: #[ 70 114 111 109 32 ]) ifFalse: [ ^ false ].
	index := 5.
	previous := 0.
	[ (byte := aLineReader byteAt: index) < 0 ] whileFalse: [
			(byte = 58 and: [ (previous between: 48 and: 57) and: [ (aLineReader byteAt: index + 1) between: 48 and: 57 ] ]) ifTrue: [
				^ true ].
			previous := byte.
			index := index + 1 ].
	^ false
]

{ #category : 'accessing' }
EmailMailbox >> messages [

	^ Array streamContents: [ :stream | self messagesDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
EmailMailbox >> messagesDo: aBlock [
	"Read one message after the other, and give each to aBlock."

	self sourcesDo: [ :each | aBlock value: (EmailReader new readSource: (self unquote: each)) ]
]

{ #category : 'initialization' }
EmailMailbox >> setSource: aSource [

	source := aSource.
	unquotes := false
]

{ #category : 'enumerating' }
EmailMailbox >> sourcesDo: aBlock [
	"Give the source of each message to aBlock, without the line `From ` and without the empty line before the next message."

	| lines start end isAfterBlank |
	lines := EmailLineReader on: source.
	isAfterBlank := true.
	[ lines nextLine ] whileTrue: [
			(isAfterBlank and: [ self isSeparator: lines ]) ifTrue: [
					start ifNotNil: [ aBlock value: (source from: start to: (end max: start)) ].
					start := end := lines next ].
			isAfterBlank := lines isBlank.
			end := isAfterBlank
				       ifTrue: [ lines start ]
				       ifFalse: [ lines next ] ].
	start ifNotNil: [ aBlock value: (source from: start to: end) ]
]

{ #category : 'private' }
EmailMailbox >> unquote: aSource [

	| lines |
	unquotes ifFalse: [ ^ aSource ].
	lines := EmailLineReader on: aSource.
	^ EmailSource bytes: (ByteArray streamContents: [ :stream |
				   [ lines nextLine ] whileTrue: [
						   | start |
						   start := lines start + ((self isQuoted: lines)
							             ifTrue: [ 1 ]
							             ifFalse: [ 0 ]).
						   stream nextPutAll: (aSource copyFrom: start to: lines next) ] ])
]

{ #category : 'configuring' }
EmailMailbox >> unquoteFromLines [
	"Write `From ` where a message has `>From ` at the start of a line, and one `>` less where it has several. A message then is in memory, and its signature can be checked."

	unquotes := true
]
