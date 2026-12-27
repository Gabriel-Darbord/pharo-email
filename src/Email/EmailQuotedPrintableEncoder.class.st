"
I write quoted-printable in lines of at most 76 characters.

I also encode what other programs change or misread at the start of a line: `From `, which a mailbox file changes, a dot, which has a meaning in SMTP, and `--`, which can start a boundary.

```smalltalk
(EmailContentEncoder encode: 'From café' utf8Encoded encoding: 'quoted-printable') asString. ""'=46rom caf=C3=A9'""
```
"
Class {
	#name : 'EmailQuotedPrintableEncoder',
	#superclass : 'EmailContentEncoder',
	#instVars : [
		'output',
		'column'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'private' }
EmailQuotedPrintableEncoder >> breakLine [

	output nextPutAll: #[ 61 13 10 ].
	column := 0
]

{ #category : 'encoding' }
EmailQuotedPrintableEncoder >> encode: aSegment with: aWriter [
	"A line end of the content stays a line end. A CR or LF alone is encoded."

	| bytes index |
	bytes := aSegment bytes.
	output := WriteStream on: (ByteArray new: bytes size * 11 // 10).
	column := 0.
	index := 1.
	[ index <= bytes size ] whileTrue: [
			(self isLineEndIn: bytes at: index)
				ifTrue: [
						output nextPutAll: #[ 13 10 ].
						column := 0.
						index := index + 2 ]
				ifFalse: [
						self encodeByteOf: bytes at: index.
						index := index + 1 ] ].
	aWriter nextPutLines: output contents
]

{ #category : 'private' }
EmailQuotedPrintableEncoder >> encodeByteOf: aByteArray at: anIndex [
	"A line has at most 76 characters, with the = that ends it."

	| byte |
	byte := aByteArray at: anIndex.
	(self mustEncode: byte) ifTrue: [ ^ self putEncoded: byte ].
	column >= 75 ifTrue: [ self breakLine ].
	((column = 0 and: [ self isMisreadAtLineStart: aByteArray at: anIndex ]) or: [
		 (byte = 32 or: [ byte = 9 ]) and: [ anIndex = aByteArray size or: [ self isLineEndIn: aByteArray at: anIndex + 1 ] ] ])
		ifTrue: [ self putEncoded: byte ]
		ifFalse: [
				output nextPut: byte.
				column := column + 1 ]
]

{ #category : 'testing' }
EmailQuotedPrintableEncoder >> isLineEndIn: aByteArray at: anIndex [

	^ (aByteArray at: anIndex) = 13 and: [ anIndex < aByteArray size and: [ (aByteArray at: anIndex + 1) = 10 ] ]
]

{ #category : 'testing' }
EmailQuotedPrintableEncoder >> isMisreadAtLineStart: aByteArray at: anIndex [

	^ #( '.' '--' 'From ' ) anySatisfy: [ :each |
			  anIndex + each size - 1 <= aByteArray size and: [
				  (1 to: each size) allSatisfy: [ :offset | (aByteArray at: anIndex + offset - 1) = (each at: offset) asciiValue ] ] ]
]

{ #category : 'testing' }
EmailQuotedPrintableEncoder >> mustEncode: aByte [

	^ aByte = 61 or: [ aByte > 126 or: [ aByte < 32 and: [ aByte ~= 9 ] ] ]
]

{ #category : 'private' }
EmailQuotedPrintableEncoder >> putEncoded: aByte [

	| digits |
	digits := #[ 48 49 50 51 52 53 54 55 56 57 65 66 67 68 69 70 ].
	column > 72 ifTrue: [ self breakLine ].
	output
		nextPut: 61;
		nextPut: (digits at: (aByte bitShift: -4) + 1);
		nextPut: (digits at: (aByte bitAnd: 15) + 1).
	column := column + 3
]
