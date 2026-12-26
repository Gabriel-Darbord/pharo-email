"
I am the kind of a field with a date, such as Date.

```smalltalk
(EmailField name: 'Date' text: 'Fri, 21 Nov 1997 09:55:06 -0600') date dayOfMonth. ""21""
```
"
Class {
	#name : 'EmailDateFieldKind',
	#superclass : 'EmailWordFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailDateFieldKind class >> names [

	^ #( 'date' 'resent-date' )
]

{ #category : 'reading' }
EmailDateFieldKind >> check: aString onFault: aBlock [

	EmailDateParser parse: aString onFault: aBlock
]
