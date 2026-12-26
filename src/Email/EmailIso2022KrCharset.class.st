"
I read ISO-2022-KR (RFC 1557), Korean text in 7 bits. The byte 14 starts the letters of two bytes, and the byte 15 ends them. The text starts with a mark of four bytes, which is not a part of it.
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

	| highBit |
	highBit := 0.
	[ aReadStream atEnd ] whileFalse: [
			| byte |
			byte := aReadStream next.
			byte
				caseOf: {
						([ 14 ] -> [ highBit := 128 ]).
						([ 15 ] -> [ highBit := 0 ]).
						([ 27 ] -> [ aReadStream next: 3 ]) }
				otherwise: [
						aWriteStream nextPut: ((byte between: 33 and: 126)
								 ifTrue: [ byte bitOr: highBit ]
								 ifFalse: [ byte ]) ] ]
]
