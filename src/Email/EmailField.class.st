"
I am one field of a header: a name and a value. I keep the bytes of the value, and read them in the way that is asked for:

```smalltalk
| field |
field := EmailField name: 'To' text: 'Ana <ana@example.org>, bob@example.org'.
field text. ""'Ana <ana@example.org>, bob@example.org'""
field addresses size. ""2""
(EmailField name: 'Date' text: 'Fri, 21 Nov 1997 09:55:06 -0600') date year. ""1997""
(EmailField name: 'Content-Type' text: 'text/plain; charset=utf-8') parameterizedValue at: 'charset'. ""'utf-8'""
```

A value that cannot be read gives an empty answer or nil, never an error. #faultsDo: tells what is wrong with it.
"
Class {
	#name : 'EmailField',
	#superclass : 'EmailHeaderLine',
	#instVars : [
		'name',
		'isNew'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'instance creation' }
EmailField class >> name: aName addresses: aCollection [
	"A new field with addresses. The collection has addresses, groups, and strings such as 'Ana <ana@example.org>'."

	^ EmailFieldWriter fieldNamed: aName addresses: aCollection
]

{ #category : 'instance creation' }
EmailField class >> name: aName identifiers: aCollection [
	"A new field with identifiers of messages, given without angle brackets."

	^ EmailFieldWriter fieldNamed: aName identifiers: aCollection
]

{ #category : 'instance creation' }
EmailField class >> name: aString line: aByteArray [
	"A new field, already encoded, with CRLF at the end of its lines."

	^ (self source: (EmailSource bytes: aByteArray) start: 0 stop: aByteArray size) setName: aString isNew: true
]

{ #category : 'instance creation' }
EmailField class >> name: aString source: aSource start: start stop: stop [
	"A field that was read."

	^ (self source: aSource start: start stop: stop) setName: aString isNew: false
]

{ #category : 'instance creation' }
EmailField class >> name: aName text: aString [
	"A new field. The value is encoded and folded as the field needs."

	^ EmailFieldWriter fieldNamed: aName text: aString
]

{ #category : 'instance creation' }
EmailField class >> name: aName value: aString parameters: aDictionary [
	"A new field with a word and parameters, such as Content-Type."

	^ EmailFieldWriter fieldNamed: aName value: aString parameters: aDictionary
]

{ #category : 'accessing' }
EmailField >> addressEntries [
	"The addresses and the groups of addresses."

	^ EmailAddressParser parse: self rawText
]

{ #category : 'accessing' }
EmailField >> addresses [
	"All addresses, also those in groups."

	^ self addressEntries flatCollect: [ :each | each addresses ] as: Array
]

{ #category : 'accessing' }
EmailField >> date [
	"A DateAndTime, or nil when the value is not a date."

	^ EmailDateParser parse: self rawText
]

{ #category : 'faults' }
EmailField >> faultsDo: aBlock [
	"Give the kind of each fault to aBlock, once."

	| kinds |
	kinds := OrderedCollection new.
	(EmailFieldKind of: name)
		check: (self rawTextOnFault: [ :kind | kinds add: kind ])
		onFault: [ :kind | (kinds includes: kind) ifFalse: [ kinds add: kind ] ].
	kinds do: aBlock
]

{ #category : 'accessing' }
EmailField >> identifiers [
	"The identifiers of messages, without their angle brackets."

	^ EmailIdentifierParser parse: self rawText
]

{ #category : 'testing' }
EmailField >> isField [

	^ true
]

{ #category : 'testing' }
EmailField >> isNamed: aString [

	^ name sameAs: aString
]

{ #category : 'accessing' }
EmailField >> name [
	"As it is written in the message."

	^ name
]

{ #category : 'accessing' }
EmailField >> parameterizedValue [
	"The value as a word and parameters, as Content-Type has it."

	^ EmailParameterParser parse: self rawText
]

{ #category : 'printing' }
EmailField >> printOn: aStream [

	aStream << 'an EmailField (' << name << ': ' << (self rawText truncateWithElipsisTo: 60) << ')'
]

{ #category : 'accessing' }
EmailField >> rawText [
	"The value on one line, with its encoded words as they are. Bytes that are not ASCII are UTF-8 (RFC 6532), or windows-1252 when they do not fit UTF-8."

	^ self rawTextOnFault: [ :kind |  ]
]

{ #category : 'private' }
EmailField >> rawTextOnFault: aBlock [

	| line |
	line := self unfold: self valueBytes.
	(line allSatisfy: [ :byte | byte < 128 ]) ifTrue: [ ^ line asString trimBoth ].
	^ ([ TextEncoding utf8 decodeStrictly: line ]
		   on: TextMalformedBytes
		   do: [ :error |
				   aBlock value: #undecodableHeader.
				   error return: ((TextEncoding named: 'windows-1252') decode: line) ]) trimBoth
]

{ #category : 'initialization' }
EmailField >> setName: aString isNew: aBoolean [

	name := aString.
	isNew := aBoolean
]

{ #category : 'accessing' }
EmailField >> sourceOffset [
	"Where I start in the source of the message, or nil when I am new."

	^ isNew ifFalse: [ start ]
]

{ #category : 'accessing' }
EmailField >> text [
	"The value on one line, with its encoded words decoded."

	^ EmailEncodedWordDecoder decode: self rawText
]

{ #category : 'private' }
EmailField >> unfold: aByteArray [
	"Drop the line ends. The white space after them belongs to the value. A line end that does not start a folded line becomes a space."

	((aByteArray includes: 10) or: [ aByteArray includes: 13 ]) ifFalse: [ ^ aByteArray ].
	^ ByteArray streamContents: [ :stream |
			  aByteArray withIndexDo: [ :byte :index |
					  (byte = 10 or: [ byte = 13 ])
						  ifFalse: [ stream nextPut: byte ]
						  ifTrue: [ (#[ 9 10 13 32 ] includes: (aByteArray at: index + 1 ifAbsent: [ 32 ])) ifFalse: [ stream nextPut: 32 ] ] ] ]
]

{ #category : 'accessing' }
EmailField >> valueBytes [
	"The bytes after the colon, with all line ends."

	| bytes |
	bytes := self bytes.
	^ bytes copyFrom: (bytes indexOf: 58) + 1 to: bytes size
]

{ #category : 'writing' }
EmailField >> writeWith: aWriter [

	isNew
		ifTrue: [ aWriter nextPutLines: self bytes ]
		ifFalse: [ super writeWith: aWriter ]
]
