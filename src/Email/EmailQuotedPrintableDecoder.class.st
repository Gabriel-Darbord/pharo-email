"
I decode quoted-printable. White space at the end of a line is not a part of the data (RFC 2045, 6.7, rule 3). An `=` that starts nothing is kept as it is. An `=` at the end of a line joins it to the next one, and also at the end of the data, where the line end often went to the boundary of a multipart.

`rest` is the end of the last block, when its meaning depends on the next one.

```smalltalk
(EmailContentDecoder decode: 'caf=C3=A9' asByteArray encoding: 'quoted-printable') utf8Decoded. ""'café'""
```
"
Class {
	#name : 'EmailQuotedPrintableDecoder',
	#superclass : 'EmailContentDecoder',
	#instVars : [
		'rest'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'converting' }
EmailQuotedPrintableDecoder class >> byteFromDigits: aByte and: anotherByte [
	"The byte that two hexadecimal digits give, or -1 when they are not digits."

	| high low |
	high := self valueOfDigit: aByte.
	low := self valueOfDigit: anotherByte.
	^ (high < 0 or: [ low < 0 ])
		  ifTrue: [ -1 ]
		  ifFalse: [ high * 16 + low ]
]

{ #category : 'accessing' }
EmailQuotedPrintableDecoder class >> names [

	^ #( 'quoted-printable' 'quotedprintable' 'quoted_printable' )
]

{ #category : 'private' }
EmailQuotedPrintableDecoder class >> valueOfDigit: aByte [

	(aByte between: 48 and: 57) ifTrue: [ ^ aByte - 48 ].
	(aByte between: 65 and: 70) ifTrue: [ ^ aByte - 55 ].
	^ (aByte between: 97 and: 102)
		  ifTrue: [ aByte - 87 ]
		  ifFalse: [ -1 ]
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> decode: aByteArray isLast: aBoolean [
	"Copy up to the next byte that has a meaning, then look at it. What cannot be decided before the next block becomes the rest."

	| index size start |
	rest := #[  ].
	index := start := 1.
	size := aByteArray size.
	[ index <= size ] whileTrue: [
			| byte next |
			byte := aByteArray at: index.
			(byte = 61 or: [ byte = 32 or: [ byte = 9 ] ])
				ifFalse: [ index := index + 1 ]
				ifTrue: [
						output next: index - start putAll: aByteArray startingAt: start.
						next := byte = 61
							        ifTrue: [ self decodeEscapeIn: aByteArray at: index isLast: aBoolean ]
							        ifFalse: [ self decodeSpacesIn: aByteArray at: index isLast: aBoolean ].
						next = 0 ifTrue: [ ^ rest := aByteArray copyFrom: index to: size ].
						index := start := next ] ].
	output next: size + 1 - start putAll: aByteArray startingAt: start
]

{ #category : 'decoding' }
EmailQuotedPrintableDecoder >> decodeBlock: aByteArray [

	self decode: rest , aByteArray isLast: false
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> decodeEscapeIn: aByteArray at: anIndex isLast: aBoolean [
	"At anIndex is an =. Answer the next index, or 0 when this block does not tell."

	| size end |
	size := aByteArray size.
	anIndex + 2 <= size ifTrue: [
			| value |
			value := self class byteFromDigits: (aByteArray at: anIndex + 1) and: (aByteArray at: anIndex + 2).
			value < 0 ifFalse: [
					output nextPut: value.
					^ anIndex + 3 ] ].
	end := self skipSpacesIn: aByteArray from: anIndex + 1.
	(aBoolean not and: [ (size - anIndex < 2 or: [ end >= size ]) and: [ size - anIndex < EmailSource blockSize ] ]) ifTrue: [ ^ 0 ].
	(aBoolean and: [ end > size ]) ifTrue: [ self fault: #truncatedQuotedPrintable ].
	(end > size or: [ self isLineEndIn: aByteArray at: end ]) ifTrue: [ ^ self skipLineEndIn: aByteArray at: end ].
	self fault: #invalidQuotedPrintable.
	output nextPut: 61.
	^ anIndex + 1
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> decodeSpacesIn: aByteArray at: anIndex isLast: aBoolean [
	"White space counts only when something follows it on the line. Answer the next index, or 0 when this block does not tell."

	| end |
	end := self skipSpacesIn: aByteArray from: anIndex.
	end > aByteArray size
		ifTrue: [
				aBoolean ifTrue: [ ^ end ].
				end - anIndex < EmailSource blockSize ifTrue: [ ^ 0 ] ]
		ifFalse: [ (self isLineEndIn: aByteArray at: end) ifTrue: [ ^ end ] ].
	output next: end - anIndex putAll: aByteArray startingAt: anIndex.
	^ end
]

{ #category : 'decoding' }
EmailQuotedPrintableDecoder >> finish [

	self decode: rest isLast: true
]

{ #category : 'initialization' }
EmailQuotedPrintableDecoder >> initialize [

	super initialize.
	rest := #[  ]
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> isLineEndIn: aByteArray at: anIndex [

	| byte |
	byte := aByteArray at: anIndex.
	^ byte = 10 or: [ byte = 13 ]
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> skipLineEndIn: aByteArray at: anIndex [

	| size |
	size := aByteArray size.
	anIndex > size ifTrue: [ ^ anIndex ].
	^ anIndex + (((aByteArray at: anIndex) = 13 and: [ anIndex < size and: [ (aByteArray at: anIndex + 1) = 10 ] ])
		   ifTrue: [ 2 ]
		   ifFalse: [ 1 ])
]

{ #category : 'private' }
EmailQuotedPrintableDecoder >> skipSpacesIn: aByteArray from: anIndex [

	anIndex to: aByteArray size do: [ :index |
			| byte |
			byte := aByteArray at: index.
			(byte = 32 or: [ byte = 9 ]) ifFalse: [ ^ index ] ].
	^ aByteArray size + 1
]
