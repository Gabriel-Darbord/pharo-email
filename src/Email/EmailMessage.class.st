"
I am an email message. Read one from bytes or from a file:

```smalltalk
| message |
message := EmailMessage fromString: 'From: Ana <ana@example.org>
Subject: =?utf-8?Q?Caf=C3=A9?=
Date: Fri, 21 Nov 1997 09:55:06 -0600

See you there.'.
message subject. ""'Café'""
message from first displayName. ""'Ana'""
message textToShow. ""'See you there.'""
message faults. ""#()""
```

Write a new one with #compose:. EmailComposer has the messages that its block can use:

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'Ana <ana@example.org>';
		to: 'bob@example.com';
		subject: 'Café';
		text: 'See you there.' ].
message asByteArray
```

Reading never fails. What is wrong in a message is in its #faults.
"
Class {
	#name : 'EmailMessage',
	#superclass : 'EmailPart',
	#instVars : [
		'lineEnd'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailMessage class >> compose: aBlock [
	"A new message. aBlock gets an EmailComposer."

	| composer |
	composer := EmailComposer new.
	aBlock value: composer.
	^ composer message
]

{ #category : 'instance creation' }
EmailMessage class >> fromBytes: aByteArray [

	^ EmailReader new readSource: (EmailSource bytes: aByteArray)
]

{ #category : 'instance creation' }
EmailMessage class >> fromFile: aFileReference [
	"Read the structure, and leave the contents in the file. The file must stay as it is as long as the message is used."

	^ EmailReader new readSource: (EmailSource file: aFileReference)
]

{ #category : 'instance creation' }
EmailMessage class >> fromString: aString [
	"Characters that are not ASCII become UTF-8. When the string has the bytes of a message, use #fromBytes:."

	^ self fromBytes: aString utf8Encoded
]

{ #category : 'questions' }
EmailMessage >> attachments [
	"The parts to offer for saving: all that is not shown as a text, without the #pictures of the page. An attached message is one part."

	| pictures |
	pictures := self pictures.
	^ (EmailContentFinder on: self) attachments asArray reject: [ :each | pictures includes: each ]
]

{ #category : 'accessing' }
EmailMessage >> bcc [

	^ header addressesOf: 'Bcc'
]

{ #category : 'accessing' }
EmailMessage >> cc [

	^ header addressesOf: 'Cc'
]

{ #category : 'accessing' }
EmailMessage >> date [
	"When the message was written, or nil."

	^ (header fieldNamed: 'Date') ifNotNil: [ :field | field date ]
]

{ #category : 'accessing' }
EmailMessage >> from [
	"The addresses of the authors."

	^ header addressesOf: 'From'
]

{ #category : 'questions' }
EmailMessage >> htmlParts [
	"The parts to show in order, when the reader can show a page. A text is among them where no page says the same."

	^ (EmailContentFinder on: self) htmlParts asArray
]

{ #category : 'questions' }
EmailMessage >> htmlWithPictures [
	"The message as one page that needs no other file: the pictures are inside it, as data: addresses. It can have scripts and addresses of other servers, as the sender wrote it: do not trust it."

	^ EmailPageWriter pageOf: self
]

{ #category : 'accessing' }
EmailMessage >> inReplyTo [
	"The identifiers of the messages that this one answers."

	^ header identifiersOf: 'In-Reply-To'
]

{ #category : 'testing' }
EmailMessage >> isMessage [

	^ true
]

{ #category : 'accessing' }
EmailMessage >> lineEnd [

	^ lineEnd ifNil: [ super lineEnd ]
]

{ #category : 'reading' }
EmailMessage >> lineEnd: aString [

	lineEnd := aString
]

{ #category : 'accessing' }
EmailMessage >> lineEndSource [

	^ (lineEnd isNil or: [ segment isNil ])
		  ifTrue: [ super lineEndSource ]
		  ifFalse: [ segment source ]
]

{ #category : 'accessing' }
EmailMessage >> messageId [
	"The identifier of the message, without angle brackets, or nil."

	^ (header identifiersOf: 'Message-ID') ifEmpty: [ nil ] ifNotEmpty: [ :all | all first ]
]

{ #category : 'faults' }
EmailMessage >> missingAndDuplicateFieldsDo: aBlock [

	super missingAndDuplicateFieldsDo: aBlock.
	self requiredFields do: [ :name |
			(header includes: name) ifFalse: [
					aBlock value: (EmailFault
							 kind: #missingField
							 part: self
							 offset: (segment ifNotNil: [ segment start ])
							 detail: name) ] ]
]

{ #category : 'questions' }
EmailMessage >> pictures [
	"The pictures that the page shows by their Content-ID. When two have the same one, the page shows the first, and the other is an attachment. A file that is no picture is an attachment too, also when the page has a link to it."

	| finder identifiers |
	finder := EmailContentFinder on: self.
	identifiers := (finder htmlParts select: [ :each | each contentType = 'text/html' ])
		               flatCollect: [ :each | EmailPageWriter identifiersIn: each text ]
		               as: Set.
	identifiers ifEmpty: [ ^ #(  ) ].
	^ finder attachments asArray select: [ :each |
		  (EmailPageWriter isPicture: each) and: [ (identifiers remove: each contentId ifAbsent: [ nil ]) isNotNil ] ]
]

{ #category : 'printing' }
EmailMessage >> printOn: aStream [

	super printOn: aStream.
	self subject ifNotNil: [ :subject |
			aStream space.
			(subject truncateWithElipsisTo: 60) printOn: aStream ]
]

{ #category : 'private' }
EmailMessage >> putBody: aBody encoding: aString [
	"A message with a type for its content must say that it follows MIME: RFC 2045, 4."

	(header includes: 'MIME-Version') ifFalse: [ header at: 'MIME-Version' put: '1.0' ].
	super putBody: aBody encoding: aString
]

{ #category : 'accessing' }
EmailMessage >> recipients [
	"All addresses that the message is for."

	^ self to , self cc , self bcc
]

{ #category : 'accessing' }
EmailMessage >> references [
	"The identifiers of the messages before this one in the conversation, the oldest first."

	^ header identifiersOf: 'References'
]

{ #category : 'accessing' }
EmailMessage >> replyTo [
	"Where an answer goes: the addresses in Reply-To, or the authors."

	^ (header addressesOf: 'Reply-To') ifEmpty: [ self from ]
]

{ #category : 'faults' }
EmailMessage >> requiredFields [
	"RFC 5322, 3.6. A message with several authors must say who sent it."

	| author |
	author := header fieldNamed: 'From'.
	^ (author isNotNil and: [ author addressEntries size > 1 ])
		  ifTrue: [ #( 'Date' 'From' 'Sender' ) ]
		  ifFalse: [ #( 'Date' 'From' ) ]
]

{ #category : 'accessing' }
EmailMessage >> sender [
	"Who sent the message for the authors, or the first author, or nil."

	^ (header addressesOf: 'Sender') , self from ifEmpty: [ nil ] ifNotEmpty: [ :all | all first ]
]

{ #category : 'faults' }
EmailMessage >> singleFields [
	"RFC 5322, 3.6."

	^ super singleFields
	  , #( 'Date' 'From' 'Sender' 'Reply-To' 'To' 'Cc' 'Bcc' 'Message-ID' 'In-Reply-To' 'References' 'Subject' 'MIME-Version' )
]

{ #category : 'accessing' }
EmailMessage >> subject [
	"The text of the subject, or nil."

	^ header at: 'Subject'
]

{ #category : 'questions' }
EmailMessage >> textParts [
	"The parts to show in order, when the reader wants a plain text. A page is among them where no text says the same."

	^ (EmailContentFinder on: self) textParts asArray
]

{ #category : 'questions' }
EmailMessage >> textToShow [
	"The message as a plain text. A page without a text beside it is made into a text."

	| texts |
	texts := self textParts select: [ :each | each contentType beginsWith: 'text/' ].
	^ String cr join: (texts collect: [ :each |
				   | text |
				   text := each text.
				   (each contentType = 'text/html'
					    ifTrue: [ EmailHtmlToText convert: text ]
					    ifFalse: [ text ]) withInternalLineEndings ])
]

{ #category : 'accessing' }
EmailMessage >> to [

	^ header addressesOf: 'To'
]
