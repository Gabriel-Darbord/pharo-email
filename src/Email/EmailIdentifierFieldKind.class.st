"
I am the kind of a field with identifiers of messages or parts, such as Message-ID and References.

```smalltalk
(EmailField name: 'Message-ID' text: '<1@example.org>') identifiers. ""#('1@example.org')""
```
"
Class {
	#name : 'EmailIdentifierFieldKind',
	#superclass : 'EmailWordFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailIdentifierFieldKind class >> names [

	^ #( 'in-reply-to' 'references' )
]

{ #category : 'reading' }
EmailIdentifierFieldKind >> check: aString onFault: aBlock [

	(self isRightNumber: (EmailIdentifierParser parse: aString onFault: aBlock) size) ifFalse: [ aBlock value: #invalidIdentifier ]
]

{ #category : 'writing' }
EmailIdentifierFieldKind >> write: aString with: aFieldWriter [

	| identifiers |
	identifiers := EmailIdentifierParser
		               parse: aString
		               onFault: [ :kind | EmailInvalidValue signal: 'These are not identifiers: ' , (aString printString truncateWithElipsisTo: 60) ].
	aFieldWriter writeWords: (EmailIdentifierParser textOf: (self checkNumberOf: identifiers))
]
