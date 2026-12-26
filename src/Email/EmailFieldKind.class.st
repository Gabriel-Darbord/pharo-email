"
I say what the value of a field is, by the name of the field. I am the kind of a field with a text, such as Subject, and of all fields that nobody knows. My subclasses are the kinds of fields with addresses, dates, identifiers, parameters and words.

```smalltalk
(EmailFieldKind of: 'Subject') class. ""EmailFieldKind""
(EmailFieldKind of: 'reply-to') class. ""EmailAddressFieldKind""
```

A kind finds the faults of a value that was read, and writes a new value.
"
Class {
	#name : 'EmailFieldKind',
	#superclass : 'Object',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailFieldKind class >> names [
	"The names of the fields of this kind, in lower case."

	^ #(  )
]

{ #category : 'instance creation' }
EmailFieldKind class >> of: aFieldName [

	| key |
	key := aFieldName asLowercase.
	^ (self allSubclasses detect: [ :each | each names includes: key ] ifNone: [ self ]) new
]

{ #category : 'reading' }
EmailFieldKind >> check: aString onFault: aBlock [
	"Give the kinds of the faults in a value that was read to aBlock."

	EmailEncodedWordDecoder decode: aString onFault: aBlock
]

{ #category : 'writing' }
EmailFieldKind >> write: aString with: aFieldWriter [

	aFieldWriter writeText: aString
]
