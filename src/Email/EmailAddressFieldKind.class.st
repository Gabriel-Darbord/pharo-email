"
I am the kind of a field with addresses, such as From and To.

```smalltalk
(EmailField name: 'Cc' text: 'ana@example.org, bob@example.com') addresses size. ""2""
```
"
Class {
	#name : 'EmailAddressFieldKind',
	#superclass : 'EmailFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailAddressFieldKind class >> names [

	^ #( 'from' 'reply-to' 'to' 'cc' 'bcc' 'resent-from' 'resent-to' 'resent-cc' 'resent-bcc' 'disposition-notification-to' )
]

{ #category : 'reading' }
EmailAddressFieldKind >> check: aString onFault: aBlock [

	(self isRightNumber: (EmailAddressParser parse: aString onFault: aBlock) size) ifFalse: [ aBlock value: #invalidAddress ]
]

{ #category : 'writing' }
EmailAddressFieldKind >> write: aString with: aFieldWriter [

	aFieldWriter writeAddresses: (self checkNumberOf: (EmailFieldWriter addressesFrom: aString))
]
