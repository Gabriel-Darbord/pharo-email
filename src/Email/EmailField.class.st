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
EmailField class >> name: aString source: aSource start: start stop: stop [
	"A field that was read."

	^ (self source: aSource start: start stop: stop) setName: aString isNew: false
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

	| bytes |
	bytes := self unfold: self valueBytes.
	bytes := (bytes allSatisfy: [ :byte | byte < 128 ])
		         ifTrue: [ bytes asString ]
		         ifFalse: [
				         [ TextEncoding utf8 decodeStrictly: bytes ]
					         on: TextMalformedBytes
					         do: [ :error |
							         aBlock value: #undecodableHeader.
							         error return: ((TextEncoding named: 'windows-1252') decode: bytes) ] ].
	^ bytes trimBoth
]

{ #category : 'initialization' }
EmailField >> setName: aString isNew: aBoolean [

	name := aString.
	isNew := aBoolean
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
