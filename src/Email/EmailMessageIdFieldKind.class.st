"
I am the kind of a field with exactly one identifier, such as Message-ID.

```smalltalk
(EmailField name: 'Message-ID' text: '<1@example.org>') identifiers. ""#('1@example.org')""
```
"
Class {
	#name : 'EmailMessageIdFieldKind',
	#superclass : 'EmailIdentifierFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailMessageIdFieldKind class >> names [

	^ #( 'message-id' 'content-id' 'resent-message-id' )
]

{ #category : 'testing' }
EmailMessageIdFieldKind >> hasOneValue [

	^ true
]
