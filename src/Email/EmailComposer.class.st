"
I make a new message from what a program gives to me: addresses, a subject, a text, a page, pictures and attachments. EmailMessage class>>#compose: creates me.

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'Ana <ana@example.org>';
		to: 'Bob <bob@example.com>, cleo@example.com';
		subject: 'The plan';
		text: 'See the drawing.';
		html: '<p>See the drawing: <img src=""""cid:plan@example.org""""></p>';
		picture: #[ 137 80 78 71 ] type: 'image/png' id: 'plan@example.org';
		attach: 'one,two' utf8Encoded name: 'numbers.csv' type: 'text/csv' ].
message contentType. ""'multipart/mixed'""
message attachments size. ""1""
```

I choose the structure: a page and its pictures are `multipart/related`, a text and a page are `multipart/alternative`, and attachments make a `multipart/mixed` around the rest. Without #date: and #messageId:, I take the time and a new identifier.
"
Class {
	#name : 'EmailComposer',
	#superclass : 'Object',
	#instVars : [
		'fields',
		'date',
		'messageId',
		'text',
		'html',
		'pictures',
		'attachments'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'private' }
EmailComposer >> addPicture: aPart id: anIdentifier [

	pictures add: (aPart
			 contentId: anIdentifier;
			 makeInline;
			 yourself)
]

{ #category : 'contents' }
EmailComposer >> attach: aFileReference [
	"The file is read when the message is written."

	attachments add: (EmailPart file: aFileReference)
]

{ #category : 'contents' }
EmailComposer >> attach: aByteArray name: aName type: aType [

	attachments add: ((EmailPart content: aByteArray type: aType)
			 fileName: aName;
			 yourself)
]

{ #category : 'contents' }
EmailComposer >> attachMessage: aMessage [

	attachments add: (EmailPart message: aMessage)
]

{ #category : 'addresses' }
EmailComposer >> bcc: anObject [
	"These addresses are in the field Bcc of the message. When the message is sent, they get it and nobody sees them."

	self field: 'Bcc' addresses: anObject
]

{ #category : 'addresses' }
EmailComposer >> cc: anObject [

	self field: 'Cc' addresses: anObject
]

{ #category : 'accessing' }
EmailComposer >> date: aDateAndTime [

	date := aDateAndTime
]

{ #category : 'private' }
EmailComposer >> field: aName addresses: anObject [

	fields add: (EmailField name: aName addresses: ((anObject isCollection and: [ anObject isString not ])
				  ifTrue: [ anObject ]
				  ifFalse: [ { anObject } ]))
]

{ #category : 'private' }
EmailComposer >> field: aName identifiers: aCollection [

	self field: aName put: (EmailIdentifierParser textOf: aCollection)
]

{ #category : 'accessing' }
EmailComposer >> field: aName put: aString [
	"Any other field."

	fields add: (EmailField name: aName text: aString)
]

{ #category : 'addresses' }
EmailComposer >> from: anObject [
	"The addresses can be a string such as 'Ana <ana@example.org>, bob@example.org', an EmailAddress, or a collection of them. The same is true for the other fields with addresses."

	self field: 'From' addresses: anObject
]

{ #category : 'contents' }
EmailComposer >> html: aString [

	html := aString
]

{ #category : 'accessing' }
EmailComposer >> inReplyTo: aMessage [
	"Put the new message in the conversation of aMessage: RFC 5322, 3.6.4."

	| references |
	aMessage messageId ifNil: [ ^ self ].
	references := aMessage references ifEmpty: [
			              aMessage inReplyTo size = 1
				              ifTrue: [ aMessage inReplyTo ]
				              ifFalse: [ #(  ) ] ].
	self field: 'In-Reply-To' identifiers: { aMessage messageId }.
	self field: 'References' identifiers: (references copyWith: aMessage messageId)
]

{ #category : 'initialization' }
EmailComposer >> initialize [

	super initialize.
	fields := OrderedCollection new.
	pictures := OrderedCollection new.
	attachments := OrderedCollection new
]

{ #category : 'creation' }
EmailComposer >> message [
	"A new message with all that I got."

	| message |
	message := EmailMessage new.
	message header add: (EmailField name: 'Date' text: (EmailDateParser textOf: (date ifNil: [ DateAndTime now ]))).
	self sortedFields do: [ :each | message header add: each ].
	message header
		at: 'Message-ID' put: (EmailIdentifierParser textOf: { (messageId ifNil: [ self newMessageIdFor: message ]) });
		at: 'MIME-Version' put: '1.0'.
	self mixedPart moveContentTo: message.
	^ message
]

{ #category : 'accessing' }
EmailComposer >> messageId: aString [
	"Without angle brackets. It must be new in the whole world."

	messageId := aString
]

{ #category : 'private' }
EmailComposer >> mixedPart [
	"Without a page, pictures are attachments."

	| all |
	all := html ifNil: [ pictures , attachments ] ifNotNil: [ attachments ].
	all ifEmpty: [ ^ self textPart ].
	^ EmailPart multipart: 'mixed' parts: { self textPart } , all
]

{ #category : 'private' }
EmailComposer >> newMessageIdFor: aMessage [

	| domain |
	domain := aMessage sender ifNil: [ 'localhost' ] ifNotNil: [ :address | address domain ].
	^ String streamContents: [ :stream | stream << UUID new asString << '@' << domain ]
]

{ #category : 'private' }
EmailComposer >> pagePart [

	| page related |
	page := EmailPart html: html.
	pictures ifEmpty: [ ^ page ].
	related := EmailPart multipart: 'related' parts: { page } , pictures.
	related header at: 'Content-Type' putValue: related contentType parameters: (related contentTypeValue parameters
			 at: 'type' put: 'text/html';
			 yourself).
	^ related
]

{ #category : 'contents' }
EmailComposer >> picture: aFileReference id: anIdentifier [
	"A picture for the page, which shows it with the address cid:anIdentifier."

	self addPicture: (EmailPart file: aFileReference) id: anIdentifier
]

{ #category : 'contents' }
EmailComposer >> picture: aByteArray type: aString id: anIdentifier [
	"A picture for the page, which shows it with the address cid:anIdentifier."

	self addPicture: (EmailPart content: aByteArray type: aString) id: anIdentifier
]

{ #category : 'addresses' }
EmailComposer >> replyTo: anObject [

	self field: 'Reply-To' addresses: anObject
]

{ #category : 'addresses' }
EmailComposer >> sender: anObject [
	"Who sends the message, when it is not the author, or when there are several authors."

	self field: 'Sender' addresses: anObject
]

{ #category : 'private' }
EmailComposer >> sortedFields [
	"The usual order, which readers of the source expect."

	| order |
	order := #( 'from' 'sender' 'reply-to' 'to' 'cc' 'bcc' 'subject' 'in-reply-to' 'references' ).
	^ (order flatCollect: [ :name | fields select: [ :each | each isNamed: name ] ])
	  , (fields reject: [ :each | order includes: each name asLowercase ])
]

{ #category : 'accessing' }
EmailComposer >> subject: aString [

	self field: 'Subject' put: aString
]

{ #category : 'contents' }
EmailComposer >> text: aString [

	text := aString
]

{ #category : 'private' }
EmailComposer >> textPart [
	"A message without anything has an empty text."

	html ifNil: [ ^ EmailPart text: (text ifNil: [ '' ]) ].
	text ifNil: [ ^ self pagePart ].
	^ EmailPart multipart: 'alternative' parts: {
			  (EmailPart text: text).
			  self pagePart }
]

{ #category : 'addresses' }
EmailComposer >> to: anObject [

	self field: 'To' addresses: anObject
]
