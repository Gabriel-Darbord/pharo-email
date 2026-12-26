"
I encode the content of a part while the message is written. I am the encoder of `7bit`, `8bit` and `binary`, which write the bytes as they are. My subclasses are quoted-printable and base64.

```smalltalk
EmailContentEncoder encode: 'Café' utf8Encoded encoding: 'quoted-printable'. ""#[67 97 102 61 67 51 61 65 57]""
```
"
Class {
	#name : 'EmailContentEncoder',
	#superclass : 'Object',
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'accessing' }
EmailContentEncoder class >> bestEncodingFor: aByteArray [
	"The name of the encoding for a text: none when it is ASCII with short lines, else the shorter one of quoted-printable and base64."

	| encodedCount |
	(self isPlain: aByteArray) ifTrue: [ ^ '7bit' ].
	encodedCount := aByteArray count: [ :each |
		                each > 126 or: [ each = 61 or: [ each < 32 and: [ (#[ 9 10 13 ] includes: each) not ] ] ] ].
	^ encodedCount * 6 > aByteArray size
		  ifTrue: [ 'base64' ]
		  ifFalse: [ 'quoted-printable' ]
]

{ #category : 'converting' }
EmailContentEncoder class >> encode: aByteArray encoding: aString [

	^ ByteArray streamContents: [ :stream |
		  (self named: aString) encode: (EmailSegment on: aByteArray) with: (EmailWriter on: stream lineEnd: String crlf) ]
]

{ #category : 'testing' }
EmailContentEncoder class >> isPlain: aByteArray [
	"Whether a text can be written as it is: ASCII, lines that end with CRLF and have at most 78 characters, and no line that a mailbox file would change."

	| lineStart |
	lineStart := 1.
	1 to: aByteArray size do: [ :index |
			| byte |
			byte := aByteArray at: index.
			(byte = 0 or: [ byte > 126 ]) ifTrue: [ ^ false ].
			byte = 13 ifTrue: [ (aByteArray at: index + 1 ifAbsent: [ 0 ]) = 10 ifFalse: [ ^ false ] ].
			byte = 10 ifTrue: [
					(index > 1 and: [ (aByteArray at: index - 1) = 13 ]) ifFalse: [ ^ false ].
					lineStart := index + 1 ].
			(index - lineStart > 77 and: [ byte ~= 13 ]) ifTrue: [ ^ false ].
			(index - lineStart = 4 and: [ (aByteArray copyFrom: lineStart to: index) = #[ 70 114 111 109 32 ] ]) ifTrue: [ ^ false ] ].
	^ true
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
