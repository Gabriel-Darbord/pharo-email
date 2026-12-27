Class {
	#name : 'EmailReaderTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailReaderTest >> testAttachedMessage [

	| message attached |
	message := self read: 'Content-Type: multipart/digest; boundary=b1

--b1

Subject: inner
Content-Type: multipart/mixed; boundary=b2

--b2

One
--b2--
--b1--
'.
	self assert: message parts first contentType equals: 'message/rfc822'.
	attached := message parts first attachedMessage.
	self assert: attached subject equals: 'inner'.
	self assert: attached parts first text equals: 'One'.
	self assert: attached parts first message identicalTo: attached
]

{ #category : 'tests' }
EmailReaderTest >> testAttachmentIsNotReadBeforeItIsAsked [
	"The parser goes through the lines in blocks. After that, only what is asked for is read."

	| source message start |
	message := EmailMessage compose: [ :mail |
			           mail
				           subject: 'Seven';
				           text: 'Look';
				           attach: (ByteArray new: 300000 withAll: 7) name: 'seven.bin' type: 'application/octet-stream' ].
	source := EmailRecordingSource on: message asByteArray.
	message := EmailReader new readSource: source.
	source forget.
	self assert: message subject equals: 'Seven'.
	self assert: message textToShow trimRight equals: 'Look'.
	self assert: message attachments first fileName equals: 'seven.bin'.
	start := message attachments first segment start.
	source reads do: [ :each | self assert: each last < (start + 1000) ].
	message attachments first writeContentOn: EmailNullStream new.
	self assert: source longestRead <= EmailSource blockSize.
	self assert: (source hasRead: start + 300000)
]

{ #category : 'tests' }
EmailReaderTest >> testBoundaryInsideALineIsText [

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b1

--b1

One --b1
 --b1
x--b1--
--b1--
'.
	self assert: message parts size equals: 1.
	self assert: message parts first text lines equals: #( 'One --b1' ' --b1' 'x--b1--' )
]

{ #category : 'tests' }
EmailReaderTest >> testBoundaryRightAfterTheHeader [
	"The empty line is missing, and the line that starts the body is the first delimiter."

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b
--b
Content-Type: multipart/alternative; boundary=c
--c
Content-Type: text/plain

One
--c
Content-Type: text/html

<p>Two</p>
--c--
--b
Content-Type: message/rfc822

Content-Type: multipart/mixed; boundary=d
--d

Three
--d--
--b--
'.
	self assert: (message allParts collect: [ :each | each path -> each contentType ]) equals: {
			('' -> 'multipart/mixed').
			('1' -> 'multipart/alternative').
			('1.1' -> 'text/plain').
			('1.2' -> 'text/html').
			('2' -> 'message/rfc822').
			('2.1' -> 'multipart/mixed').
			('2.1.1' -> 'text/plain') }.
	self assert: message textToShow equals: 'One'.
	self assert: message parts second attachedMessage parts first text equals: 'Three'.
	self assert: (message structureFaults collect: [ :each | each kind -> each line ]) equals: {
			(#missingBlankLine -> 2).
			(#missingBlankLine -> 4).
			(#missingBlankLine -> 17) }.
	message parts first parts first text: 'New'.
	self assert: (EmailMessage fromBytes: message asByteArray) allParts size equals: 7
]

{ #category : 'tests' }
EmailReaderTest >> testBoundaryWithTheSameStart [

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b

--b
Content-Type: multipart/alternative; boundary=bb

--bb

One
--bb

Two
--bb--
--b

Three
--b--
'.
	self assert: (message allParts collect: [ :each | each path ] as: Array) equals: #( '' '1' '1.1' '1.2' '2' ).
	self assert: message parts second text equals: 'Three'
]

{ #category : 'tests' }
EmailReaderTest >> testEmptyMessages [

	{
		''.
		String crlf.
		' '.
		':'.
		'x'.
		'From '.
		(String with: Character null) } do: [ :each |
			| message |
			message := EmailMessage fromString: each.
			self assert: message asByteArray equals: each asByteArray.
			self assert: message faults isArray ]
]

{ #category : 'tests' }
EmailReaderTest >> testFoldedField [

	| message |
	message := self read: 'Subject: one
 two
	three
To : ana@example.org

Body'.
	self assert: message subject equals: 'one two	three'.
	self assert: message to first address equals: 'ana@example.org'
]

{ #category : 'tests' }
EmailReaderTest >> testHeaderAndBody [

	| message |
	message := self read: 'Subject: Hello
To: ana@example.org

First line.

Last line.
'.
	self assert: (message header fields collect: [ :each | each name ] as: Array) equals: #( 'Subject' 'To' ).
	self assert: message contentType equals: 'text/plain'.
	self assert: message text lines equals: #( 'First line.' '' 'Last line.' ).
	self deny: message isMultipart
]

{ #category : 'tests' }
EmailReaderTest >> testHeaderWithoutBody [

	| message |
	message := EmailMessage fromString: 'Subject: only'.
	self assert: message subject equals: 'only'.
	self assertEmpty: message content
]

{ #category : 'tests' }
EmailReaderTest >> testInnerMultipartWithoutEnd [

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b1

--b1
Content-Type: multipart/mixed; boundary=b2

--b2

One
--b1

Two
--b1--
'.
	self assert: (message allParts collect: [ :each | each path ] as: Array) equals: #( '' '1' '1.1' '2' ).
	self assert: message parts second text equals: 'Two'
]

{ #category : 'tests' }
EmailReaderTest >> testNumberOfTestMessages [

	self assert: EmailTestFiles mime4jMessages size equals: 80.
	self assert: EmailTestFiles pythonMessages size equals: 48
]

{ #category : 'tests' }
EmailReaderTest >> testPartWithoutHeader [
	"The empty line before the text belongs to the part. Without it, the first line would be a field."

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b1

--b1

Note: this is text
--b1--
'.
	self assertEmpty: message parts first header fields.
	self assert: message parts first text equals: 'Note: this is text'
]

{ #category : 'tests' }
EmailReaderTest >> testParts [

	| message |
	message := self read: self twoParts.
	self assert: (message parts collect: [ :each | each contentType ] as: Array) equals: #( 'text/plain' 'text/html' ).
	self assert: (message parts collect: [ :each | each text ] as: Array) equals: {
			'One'.
			(self crlf: '<p>Two</p>|') }.
	self assert: message body preamble bytes asString equals: 'Before'.
	self assert: message body epilogue bytes asString trimBoth equals: 'After'.
	self assert: (message parts collect: [ :each | each path ] as: Array) equals: #( '1' '2' )
]

{ #category : 'tests' }
EmailReaderTest >> testSameBytes [
	"A message that is not changed is written with the same bytes, wherever its bytes come from."

	EmailTestFiles mime4jMessages , EmailTestFiles pythonMessages do: [ :file |
			| bytes |
			bytes := EmailTestFiles bytesOf: file.
			self assert: (EmailMessage fromBytes: bytes) asByteArray = bytes description: file basename.
			self assert: (EmailMessage fromFile: file) asByteArray = bytes description: file basename ]
]

{ #category : 'tests' }
EmailReaderTest >> testSavingReadsBlocks [

	| source message output |
	source := EmailRecordingSource on: (String streamContents: [ :stream |
				           stream
					           << 'Subject: long';
					           crlf;
					           crlf.
				           5000 timesRepeat: [
						           stream
							           next: 70 put: $x;
							           crlf ] ]) asByteArray.
	message := EmailReader new readSource: source.
	source forget.
	output := EmailNullStream new.
	message writeOn: output.
	self assert: output size equals: source size.
	self assert: source longestRead <= EmailSource blockSize
]

{ #category : 'tests' }
EmailReaderTest >> testSkipMalformedHeaderLines [

	| source |
	source := EmailSource bytes: ('Subject: x
not a field
To: ana@example.org

Body' withLineEndings: String crlf) asByteArray.
	self assertEmpty: (EmailReader new readSource: source) to.
	self
		assert: (EmailReader new
				 skipMalformedHeaderLines;
				 readSource: source) to size
		equals: 1
]

{ #category : 'tests' }
EmailReaderTest >> testSpacesAfterABoundary [

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b1

--b1 	

One
--b1--  
'.
	self assert: message parts first text equals: 'One'.
	self assertEmpty: message structureFaults
]

{ #category : 'tests' }
EmailReaderTest >> twoParts [

	^ 'From: ana@example.org
Content-Type: multipart/mixed; boundary=b1

Before
--b1

One
--b1
Content-Type: text/html

<p>Two</p>

--b1--
After
'
]
