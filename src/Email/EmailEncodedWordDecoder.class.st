"
I replace the encoded words of a header, such as `=?utf-8?Q?Caf=C3=A9?=`, with their text (RFC 2047).

```smalltalk
EmailEncodedWordDecoder decode: '=?utf-8?Q?Caf=C3=A9?= =?utf-8?B?IPCfmIA=?= now'. ""'Café 😀 now'""
```

White space between two encoded words is not a part of the text. Many programs cut a letter between two words, although the standard forbids it: so I join the bytes of words with the same charset before I read them as text. I also accept an encoded word inside other text, and spaces in it. What is not an encoded word stays as it is.
"
Class {
	#name : 'EmailEncodedWordDecoder',
	#superclass : 'Object',
	#instVars : [
		'input',
		'output',
		'faultBlock',
		'bytes',
		'charsetName',
		'terminator'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'converting' }
EmailEncodedWordDecoder class >> decode: aString [

	^ self decode: aString onFault: [ :kind |  ]
]

{ #category : 'converting' }
EmailEncodedWordDecoder class >> decode: aString onFault: aBlock [
	"Give the kind of each fault to aBlock."

	(aString includesSubstring: '=?') ifFalse: [ ^ aString ].
	^ (self new setInput: aString faultBlock: aBlock) decode
]

{ #category : 'converting' }
EmailEncodedWordDecoder >> decode [
	"`textStart` is where the text that is not written yet starts, and `position` where to look for the next word."

	| textStart position start |
	output := WriteStream on: String new.
	textStart := position := 1.
	[ (start := input findString: '=?' startingAt: position) > 0 ] whileTrue: [
			| next |
			next := self decodeWordAt: start before: [ self writeTextFrom: textStart to: start - 1 isBetweenWords: true ].
			position := next = 0
				            ifTrue: [ start + 2 ]
				            ifFalse: [ textStart := next ] ].
	self writeTextFrom: textStart to: input size isBetweenWords: false.
	^ output contents
]

{ #category : 'private' }
EmailEncodedWordDecoder >> decodeText: aByteArray encoding: aCharacter [

	| encoded decoder |
	encoded := aCharacter = $B
		           ifTrue: [ aByteArray ]
		           ifFalse: [ self quotedPrintableOf: aByteArray ].
	decoder := EmailContentDecoder
		           encoding: (aCharacter = $B
				            ifTrue: [ 'base64' ]
				            ifFalse: [ 'quoted-printable' ])
		           on: bytes
		           onFault: [ :kind | faultBlock value: #invalidEncodedWord ].
	decoder
		decodeBlock: encoded;
		finish
]

{ #category : 'private' }
EmailEncodedWordDecoder >> decodeWordAt: start before: aBlock [
	"Answer the index after the word, or 0 when there is none. Evaluate aBlock before anything of the word is used."

	| next charsetEnd textStart |
	next := self endOfWordAt: start.
	next = 0 ifTrue: [ ^ 0 ].
	aBlock value.
	charsetEnd := input indexOf: $? startingAt: start + 2.
	textStart := charsetEnd + 3.
	self useCharset: (input copyFrom: start + 2 to: charsetEnd - 1).
	self decodeText: (self encodedBytesFrom: textStart to: next - 3) encoding: (input at: charsetEnd + 1) asUppercase.
	^ next
]

{ #category : 'private' }
EmailEncodedWordDecoder >> encodedBytesFrom: start to: stop [
	"The text of a word is ASCII. If it is not, take its bytes as UTF-8."

	| text |
	text := input copyFrom: start to: stop.
	^ (text allSatisfy: [ :character | character asInteger < 128 ])
		  ifTrue: [ text asByteArray ]
		  ifFalse: [ text utf8Encoded ]
]

{ #category : 'accessing' }
EmailEncodedWordDecoder >> endOfWordAt: start [
	"The index after the encoded word that starts at `start`, or 0 when there is none."

	| charsetEnd |
	charsetEnd := self findCharsetEndFrom: start + 2.
	(charsetEnd = 0 or: [ charsetEnd + 2 > input size ]) ifTrue: [ ^ 0 ].
	((input at: charsetEnd + 2) = $? and: [ 'QqBb' includes: (input at: charsetEnd + 1) ]) ifFalse: [ ^ 0 ].
	^ (self findTerminatorFrom: charsetEnd + 3) = 0
		  ifTrue: [ 0 ]
		  ifFalse: [ terminator + 2 ]
]

{ #category : 'private' }
EmailEncodedWordDecoder >> findCharsetEndFrom: start [
	"The index of the question mark after the charset, or 0. No name of a charset is long."

	start to: (start + 80 min: input size) do: [ :index |
			| character |
			character := input at: index.
			character = $? ifTrue: [
					^ index = start
						  ifTrue: [ 0 ]
						  ifFalse: [ index ] ].
			character isSeparator ifTrue: [ ^ 0 ] ].
	^ 0
]

{ #category : 'private' }
EmailEncodedWordDecoder >> findTerminatorFrom: start [
	"The index of the next `?=`, or 0. I keep what I found, so that many starts of words without an end do not cost a search each."

	terminator < start ifTrue: [
			terminator := input findString: '?=' startingAt: start.
			terminator = 0 ifTrue: [ terminator := SmallInteger maxVal ] ].
	^ terminator = SmallInteger maxVal
		  ifTrue: [ 0 ]
		  ifFalse: [ terminator ]
]

{ #category : 'private' }
EmailEncodedWordDecoder >> flushWords [

	| charset |
	bytes ifNil: [ ^ self ].
	charset := EmailCharset named: charsetName.
	charset isKnown ifFalse: [ faultBlock value: #unknownCharset ].
	output nextPutAll: (charset decode: bytes contents ifInvalid: [ faultBlock value: #undecodableHeader ]).
	charsetName := bytes := nil
]

{ #category : 'private' }
EmailEncodedWordDecoder >> quotedPrintableOf: aByteArray [
	"In an encoded word, `_` is a space, and all spaces count."

	^ ByteArray streamContents: [ :stream |
			  aByteArray do: [ :byte |
					  (byte = 95 or: [ byte = 32 or: [ byte = 9 ] ])
						  ifTrue: [ stream nextPutAll: #[ 61 50 48 ] ]
						  ifFalse: [ stream nextPut: byte ] ] ]
]

{ #category : 'initialization' }
EmailEncodedWordDecoder >> setInput: aString faultBlock: aBlock [

	input := aString.
	faultBlock := aBlock.
	terminator := 0
]

{ #category : 'private' }
EmailEncodedWordDecoder >> useCharset: aString [
	"RFC 2231, 5 allows a language after the charset."

	| name |
	name := (aString copyUpTo: $*) asLowercase.
	name = charsetName ifTrue: [ ^ self ].
	self flushWords.
	charsetName := name.
	bytes := WriteStream on: ByteArray new
]

{ #category : 'private' }
EmailEncodedWordDecoder >> writeTextFrom: start to: stop isBetweenWords: aBoolean [
	"White space between two words is dropped."

	(aBoolean and: [ bytes isNotNil and: [ (start to: stop) allSatisfy: [ :index | (input at: index) isSeparator ] ] ]) ifTrue: [
		^ self ].
	self flushWords.
	output next: stop - start + 1 putAll: input startingAt: start
]
