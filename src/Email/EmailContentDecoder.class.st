"
I decode the content of a part, one block of bytes after the other, and write the result on a binary stream. My subclasses are the encodings of RFC 2045, and uuencode, which is older.

```smalltalk
EmailContentDecoder decode: 'SGVsbG8=' asByteArray encoding: 'base64'. ""#[72 101 108 108 111]""
```

I never fail. What is wrong is given to a block, as the kind of a fault, and at most once for each kind.
"
Class {
	#name : 'EmailContentDecoder',
	#superclass : 'Object',
	#instVars : [
		'output',
		'faultBlock',
		'faultKinds'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'converting' }
EmailContentDecoder class >> decode: aByteArray encoding: aString [

	^ self decode: aByteArray encoding: aString onFault: [ :kind |  ]
]

{ #category : 'converting' }
EmailContentDecoder class >> decode: aByteArray encoding: aString onFault: aBlock [

	^ ByteArray streamContents: [ :stream |
			  (self encoding: aString on: stream onFault: aBlock)
				  decodeBlock: aByteArray;
				  finish ]
]

{ #category : 'instance creation' }
EmailContentDecoder class >> encoding: aString on: aBinaryStream onFault: aBlock [
	"A decoder that writes on the stream. aBlock gets the kind of each fault."

	| class |
	class := (self named: aString) ifNil: [
			         aBlock value: #unknownEncoding.
			         EmailIdentityDecoder ].
	^ class new setOutput: aBinaryStream faultBlock: aBlock
]

{ #category : 'instance creation' }
EmailContentDecoder class >> named: aString [
	"The class for the encoding with this name, or nil."

	| key |
	key := aString trimBoth asLowercase.
	^ self subclasses detect: [ :each | each names includes: key ] ifNone: [ nil ]
]

{ #category : 'accessing' }
EmailContentDecoder class >> names [
	"The names of my encoding in the field Content-Transfer-Encoding, in lower case."

	^ self subclassResponsibility
]

{ #category : 'decoding' }
EmailContentDecoder >> decodeBlock: aByteArray [
	"Decode the next bytes of the content."

	self subclassResponsibility
]

{ #category : 'private' }
EmailContentDecoder >> fault: aKind [
	"Tell it once."

	(faultKinds includes: aKind) ifTrue: [ ^ self ].
	faultKinds add: aKind.
	faultBlock value: aKind
]

{ #category : 'decoding' }
EmailContentDecoder >> finish [
	"There are no more bytes."

	
]

{ #category : 'initialization' }
EmailContentDecoder >> initialize [

	super initialize.
	faultKinds := Set new
]

{ #category : 'initialization' }
EmailContentDecoder >> setOutput: aBinaryStream faultBlock: aBlock [

	output := aBinaryStream.
	faultBlock := aBlock
]
