"
I read ISO-2022-KR (RFC 1557), Korean text in 7 bits. The byte 14 starts the letters of two bytes, and the byte 15 ends them. The text starts with a mark of four bytes, which is not a part of it.

```smalltalk
(EmailCharset named: 'iso-2022-kr') decode: #[ 27 36 41 67 14 48 33 15 97 ]. ""'가a'""
```
"
Class {
	#name : 'EmailIso2022KrCharset',
	#superclass : 'EmailShiftedCharset',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailIso2022KrCharset class >> names [

	^ #( 'iso-2022-kr' 'csiso2022kr' )
]

{ #category : 'accessing' }
EmailIso2022KrCharset >> eightBitName [

	^ 'euc-kr'
]

{ #category : 'private' }
EmailIso2022KrCharset >> unshift: aReadStream on: aWriteStream [
	"Shift Out (14) starts the letters of two bytes, and Shift In (15) ends them. The escape sequence only says that they can come."

	| highBit |
	highBit := 0.
	[ aReadStream atEnd ] whileFalse: [
			| byte |
			byte := aReadStream next.
			byte = 14 ifTrue: [ highBit := 128 ].
			byte = 15 ifTrue: [ highBit := 0 ].
			byte = 27 ifTrue: [ aReadStream next: 3 ].
			(#[ 14 15 27 ] includes: byte) ifFalse: [
					aWriteStream nextPut: ((byte between: 33 and: 126)
							 ifTrue: [ byte bitOr: highBit ]
							 ifFalse: [ byte ]) ] ]
]
