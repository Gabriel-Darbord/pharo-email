Class {
	#name : 'EmailNetworkTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailNetworkTest >> message [

	^ EmailMessage compose: [ :mail |
		  mail
			  from: 'Ana <ana@example.org>';
			  to: 'Bob <bob@example.org>, Friends: carl@example.org;';
			  cc: 'bob@example.org';
			  bcc: 'secret@example.org';
			  subject: 'Café';
			  text: (self crlf: 'First|.|.dot|Last') ]
]

{ #category : 'tests' }
EmailNetworkTest >> testAddressesThatAreNotAsciiCannotBeSent [
	"The one in Bcc is not in the text that is sent."

	| client |
	client := EmailRecordingClient new.
	#( 'zoé@example.com' 'zoe@bücher.example' ) do: [ :each |
			| message |
			message := EmailMessage compose: [ :mail |
					           mail
						           from: 'ana@example.org';
						           bcc: each;
						           text: 'Hello' ].
			self should: [ message sendWith: client ] raise: EmailInvalidValue ].
	self assertEmpty: client lines
]

{ #category : 'tests' }
EmailNetworkTest >> testAsMailMessage [

	| message mail |
	message := EmailMessage compose: [ :composer |
			           composer
				           from: 'ana@example.org';
				           subject: 'Hello';
				           text: 'Text' ].
	mail := message asMailMessage.
	self assert: mail subject equals: 'Hello'.
	self assert: mail from equals: 'ana@example.org'.
	self assert: mail bodyText trimBoth equals: 'Text'
]

{ #category : 'tests' }
EmailNetworkTest >> testBccStaysInTheMessage [

	| message |
	message := self message.
	message sendWith: EmailRecordingClient new.
	self assert: message bcc size equals: 1
]

{ #category : 'tests' }
EmailNetworkTest >> testFromMailMessage [

	| mail message |
	mail := MailMessage empty
		        setField: 'from' toString: 'ana@example.org';
		        setField: 'to' toString: 'bob@example.org';
		        setField: 'subject' toString: 'Hello';
		        yourself.
	mail body: (MIMEDocument contentType: 'text/plain' content: 'Text').
	message := EmailMessage fromMailMessage: mail.
	self assert: message subject equals: 'Hello'.
	self assert: message to first address equals: 'bob@example.org'.
	self assert: message textToShow trimBoth equals: 'Text'
]

{ #category : 'tests' }
EmailNetworkTest >> testNoClassOfPharoIsExtended [

	#( 'Email' 'Email-Network' 'Email-Inspector' 'Email-DKIM' 'Email-Checks' ) do: [ :each |
		self assertEmpty:
			(each asPackage extensionMethods reject: [ :method | method methodClass instanceSide name beginsWith: 'Email' ]) ]
]

{ #category : 'tests' }
EmailNetworkTest >> testSend [

	| client start received |
	client := EmailRecordingClient new.
	self message sendWith: client.
	start := client lines indexOf: 'DATA'.
	self
		assert: (client lines first: start - 1) asArray
		equals:
		#( 'MAIL FROM: <ana@example.org>' 'RCPT TO: <bob@example.org>' 'RCPT TO: <carl@example.org>' 'RCPT TO: <secret@example.org>' ).
	self assert: client lines last equals: '.'.
	received := EmailMessage fromString: (String streamContents: [ :stream |
				             (client lines copyFrom: start + 1 to: client lines size - 1) do: [ :line |
						             self deny: line equals: '.'.
						             stream
							             nextPutAll: ((line beginsWith: '.')
									              ifTrue: [ line allButFirst ]
									              ifFalse: [ line ]);
							             crlf ] ]).
	self assert: received subject equals: 'Café'.
	self assert: received textToShow lines equals: #( 'First' '.' '.dot' 'Last' ).
	self deny: (received header includes: 'Bcc')
]

{ #category : 'tests' }
EmailNetworkTest >> testWhatCannotBeSent [

	| client |
	client := EmailRecordingClient new.
	{
		(EmailMessage compose: [ :mail | mail to: 'bob@example.org' ]).
		(EmailMessage compose: [ :mail | mail from: 'ana@example.org' ]).
		(EmailMessage fromString: (self crlf: 'From: ana@example.org|To: Zoé <bob@example.org>||')) }
		do: [ :each | self should: [ each sendWith: client ] raise: EmailInvalidValue ].
	self assertEmpty: client lines
]
