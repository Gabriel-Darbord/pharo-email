Class {
	#name : 'EmailPartTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailPartTest >> readAgain: aMessage [

	^ EmailMessage fromBytes: aMessage asByteArray
]

{ #category : 'tests' }
EmailPartTest >> testAddAndRemoveParts [

	| message again |
	message := self threeParts.
	message removePart: message parts second.
	message addPart: (EmailPart text: 'Last').
	again := self readAgain: message.
	self
		assert: (again parts collect: [ :each | each contentType ] as: Array)
		equals: #( 'text/plain' 'application/octet-stream' 'text/plain' ).
	self assert: again parts last text equals: 'Last'
]

{ #category : 'tests' }
EmailPartTest >> testAddPartToAText [
	"The text becomes the first part."

	| message again |
	message := self read: 'Subject: x
Content-Type: text/plain; charset=utf-8

Hello'.
	message addPart: ((EmailPart content: #[ 1 2 ] type: 'application/octet-stream')
			 fileName: 'a.bin';
			 yourself).
	again := self readAgain: message.
	self assert: again contentType equals: 'multipart/mixed'.
	self assert: again parts first text equals: 'Hello'.
	self assert: again attachments first content equals: #[ 1 2 ]
]

{ #category : 'tests' }
EmailPartTest >> testAttachedMessageIsWrittenAsItWas [

	| attached message |
	attached := self threeParts.
	message := EmailMessage new.
	message multipart: 'mixed' parts: {
			(EmailPart text: 'See this').
			(EmailPart message: attached) }.
	self assert: (self readAgain: message) parts second attachedMessage asByteArray equals: attached asByteArray
]

{ #category : 'tests' }
EmailPartTest >> testAttachedMessageWithLongLinesOrOtherBytes [
	"A message that is attached cannot be encoded (RFC 2046, 5.2.1), so its bytes stay."

	| attached message |
	attached := EmailMessage fromBytes:
		            ('Subject: ' , (String new: 1200 withAll: $x) , String crlf , String crlf , 'Caf') asByteArray , #[ 233 ].
	message := EmailMessage new.
	message attachedMessage: attached.
	self assert: (self readAgain: message) attachedMessage asByteArray equals: attached asByteArray.
	self assert: message contentTransferEncoding equals: '8bit'
]

{ #category : 'tests' }
EmailPartTest >> testBoundaryOfAPartInAText [
	"A text can have the lines of another message in it."

	| message inner again |
	inner := EmailPart multipart: 'mixed' parts: { (EmailPart text: 'x') }.
	message := EmailMessage new.
	message multipart: 'mixed' parts: {
			(EmailPart text: inner asByteArray asString).
			inner }.
	again := self readAgain: message.
	self assert: again parts size equals: 2.
	self assert: again parts first text equals: inner asByteArray asString
]

{ #category : 'tests' }
EmailPartTest >> testChangeOfAFieldKeepsAllOtherBytes [

	| message before after |
	message := self threeParts.
	before := message asByteArray asString.
	message header at: 'Subject' put: 'new'.
	after := message asByteArray asString.
	self assert: after equals: (before copyReplaceAll: 'Subject:   strange   spaces' with: 'Subject: new')
]

{ #category : 'tests' }
EmailPartTest >> testChangeOfAPartKeepsTheOtherParts [

	| message before after |
	message := self threeParts.
	before := message asByteArray asString.
	message parts second attachedMessage header at: 'Subject' put: 'changed'.
	after := message asByteArray asString.
	self assert: after equals: (before copyReplaceAll: 'Subject: inner' with: 'Subject: changed')
]

{ #category : 'tests' }
EmailPartTest >> testChangeOfAPartWithBrokenParameters [
	"What is against the rules cannot be written in a new field, and must not stop the change."

	| part |
	part := self read: 'Content-Type: text/plain; näme=x; format=flowed
Content-Disposition: é; é=1; size=3

Text'.
	part text: 'New'.
	part fileName: 'a.txt'.
	self assert: (part header at: 'Content-Type') equals: 'text/plain; format=flowed; charset=us-ascii'.
	self assert: (part header at: 'Content-Disposition') equals: 'attachment; size=3; filename=a.txt'
]

{ #category : 'tests' }
EmailPartTest >> testChangeOfAText [

	| message again |
	message := self threeParts.
	message parts first text: 'Déjà vu'.
	again := self readAgain: message.
	self assert: again parts first text equals: 'Déjà vu'.
	self assert: again parts size equals: 3.
	self assert: again parts third content equals: #[ 0 1 2 ].
	self assertEmpty: again structureFaults
]

{ #category : 'tests' }
EmailPartTest >> testLongNameOfAFile [

	| part |
	part := EmailPart content: #[ 1 ] type: 'application/octet-stream'.
	part fileName: (String new: 400 withAll: (Character value: 16r4E2D)) , '.txt'.
	self assert: part safeFileName utf8Encoded size <= 255.
	self assert: (part safeFileName endsWith: '.txt')
]

{ #category : 'tests' }
EmailPartTest >> testMessageOfAPart [

	| message |
	message := self threeParts.
	self assert: message parts first message identicalTo: message.
	self assert: message parts second attachedMessage message identicalTo: message parts second attachedMessage
]

{ #category : 'tests' }
EmailPartTest >> testNamesOfFiles [

	| part |
	part := EmailPart content: #[ 1 ] type: 'application/octet-stream'.
	{
		('../../etc/passwd' -> 'passwd').
		('C:\Temp\a.txt' -> 'a.txt').
		('.hidden' -> 'hidden').
		('..' -> 'attachment').
		('a:b?.txt' -> 'a_b_.txt').
		('été.txt' -> 'été.txt') } do: [ :each |
			part fileName: each key.
			self assert: part fileName equals: each key.
			self assert: part safeFileName equals: each value ]
]

{ #category : 'tests' }
EmailPartTest >> testSaveIn [

	| directory part |
	directory := FileSystem memory root.
	part := EmailPart content: #[ 1 2 3 ] type: 'application/octet-stream'.
	part fileName: 'a.bin'.
	self assert: (part saveIn: directory) basename equals: 'a.bin'.
	self assert: (part saveIn: directory) basename equals: 'a-2.bin'.
	self assert: (directory / 'a-2.bin' binaryReadStreamDo: [ :stream | stream upToEnd ]) equals: #[ 1 2 3 ]
]

{ #category : 'tests' }
EmailPartTest >> testSaveToReplacesAFile [

	| file |
	file := FileSystem memory root / 'a.bin'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 9 9 9 9 ] ].
	(EmailPart content: #[ 1 ] type: 'application/octet-stream') saveTo: file.
	self assert: (file binaryReadStreamDo: [ :stream | stream upToEnd ]) equals: #[ 1 ]
]

{ #category : 'tests' }
EmailPartTest >> threeParts [

	^ self read: 'From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 -0600
Subject:   strange   spaces
X-Note: caf=E9
Content-Type: multipart/mixed;
	boundary="b1"

Before
--b1
Content-type: TEXT/plain;charset=us-ascii

One
--b1
Content-Type: message/rfc822

Subject: inner

Inner text
--b1
Content-Type: application/octet-stream; name=x.bin
Content-Transfer-Encoding: base64

AAEC
--b1--
After
'
]
