"
I am the kind of a field with exactly one address, such as Sender. A group counts as one (RFC 6854, 2).

```smalltalk
(EmailField name: 'Sender' text: 'ana@example.org') addresses size. ""1""
```
"
Class {
	#name : 'EmailSenderFieldKind',
	#superclass : 'EmailAddressFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailSenderFieldKind class >> names [

	^ #( 'sender' 'resent-sender' )
]

{ #category : 'testing' }
EmailSenderFieldKind >> hasOneValue [

	^ true
]
