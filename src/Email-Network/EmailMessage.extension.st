Extension { #name : 'EmailMessage' }

{ #category : '*Email-Network' }
EmailMessage >> asMailMessage [
	"The message as a MailMessage of Pharo, with its field Bcc."

	^ MailMessage new fromRfc822: self asByteArray asString
]

{ #category : '*Email-Network' }
EmailMessage >> bytesToSend [
	"The message without the fields that nobody may see: RFC 5322, 3.6.3."

	| copy |
	(#( 'Bcc' 'Resent-Bcc' ) anySatisfy: [ :each | header includes: each ]) ifFalse: [ ^ self asByteArray ].
	copy := self class fromBytes: self asByteArray.
	copy header
		remove: 'Bcc';
		remove: 'Resent-Bcc'.
	^ copy asByteArray
]

{ #category : '*Email-Network' }
EmailMessage >> sendUsingServer: aString [
	"Send the message with the mail client of Pharo. aString is the name of a server, and can have a port: 'mail.example.org:25'. For a server that asks for a password, make a client and use #sendWith:."

	| client |
	client := SMTPClient openOnHostNamed: aString.
	[
		client initiateSession.
		self sendWith: client.
		client quit ] ensure: [ client close ]
]

{ #category : '*Email-Network' }
EmailMessage >> sendWith: anSMTPClient [
	"Give the message to a client that is connected, for all addresses in To, Cc and Bcc. The text that is sent has no field Bcc."

	| sender text |
	sender := self sender ifNil: [ EmailInvalidValue signal: 'The message does not say who sends it' ].
	self recipients ifEmpty: [ EmailInvalidValue signal: 'The message has no recipient' ].
	text := self bytesToSend.
	(text allSatisfy: [ :each | each < 128 ]) ifFalse: [
		EmailInvalidValue signal: 'The message is not ASCII: Pharo cannot tell the server' ].
	anSMTPClient
		mailFrom: sender checkedAddress
		to: (self recipients collect: [ :each | each checkedAddress ] as: OrderedCollection) removeDuplicates
		text: text asString
]
