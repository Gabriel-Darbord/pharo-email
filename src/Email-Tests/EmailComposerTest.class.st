Class {
	#name : 'EmailComposerTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailComposerTest >> readAgain: aMessage [

	^ EmailMessage fromBytes: aMessage asByteArray
]

{ #category : 'tests' }
EmailComposerTest >> structureOf: aMessage [

	^ aMessage allParts collect: [ :each | each path -> each contentType ] as: Array
]

{ #category : 'tests' }
EmailComposerTest >> testAFieldGivenAgain [
	"No field is there twice, and no recipient is lost."

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           from: 'ana@example.org';
				           to: 'Bob <bob@example.org>, Friends: cleo@example.org;';
				           to: 'dan@example.org';
				           field: 'to' put: 'eve@example.org';
				           subject: 'One';
				           subject: 'Two';
				           sender: 'ana@example.org';
				           sender: 'bob@example.org';
				           messageId: 'one@example.org';
				           field: 'Message-ID' put: '<two@example.org>';
				           field: 'Date' put: 'Fri, 21 Nov 1997 09:55:06 -0600';
				           field: 'X-Tag' put: 'a';
				           field: 'X-Tag' put: 'b';
				           text: 'Hello' ].
	self assertEmpty: message faults.
	self
		assert: (message to collect: [ :each | each address ])
		equals: #( 'bob@example.org' 'cleo@example.org' 'dan@example.org' 'eve@example.org' ).
	self assert: (message header fieldsNamed: 'To') size equals: 1.
	self assert: message subject equals: 'Two'.
	self assert: message sender address equals: 'bob@example.org'.
	self assert: message messageId equals: 'two@example.org'.
	self assert: message date year equals: 1997.
	self assert: (message header fieldsNamed: 'X-Tag') size equals: 2
]

{ #category : 'tests' }
EmailComposerTest >> testAll [

	| message |
	message := self readAgain: (EmailMessage compose: [ :mail |
				            mail
					            from: 'Zoé <zoe@example.org>';
					            to: { (EmailAddress displayName: 'Bob' localPart: 'bob' domain: 'example.org') };
					            subject: 'Une été à la plage';
					            text: 'Voilà';
					            html: '<p>Voilà <img src="cid:sea@example.org"></p>';
					            picture: #[ 1 2 3 ] type: 'image/png' id: 'sea@example.org';
					            attach: #[ 4 5 ] name: 'données.bin' type: 'application/octet-stream' ]).
	self assertEmpty: message faults.
	self assert: (self structureOf: message) equals: {
			('' -> 'multipart/mixed').
			('1' -> 'multipart/alternative').
			('1.1' -> 'text/plain').
			('1.2' -> 'multipart/related').
			('1.2.1' -> 'text/html').
			('1.2.2' -> 'image/png').
			('2' -> 'application/octet-stream') }.
	self assert: message from first displayName equals: 'Zoé'.
	self assert: message subject equals: 'Une été à la plage'.
	self assert: message textToShow equals: 'Voilà'.
	self assert: message htmlWithPictures equals: '<p>Voilà <img src="data:image/png;base64,AQID"></p>'.
	self assert: (message attachments collect: [ :each | each fileName ] as: Array) equals: #( 'données.bin' ).
	self assert: message attachments first content equals: #[ 4 5 ]
]

{ #category : 'tests' }
EmailComposerTest >> testAnswer [

	| question answer second |
	question := EmailMessage compose: [ :mail | mail messageId: 'q@example.org' ].
	answer := EmailMessage compose: [ :mail |
			          mail
				          messageId: 'a@example.org';
				          inReplyTo: question ].
	second := EmailMessage compose: [ :mail | mail inReplyTo: answer ].
	self assert: second inReplyTo asArray equals: #( 'a@example.org' ).
	self assert: second references asArray equals: #( 'q@example.org' 'a@example.org' )
]

{ #category : 'tests' }
EmailComposerTest >> testAnswerToABrokenMessage [
	"An identifier that is against the rules cannot be in a new message. The others keep the answer in the conversation."

	#( 'missing' 'a@dept..example.org' 'a@b@example.org' ) , { ((String new: 2000 withAll: $m) , '@example.org') } do: [ :each |
			| question answer |
			question := EmailMessage fromString:
				            (self crlf: 'Message-ID: <' , each , '>|References: <one@example.org> <two@dept..example.org>||').
			answer := EmailMessage compose: [ :mail |
					          mail
						          from: 'bob@example.org';
						          inReplyTo: question ].
			self assertEmpty: answer inReplyTo.
			self assert: answer references equals: #( 'one@example.org' ).
			self assertEmpty: (self readAgain: answer) faults ]
]

{ #category : 'tests' }
EmailComposerTest >> testAnswerToAnotherMessage [
	"The last message counts, also when it has no identifier."

	| first answer |
	first := EmailMessage compose: [ :mail | mail messageId: 'one@example.org' ].
	answer := EmailMessage compose: [ :mail |
			          mail
				          inReplyTo: first;
				          inReplyTo: (EmailMessage fromString: 'Subject: x') ].
	self deny: (answer header includes: 'In-Reply-To').
	self deny: (answer header includes: 'References')
]

{ #category : 'tests' }
EmailComposerTest >> testDates [
	"RFC 5322, 3.3."

	| message |
	#( 1899 10000 ) do: [ :year |
		self should: [ EmailMessage compose: [ :mail | mail date: (DateAndTime year: year month: 1 day: 1) ] ] raise: EmailInvalidValue ].
	#( 'Fri, 21 Nov 1997 09:55:06 +0060' 'Mon, 21 Nov 1997 09:55:06 +0000' 'Tue, 21 Nov 1899 09:55:06 +0000'
	   'soon' ) do: [ :each |
		self should: [ EmailMessage compose: [ :mail | mail field: 'Date' put: each ] ] raise: EmailInvalidValue ].
	message := EmailMessage compose: [ :mail | mail field: 'Date' put: '21 Nov 97 09:55 GMT' ].
	self assert: (message header at: 'Date') equals: 'Fri, 21 Nov 1997 09:55:00 +0000'
]

{ #category : 'tests' }
EmailComposerTest >> testFileIsReadWhenTheMessageIsWritten [

	| file message |
	file := FileSystem memory root / 'note.txt'.
	file writeStreamDo: [ :stream | stream << 'A note' ].
	message := EmailMessage compose: [ :mail | mail attach: file ].
	self assert: message attachments first fileName equals: 'note.txt'.
	self assert: message attachments first contentType equals: 'text/plain'.
	self assert: (self readAgain: message) attachments first content equals: 'A note' asByteArray
]

{ #category : 'tests' }
EmailComposerTest >> testIdentifiersAreDifferent [

	| first second |
	first := EmailMessage compose: [ :mail | mail from: 'ana@example.org' ].
	second := EmailMessage compose: [ :mail | mail from: 'ana@example.org' ].
	self deny: first messageId equals: second messageId.
	self assert: (first messageId endsWith: '@example.org')
]

{ #category : 'tests' }
EmailComposerTest >> testInvalidIdentifiers [

	self should: [ EmailMessage compose: [ :mail | mail messageId: 'missing' ] ] raise: EmailInvalidValue.
	self
		should: [ EmailMessage compose: [ :mail | mail messageId: (String new: 1000 withAll: $m) , '@example.org' ] ]
		raise: EmailInvalidValue.
	self should: [ EmailMessage compose: [ :mail | mail picture: #[ 1 ] type: 'image/png' id: 'missing' ] ] raise: EmailInvalidValue.
	#( '' '<a@example.org> <b@example.org>' '<a@dept..example.org>' '<a@b@example.org>' 'a@example.org' ) do: [ :each |
			self should: [ EmailMessage compose: [ :mail | mail field: 'Message-ID' put: each ] ] raise: EmailInvalidValue.
			self should: [ EmailMessage new header at: 'Message-ID' put: each ] raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailComposerTest >> testLineBreaksCannotAddAField [

	| attack message |
	attack := self crlf: 'x|X-Evil: yes||evil'.
	message := self readAgain: (EmailMessage compose: [ :mail |
				            mail
					            from: (EmailAddress displayName: attack localPart: 'ana' domain: 'example.org');
					            subject: attack;
					            field: 'X-Other' put: attack;
					            attach: #[ 1 ] name: attack type: 'application/octet-stream' ]).
	message allPartsDo: [ :each | self deny: (each header includes: 'X-Evil') ].
	self assert: message attachments size equals: 1.
	self should: [ EmailMessage compose: [ :mail | mail messageId: attack ] ] raise: EmailInvalidValue.
	self should: [ EmailMessage compose: [ :mail | mail attach: #[ 1 ] name: 'a' type: attack ] ] raise: EmailInvalidValue.
	self should: [ EmailMessage compose: [ :mail | mail field: attack put: 'x' ] ] raise: EmailInvalidValue
]

{ #category : 'tests' }
EmailComposerTest >> testLinesAreShort [

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           from: 'ana@example.org';
				           to: (', ' join: ((1 to: 50) collect: [ :each | 'person{1}@example.org' format: { each } ]));
				           subject: (' ' join: ((1 to: 100) collect: [ :each | 'wordé' ]));
				           text: (String new: 5000 withAll: $x);
				           attach: (ByteArray new: 1000) name: (String new: 200 withAll: $y) type: 'application/octet-stream' ].
	message asByteArray asString lines do: [ :each | self assert: each size <= 78 ].
	self assert: (self readAgain: message) textToShow size equals: 5000
]

{ #category : 'tests' }
EmailComposerTest >> testNoAddress [
	"A field without an address is not written."

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           from: 'ana@example.org';
				           to: #(  );
				           cc: '' ].
	self deny: (message header includes: 'To').
	self deny: (message header includes: 'Cc').
	self assertEmpty: message faults
]

{ #category : 'tests' }
EmailComposerTest >> testPictureWithoutPageIsAnAttachment [

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           text: 'Look';
				           picture: #[ 1 ] type: 'image/png' id: 'a@example.org' ].
	self assert: (self structureOf: message) equals: {
			('' -> 'multipart/mixed').
			('1' -> 'text/plain').
			('2' -> 'image/png') }
]

{ #category : 'tests' }
EmailComposerTest >> testSeveralAuthors [
	"RFC 5322, 3.6.2: the field Sender must be there, and has one address."

	| message |
	message := self readAgain: (EmailMessage compose: [ :mail | mail from: 'ana@example.org, Bob <bob@example.org>' ]).
	self assert: (message header at: 'Sender') equals: 'ana@example.org'.
	self assertEmpty: message faults.
	message := EmailMessage compose: [ :mail |
			           mail
				           sender: 'cleo@example.org';
				           from: 'ana@example.org';
				           from: 'bob@example.org' ].
	self assert: (message header at: 'Sender') equals: 'cleo@example.org'.
	message := EmailMessage compose: [ :mail | mail from: 'ana@example.org' ].
	self deny: (message header includes: 'Sender').
	{
		'ana@example.org, bob@example.org'.
		''.
		#(  ) } do: [ :each | self should: [ EmailMessage compose: [ :mail | mail sender: each ] ] raise: EmailInvalidValue ].
	self
		should: [ EmailMessage compose: [ :mail | mail field: 'Sender' put: 'ana@example.org, bob@example.org' ] ]
		raise: EmailInvalidValue
]

{ #category : 'tests' }
EmailComposerTest >> testText [

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           from: 'Ana <ana@example.org>';
				           to: 'bob@example.org';
				           subject: 'Hello';
				           date: (DateAndTime
						            year: 2026
						            month: 12
						            day: 25
						            hour: 10
						            minute: 30
						            second: 0
						            offset: 1 hour);
				           messageId: 'one@example.org';
				           text: 'Hello Bob' ].
	self assert: message asByteArray asString equals: ('Date: Fri, 25 Dec 2026 10:30:00 +0100
From: Ana <ana@example.org>
To: bob@example.org
Subject: Hello
Message-ID: <one@example.org>
MIME-Version: 1.0
Content-Type: text/plain; charset=us-ascii
Content-Transfer-Encoding: 7bit

Hello Bob' withLineEndings: String crlf)
]

{ #category : 'tests' }
EmailComposerTest >> testTheContentDecidesItsType [

	#( 'Content-Type' 'content-transfer-encoding' ) do: [ :each |
		self should: [ EmailMessage compose: [ :mail | mail field: each put: 'application/pdf' ] ] raise: EmailInvalidValue ]
]
