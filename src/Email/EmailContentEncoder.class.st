"
I encode the content of a part while the message is written. I am the encoder of `7bit`, `8bit` and `binary`, which write the bytes as they are. My subclasses are quoted-printable and base64.

```smalltalk
EmailContentEncoder encode: 'Café' utf8Encoded encoding: 'quoted-printable'. ""'Caf=C3=A9' asByteArray""
```
"
Class {
	#name : 'EmailContentEncoder',
	#superclass : 'Object',
	#instVars : [
		'writer'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'converting' }
EmailContentEncoder class >> encode: aByteArray encoding: aString [

	^ ByteArray streamContents: [ :stream |
		  (self named: aString) encode: (EmailSegment on: aByteArray) with: (EmailWriter on: stream lineEnd: String crlf) ]
]

{ #category : 'instance creation' }
EmailContentEncoder class >> named: aString [
	"The encoder for a name in the field Content-Transfer-Encoding."

	| decoderClass |
	decoderClass := EmailContentDecoder named: aString.
	decoderClass = EmailBase64Decoder ifTrue: [ ^ EmailBase64Encoder new ].
	decoderClass = EmailQuotedPrintableDecoder ifTrue: [ ^ EmailQuotedPrintableEncoder new ].
	^ self new
]

{ #category : 'encoding' }
EmailContentEncoder >> encode: aSegment with: aWriter [

	aWriter nextPutLines: aSegment bytes
]
