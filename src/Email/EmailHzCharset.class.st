"
I read HZ (RFC 1843), Chinese text in 7 bits. `~{` starts the letters of two bytes, `~}` ends them, and `~~` is one `~`.

```smalltalk
(EmailCharset named: 'hz-gb-2312') decode: '~{VPND~}' asByteArray. ""'中文'""
```
"
Class {
	#name : 'EmailHzCharset',
	#superclass : 'EmailShiftedCharset',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailHzCharset class >> names [

	^ #( 'hz-gb-2312' 'hz' 'hz-gb' )
]

{ #category : 'accessing' }
EmailHzCharset >> eightBitName [

	^ 'gbk'
]

{ #category : 'private' }
EmailHzCharset >> unshift: aReadStream on: aWriteStream [
	"A line end after `~` hides the line end. The end of a line also ends the letters of two bytes. The second byte of a letter can be `~`."

	| isShifted |
	isShifted := false.
	[ aReadStream atEnd ] whileFalse: [
			| byte |
			byte := aReadStream next.
			byte = 10 ifTrue: [ isShifted := false ].
			(byte = 126 and: [ aReadStream atEnd not ])
				ifTrue: [
						aReadStream next
							caseOf: {
									([ 123 ] -> [ isShifted := true ]).
									([ 125 ] -> [ isShifted := false ]).
									([ 126 ] -> [ aWriteStream nextPut: 126 ]) }
							otherwise: [ ] ]
				ifFalse: [
						(isShifted and: [ byte > 32 and: [ aReadStream atEnd not ] ])
							ifTrue: [
									aWriteStream
										nextPut: (byte bitOr: 128);
										nextPut: (aReadStream next bitOr: 128) ]
							ifFalse: [ aWriteStream nextPut: byte ] ] ]
]
