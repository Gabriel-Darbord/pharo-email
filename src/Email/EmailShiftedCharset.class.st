"
I am a charset of 7 bits that has two states: ASCII, and letters of two bytes. In the second state, the bytes are those of an 8-bit encoding without their high bit. So I give the bytes their high bit again and let this encoding decode them. My subclasses know the marks that change the state.

```smalltalk
(EmailCharset named: 'hz-gb-2312') decode: 'a~{VP~}' asByteArray. ""'a中'""
```
"
Class {
	#name : 'EmailShiftedCharset',
	#superclass : 'EmailCharset',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'converting' }
EmailShiftedCharset >> decode: aByteArray ifInvalid: aBlock [

	^ self
		  decode: (ByteArray streamContents: [ :stream | self unshift: aByteArray readStream on: stream ])
		  with: (TextEncoding named: self eightBitName)
		  ifInvalid: aBlock
]

{ #category : 'accessing' }
EmailShiftedCharset >> eightBitName [
	"The name of the encoding with the same letters in 8 bits."

	^ self subclassResponsibility
]

{ #category : 'private' }
EmailShiftedCharset >> unshift: aReadStream on: aWriteStream [
	"Write the bytes without the marks, and give the letters of two bytes their high bits."

	self subclassResponsibility
]
