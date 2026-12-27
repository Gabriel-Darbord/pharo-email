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
		html: '<p>See the drawing: <img src=""cid:plan@example.org""></p>';
		picture: #[ 137 80 78 71 ] type: 'image/png' id: 'plan@example.org';
		attach: 'one,two' utf8Encoded name: 'numbers.csv' type: 'text/csv' ].
message contentType. ""'multipart/mixed'""
message attachments size. ""1""
```

I choose the structure: a page and its pictures are `multipart/related`, a text and a page are `multipart/alternative`, and attachments make a `multipart/mixed` around the rest. Without #date: and #messageId:, I take the time and a new identifier. When there are several authors and no #sender:, the first author is the sender.

A message can be sent to me again. The addresses of #to:, #cc:, #bcc:, #from: and #replyTo: are added to those that I have, so no recipient is lost. For the other fields that a message can have once, and for the text and the page, the last one counts.
"
Class {
	#name : 'EmailComposer',
	#superclass : 'Object',
	#instVars : [
		'fields',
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

{ #category : 'private' }
EmailComposer >> addressesIn: anObject [
	"A collection, whatever the program gave."

	^ (anObject isCollection and: [ anObject isString not ])
		  ifTrue: [ anObject asArray ]
		  ifFalse: [ { anObject } ]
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
	"The year is from 1900 on: RFC 5322, 3.3."

	self putField: (EmailField name: 'Date' text: (EmailDateParser textOf: aDateAndTime))
]

{ #category : 'private' }
EmailComposer >> field: aName addresses: anObject [
	"The addresses are added to those that the field has. A field without an address is not written."

	| old field |
	old := (self fieldNamed: aName) ifNil: [ #(  ) ] ifNotNil: [ :found | found addressEntries ].
	field := EmailField name: aName addresses: old , (self addressesIn: anObject).
	field addressEntries ifNotEmpty: [ self putField: field ]
]

{ #category : 'accessing' }
EmailComposer >> field: aName put: aString [
	"Any other field. The type and the encoding of the content come from the content."

	(#( 'content-type' 'content-transfer-encoding' ) includes: aName asLowercase) ifTrue: [
		EmailInvalidValue signal: 'The content decides about this field: ' , aName printString ].
	(self isListOfAddresses: aName) ifTrue: [ ^ self field: aName addresses: aString ].
	self putField: (EmailField name: aName text: aString)
]

{ #category : 'private' }
EmailComposer >> fieldNamed: aName [

	^ fields detect: [ :each | each isNamed: aName ] ifNone: [ nil ]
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
	"Put the new message in the conversation of aMessage, and in no other one: RFC 5322, 3.6.4. An identifier that is against the rules cannot be in a new message. Without it, the older ones still tell the conversation."

	| identifier earlier references |
	#( 'In-Reply-To' 'References' ) do: [ :each | self removeField: each ].
	identifier := aMessage messageId ifNil: [ '' ].
	(EmailIdentifierParser isWritable: identifier) ifTrue: [
		self putField: (EmailField name: 'In-Reply-To' identifiers: { identifier }) ].
	earlier := aMessage references ifEmpty: [
			           aMessage inReplyTo size = 1
				           ifTrue: [ aMessage inReplyTo ]
				           ifFalse: [ #(  ) ] ].
	references := (earlier copyWith: identifier) select: [ :each | EmailIdentifierParser isWritable: each ].
	references ifNotEmpty: [ self putField: (EmailField name: 'References' identifiers: references) ]
]

{ #category : 'initialization' }
EmailComposer >> initialize [

	super initialize.
	fields := OrderedCollection new.
	pictures := OrderedCollection new.
	attachments := OrderedCollection new
]

{ #category : 'testing' }
EmailComposer >> isListOfAddresses: aName [

	^ #( 'from' 'reply-to' 'to' 'cc' 'bcc' ) includes: aName asLowercase
]

{ #category : 'creation' }
EmailComposer >> message [
	"A new message with all that I got."

	| message |
	(self fieldNamed: 'Date') ifNil: [ self date: DateAndTime now ].
	(self fieldNamed: 'Sender') ifNil: [ self putSender ].
	message := EmailMessage new.
	self sortedFields do: [ :each | message header add: each ].
	(message header includes: 'Message-ID') ifFalse: [
		message header add: (EmailField name: 'Message-ID' identifiers: { (self newMessageIdFor: message) }) ].
	message header at: 'MIME-Version' put: '1.0'.
	self mixedPart moveContentTo: message.
	^ message
]

{ #category : 'accessing' }
EmailComposer >> messageId: aString [
	"Without angle brackets, in the form of an address: '1@example.org'. It must be new in the whole world."

	self putField: (EmailField name: 'Message-ID' identifiers: { (EmailIdentifierParser checkedIdentifier: aString) })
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

{ #category : 'private' }
EmailComposer >> putField: aField [
	"A field that can be there once replaces the one before."

	(EmailMessage new singleFields anySatisfy: [ :each | aField isNamed: each ]) ifTrue: [ self removeField: aField name ].
	fields add: aField
]

{ #category : 'private' }
EmailComposer >> putSender [
	"A message with several authors must say which one sent it: RFC 5322, 3.6.2."

	| authors |
	authors := (self fieldNamed: 'From') ifNil: [ ^ self ] ifNotNil: [ :field | field addressEntries ].
	authors size > 1 ifTrue: [ self sender: authors first ]
]

{ #category : 'private' }
EmailComposer >> removeField: aName [

	fields removeAllSuchThat: [ :each | each isNamed: aName ]
]

{ #category : 'addresses' }
EmailComposer >> replyTo: anObject [

	self field: 'Reply-To' addresses: anObject
]

{ #category : 'addresses' }
EmailComposer >> sender: anObject [
	"Who sends the message, when it is not the author, or when there are several authors. It is one address. Without it, the first of several authors is the sender."

	self putField: (EmailField name: 'Sender' addresses: (self addressesIn: anObject))
]

{ #category : 'private' }
EmailComposer >> sortedFields [
	"The usual order, which readers of the source expect."

	| order |
	order := #( 'date' 'from' 'sender' 'reply-to' 'to' 'cc' 'bcc' 'subject' 'in-reply-to' 'references' 'message-id' ).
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
