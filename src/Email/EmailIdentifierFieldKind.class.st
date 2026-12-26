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

	^ #( 'message-id' 'in-reply-to' 'references' 'content-id' 'resent-message-id' )
]

{ #category : 'reading' }
EmailIdentifierFieldKind >> check: aString onFault: aBlock [

	EmailIdentifierParser parse: aString onFault: aBlock
]
