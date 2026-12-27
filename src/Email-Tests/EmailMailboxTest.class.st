Class {
	#name : 'EmailMailboxTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailMailboxTest >> mailbox [

	^ EmailMailbox bytes: self mailboxBytes
]

{ #category : 'tests' }
EmailMailboxTest >> mailboxBytes [

	^ ('From ana@example.org Fri Nov 21 09:55:06 1997
Subject: one

From here it is a sentence.

From now on, too.
>From quoted
>>From quoted twice

From bob@example.org Fri Nov 21 10:00:00 1997
Subject: two

Second.

' withLineEndings: String lf) asByteArray
]

{ #category : 'tests' }
EmailMailboxTest >> testEmptyMailbox [

	self assertEmpty: (EmailMailbox bytes: #[  ]) messages.
	self assertEmpty: (EmailMailbox bytes: 'Not a mailbox' asByteArray) messages
]

{ #category : 'tests' }
EmailMailboxTest >> testFile [

	| file subjects |
	file := FileSystem memory root / 'mail.mbox'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: self mailboxBytes ].
	subjects := OrderedCollection new.
	(EmailMailbox file: file) messagesDo: [ :each | subjects add: each subject ].
	self assert: subjects asArray equals: #( 'one' 'two' )
]

{ #category : 'tests' }
EmailMailboxTest >> testLinesWithFromAreKept [

	self assert: (self mailbox messages first text lines last: 2) equals: #( '>From quoted' '>>From quoted twice' )
]

{ #category : 'tests' }
EmailMailboxTest >> testLinesWithFromAreUnquoted [

	self
		assert: (self mailbox
				 unquoteFromLines;
				 messages) first text lines
		equals: #( 'From here it is a sentence.' '' 'From now on, too.' 'From quoted' '>From quoted twice' )
]

{ #category : 'tests' }
EmailMailboxTest >> testMessages [

	| messages |
	messages := self mailbox messages.
	self assert: (messages collect: [ :each | each subject ]) equals: #( 'one' 'two' ).
	self assert: messages second text lines equals: #( 'Second.' ).
	self assert: messages first text lines first equals: 'From here it is a sentence.'
]

{ #category : 'tests' }
EmailMailboxTest >> testSeparators [
	"RFC 4155 has the time after the address. Some programs write no address, or a zone."

	#( 'From - Fri Nov 21 09:55:06 1997' 'From ana@example.org Fri Nov 21 09:55 1997' 'From ana@example.org  Fri Nov 21 09:55:06 +0100 1997' )
		do: [ :line |
			self
				assert: (EmailMailbox bytes: (line , String lf , 'Subject: x' , String lf , String lf) asByteArray) messages size
				equals: 1 ]
]
