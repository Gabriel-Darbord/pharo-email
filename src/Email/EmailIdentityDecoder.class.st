"
I give the bytes as they are. I am the decoder of the encodings `7bit`, `8bit` and `binary`, and of the encodings that nobody knows.

```smalltalk
(EmailContentDecoder decode: 'Hello' asByteArray encoding: '7bit') asString. ""'Hello'""
```
"
Class {
	#name : 'EmailIdentityDecoder',
	#superclass : 'EmailContentDecoder',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailIdentityDecoder class >> names [

	^ #( '7bit' '8bit' 'binary' '' '7-bit' '8-bit' 'none' )
]

{ #category : 'decoding' }
EmailIdentityDecoder >> decodeBlock: aByteArray [

	output nextPutAll: aByteArray
]
