"
I read damaged messages and ask them everything. There must be no error, no endless loop, and the same bytes when the message is written again.
"
Class {
	#name : 'EmailDamagedMessageTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Random',
	#package : 'Email-Tests',
	#tag : 'Random'
}

{ #category : 'support' }
EmailDamagedMessageTest >> askEverythingOf: aMessage [
	"What a program can ask, whatever the message is. Answer the faults."

	aMessage allParts do: [ :each |
		each safeFileName.
		each children ifEmpty: [
			each content.
			each text ].
		each header fields do: [ :field |
			field
				text;
				addresses;
				date;
				identifiers;
				parameterizedValue ] ].
	aMessage
		textToShow;
		htmlWithPictures;
		attachments;
		recipients;
		references.
	aMessage signatures do: [ :each | each problem ].
	EmailDescriber new describe: aMessage.
	^ aMessage faults
]

{ #category : 'support' }
EmailDamagedMessageTest >> check: aNumber samples: aCollection seed: anInteger [
	"Each message has some seconds. The number and the seed in the error give the same message again."

	| damager |
	damager := EmailDamager seed: anInteger samples: aCollection.
	1 to: aNumber do: [ :index |
		| bytes |
		bytes := damager next.
		[ [ self checkBytes: bytes ] valueWithin: 5 seconds onTimeout: [ self error: 'It takes too long' ] ]
			on: Error
			do: [ :error |
				self fail: ('Message {1} of the seed {2}: {3}' format: {
						 index.
						 anInteger.
						 error description }) ] ]
]

{ #category : 'support' }
EmailDamagedMessageTest >> checkBytes: aByteArray [

	| message |
	message := EmailMessage fromBytes: aByteArray.
	self askEverythingOf: message.
	self assert: message asByteArray equals: aByteArray.
	^ message
]

{ #category : 'support' }
EmailDamagedMessageTest >> checkLongField: aByteArray [

	| message |
	message := self checkBytes: 'Subject: ' asByteArray , aByteArray , (self crlf: '|From: ana@example.org||Hello') asByteArray.
	self assert: message subject size > 9000000.
	self assert: message from first address equals: 'ana@example.org'.
	self assert: message text equals: 'Hello'
]

{ #category : 'accessing' }
EmailDamagedMessageTest >> defaultTimeLimit [
	"There is much to read, and the computers of CI are slow."

	^ 2 minutes
]

{ #category : 'support' }
EmailDamagedMessageTest >> repeat: aString times: aNumber end: anotherString [
	"The bytes of aString, with its number in place of {1} each time, and then those of the end. | is a line end."

	| pieces |
	pieces := (self crlf: aString) splitOn: '{1}'.
	^ (String streamContents: [ :stream |
		   1 to: aNumber do: [ :index | pieces do: [ :each | stream << each ] separatedBy: [ stream print: index ] ].
		   stream << (self crlf: anotherString) ]) asByteArray
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testDamagedRandomMessages [

	| writer |
	writer := EmailRandomWriter seed: 112.
	self check: 2500 samples: ((1 to: 200) collect: [ :each | writer next key asByteArray ]) seed: 113
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testDamagedTestMessages [

	| files |
	files := EmailTestFiles mime4jMessages , EmailTestFiles pythonMessages.
	self check: 2500 samples: (files collect: [ :each | EmailTestFiles bytesOf: each ]) seed: 112
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testEncodedMessagesNestedVeryDeep [
	"Each decoded message is a copy of all that is inside, so only the first ones are decoded."

	| depth start message kinds bytes part |
	depth := 10000.
	start := 'Content-Type: message/rfc822
Content-Transfer-Encoding: quoted-printable

' withLineEndings: String crlf.
	bytes := self repeat: start times: depth end: 'Subject: leaf'.
	message := EmailMessage fromBytes: bytes.
	kinds := message faults collect: [ :each | each kind ].
	self assert: (kinds occurrencesOf: #tooManyEncodedMessages) equals: 1.
	part := message.
	EmailReader encodedDepthLimit timesRepeat: [ part := part attachedMessage ].
	self assert: part attachedMessage isNil.
	"The content is there for a program that wants to go on."
	self assert: part content size equals: bytes size - ((EmailReader encodedDepthLimit + 1) * start size).
	self assert: (EmailMessage fromBytes: part content) attachedMessage isNotNil.
	self assert: message asByteArray equals: bytes
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testFieldOfTenMegabytesInManyLines [

	self checkLongField: (self repeat: ' this is number {1} of the many words of a header|' times: 200000 end: ' the end')
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testFieldOfTenMegabytesInOneLine [

	self checkLongField: (ByteArray new: 10000000 withAll: $a asInteger)
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testManyFields [

	| message |
	message := self checkBytes: (self repeat: 'X-Field-{1}: The value of a field|' times: 300000 end: '|Hello').
	self assert: message header fields size equals: 300000.
	self assert: message text equals: 'Hello'
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testMessagesNestedVeryDeep [

	| message |
	message := self checkBytes: (self repeat: 'Content-Type: message/rfc822||' times: 10000 end: 'Subject: Deep||Text').
	10000 timesRepeat: [ message := message attachedMessage ].
	self assert: message subject equals: 'Deep'.
	self assert: message text equals: 'Text'
]

{ #category : 'tests' }
EmailDamagedMessageTest >> testPartsNestedVeryDeep [

	| message |
	message := self checkBytes: (self repeat: 'Content-Type: multipart/mixed; boundary=b{1}||--b{1}|' times: 10000 end: '|Deep').
	self assert: message allParts size equals: 10001.
	self assert: message textToShow equals: 'Deep'.
	self assert: (message faults count: [ :each | each kind = #unclosedMultipart ]) equals: 10000
]
