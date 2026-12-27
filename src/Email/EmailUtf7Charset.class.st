"
I read UTF-7 (RFC 2152), where `+` starts letters written in base64 and `-` ends them.

```smalltalk
(EmailCharset named: 'utf-7') decode: 'Caf+AOk- 1 +- 1' asByteArray. ""'Café 1 + 1'""
```
"
Class {
	#name : 'EmailUtf7Charset',
	#superclass : 'EmailCharset',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailUtf7Charset class >> names [

	^ #( 'utf-7' 'utf7' 'unicode-1-1-utf-7' 'csunicode11utf7' )
]

{ #category : 'private' }
EmailUtf7Charset >> base64ValueOf: aByte [

	^ EmailBase64Decoder values at: aByte + 1
]

{ #category : 'converting' }
EmailUtf7Charset >> decode: aByteArray ifInvalid: aBlock [
	"Write all as UTF-16, where the bytes in base64 are already."

	^ self
		  decode: (ByteArray streamContents: [ :stream | self writeUtf16Of: aByteArray readStream on: stream ])
		  with: (TextEncoding named: 'utf-16be')
		  ifInvalid: aBlock
]

{ #category : 'private' }
EmailUtf7Charset >> writeLettersOf: aReadStream on: aWriteStream [
	"The stream is after a `+`. Write the pairs of bytes that the base64 gives. Up to 6 bits are left at the end."

	| bits count value |
	aReadStream peek = 45 ifTrue: [
			aReadStream next.
			aWriteStream
				nextPut: 0;
				nextPut: 43.
			^ self ].
	bits := count := 0.
	[ aReadStream atEnd not and: [ (value := self base64ValueOf: aReadStream peek) < 64 ] ] whileTrue: [
			aReadStream next.
			bits := (bits bitShift: 6) + value.
			count := count + 6.
			count >= 16 ifTrue: [
					count := count - 16.
					aWriteStream
						nextPut: (bits bitShift: 0 - count - 8);
						nextPut: ((bits bitShift: 0 - count) bitAnd: 255).
					bits := bits bitAnd: (1 bitShift: count) - 1 ] ].
	aReadStream peek = 45 ifTrue: [ aReadStream next ]
]

{ #category : 'private' }
EmailUtf7Charset >> writeUtf16Of: aReadStream on: aWriteStream [

	[ aReadStream atEnd ] whileFalse: [
			| byte |
			byte := aReadStream next.
			byte = 43
				ifTrue: [ self writeLettersOf: aReadStream on: aWriteStream ]
				ifFalse: [
						aWriteStream
							nextPut: 0;
							nextPut: byte ] ]
]
