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
EmailPartTest >> testChangedMessageThatWasEncoded [
	"All ways to get the content give the changed message."

	| old |
	old := self crlf: 'Subject: Hello||Text'.
	#( 'message/rfc822' 'message/global' ) do: [ :type |
			| message part copy file |
			message := self read: ('Content-Type: multipart/mixed; boundary=b

--b
Content-Type: {1}
Content-Transfer-Encoding: base64

{2}
--b--
' format: {
						            type.
						            old asByteArray base64Encoded }).
			part := message parts first.
			self assert: part attachedMessage subject equals: 'Hello'.
			self assert: part content asString equals: old.
			part attachedMessage header at: 'Subject' put: 'Edited'.
			copy := EmailMessage fromBytes: message asByteArray.
			self assert: copy parts first attachedMessage subject equals: 'Edited'.
			self assert: (EmailMessage fromBytes: part content) subject equals: 'Edited'.
			file := FileSystem memory root / 'message.eml'.
			part saveTo: file.
			self assert: (EmailMessage fromFile: file) subject equals: 'Edited' ]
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
EmailPartTest >> testMessageThatGetsAHeaderInUtf8 [
	"RFC 6532, 3.7. The parts around the message say that there are other bytes than ASCII."

	| address message copy |
	address := 'zo' , (String with: (Character value: 233)) , '@example.org'.
	message := EmailMessage compose: [ :mail |
			           mail
				           text: 'Look';
				           attachMessage: (EmailMessage fromString: (self crlf: 'Subject: Tea||Hello')) ].
	message parts second attachedMessage header at: 'To' put: address.
	copy := self readAgain: message.
	self assert: copy contentTransferEncoding equals: '8bit'.
	self assert: copy parts second contentType equals: 'message/global'.
	self assert: copy parts second contentTransferEncoding equals: '8bit'.
	self assert: copy parts second attachedMessage to first address equals: address
]

{ #category : 'tests' }
EmailPartTest >> testMessageWithAHeaderInUtf8 [
	"RFC 6532, 3.7."

	| subject utf8 message copy |
	subject := 'Caf' , (String with: (Character value: 233)).
	utf8 := EmailMessage fromString: (self crlf: 'Subject: ' , subject , '||Hello').
	message := EmailMessage compose: [ :mail |
			           mail
				           from: 'ana@example.org';
				           text: 'Look';
				           attachMessage: utf8;
				           attachMessage: (EmailMessage fromString: (self crlf: 'Subject: Tea||Hello')) ].
	copy := self readAgain: message.
	self
		assert: (copy parts collect: [ :each | each contentType ] as: Array)
		equals: #( 'text/plain' 'message/global' 'message/rfc822' ).
	self assert: copy parts second attachedMessage asByteArray equals: utf8 asByteArray.
	self assert: copy parts second attachedMessage subject equals: subject.
	self assertEmpty: (copy faults reject: [ :each | each kind = #missingField ])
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
EmailPartTest >> testNewLineThatIsTwoBoundaries [
	"The boundary of the outer multipart starts with the one of the inner multipart, so one line can end both."

	| message copy |
	message := self read: 'Content-Type: multipart/mixed; boundary="b--x"

--b--x
Content-Type: multipart/mixed; boundary=b

--b

Hello
--b--
--b--x

Last
--b--x--
'.
	message parts first parts first text: 'one
--b--x
two'.
	copy := EmailMessage fromBytes: message asByteArray.
	self assert: copy parts size equals: 2.
	self assert: copy parts first parts size equals: 1.
	self assert: copy parts first parts first text lines equals: #( 'one' '--b--x' 'two' ).
	self assert: copy parts second text equals: 'Last'
]

{ #category : 'tests' }
EmailPartTest >> testNewPartThatHasTheBoundary [

	| message copy field |
	message := self read: 'Content-Type: multipart/mixed; boundary=b

--b

Hello
--b--
'.
	message addPart: (self read: 'Content-Type: multipart/mixed; boundary=b

--b

Other
--b--
').
	copy := EmailMessage fromBytes: message asByteArray.
	self assertEmpty: (copy faults reject: [ :each | each kind = #missingField ]).
	self assert: copy parts size equals: 2.
	self assert: copy parts second parts first text equals: 'Other'.
	"The name of a field can look like a boundary too."
	message := self read: 'Content-Type: multipart/mixed; boundary="b:"

--b:

Hello
--b:--
'.
	field := EmailField name: '--b' text: 'x'.
	message parts first header add: field.
	copy := EmailMessage fromBytes: message asByteArray.
	self assert: copy parts size equals: 1.
	self assert: copy parts first text equals: 'Hello'
]

{ #category : 'tests' }
EmailPartTest >> testNewTextThatHasTheBoundary [
	"The message gets another boundary, else the text ends at the wrong line."

	| text message copy |
	text := 'Content-Type: multipart/mixed; boundary=a

--a
Content-Type: multipart/mixed; boundary=b

--b

Hello
--b--
--a

Last
--a--
'.
	#( 'one
--b--
two' 'one
--a--
two' '--a
two
--b' ) do: [ :new |
			message := self read: text.
			message parts first parts first text: new.
			copy := EmailMessage fromBytes: message asByteArray.
			self assertEmpty: (copy faults reject: [ :each | each kind = #missingField ]).
			self assert: copy parts size equals: 2.
			self assert: copy parts first parts first text lines equals: new lines.
			self assert: copy parts second text equals: 'Last' ].
	"No other text changes a boundary: `--` starts a signature too."
	message := self read: text.
	message parts first parts first text: 'one
-- 
two --a'.
	copy := EmailMessage fromBytes: message asByteArray.
	self assert: copy body boundary equals: 'a'.
	self assert: copy parts first body boundary equals: 'b'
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
EmailPartTest >> testStructureFaultsDecodeNothing [

	| text message body |
	text := 'Content-Type: multipart/mixed; boundary=b

--b
Content-Type: text/html

<p>Hi</p>
--b
Content-Type: message/global
Content-Transfer-Encoding: base64

{1}
--b--
' format: { 'no field here' asByteArray base64Encoded }.
	message := self read: text.
	body := message parts second body.
	message structureFaults.
	message htmlWithPictures.
	self assert: (body instVarNamed: 'message') isNil.
	message faults do: [ :each | self deny: each kind equals: #encodedStructure ].
	self assert: (message faults anySatisfy: [ :each | each part = message parts second attachedMessage ])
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
