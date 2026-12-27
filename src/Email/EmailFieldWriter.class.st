"
I write a field: I fold its lines at 76 characters, and encode what is not ASCII.

```smalltalk
(EmailFieldWriter fieldNamed: 'Subject' text: 'Un café') bytes asString trimRight. ""'Subject: Un =?utf-8?B?Y2Fmw6k=?='""
```

- A text is written with encoded words (RFC 2047). I never cut a character between two words.
- The names of addresses are written as words, in quotes, or as encoded words.
- A parameter that is long or not ASCII is written in pieces (RFC 2231).
- A word that cannot be cut, such as an address, can make a longer line. One that does not fit in the 998 bytes of a line is refused.
- A line break in a text becomes a space. So a text that comes from somebody else cannot add a field.

An address that is not ASCII is written in UTF-8 (RFC 6532). Only a server with the extension SMTPUTF8 takes such a message.
"
Class {
	#name : 'EmailFieldWriter',
	#superclass : 'Object',
	#instVars : [
		'name',
		'stream',
		'column'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'converting' }
EmailFieldWriter class >> addressesFrom: aString [
	"The addresses and groups in aString. Signal an error when a part of it cannot be read: a mistake here loses a recipient."

	^ EmailAddressParser
		  parse: (self withoutLineBreaks: aString)
		  onFault: [ :kind | EmailInvalidValue signal: 'These are not addresses: ' , aString printString ]
]

{ #category : 'instance creation' }
EmailFieldWriter class >> fieldNamed: aName addresses: aCollection [
	"The collection has addresses, groups, and strings with one or more addresses."

	| writer entries |
	writer := self named: aName.
	entries := aCollection flatCollect: [ :each |
			           each isString
				           ifTrue: [ self addressesFrom: each ]
				           ifFalse: [ { each } ] ].
	writer writeAddresses: ((EmailFieldKind of: aName) checkNumberOf: entries).
	^ writer field
]

{ #category : 'instance creation' }
EmailFieldWriter class >> fieldNamed: aName identifiers: aCollection [

	| writer |
	writer := self named: aName.
	writer writeWords: (EmailIdentifierParser textOf: ((EmailFieldKind of: aName) checkNumberOf: aCollection)).
	^ writer field
]

{ #category : 'instance creation' }
EmailFieldWriter class >> fieldNamed: aName text: aString [
	"A field whose value is written as its name needs: addresses in To, parameters in Content-Type, a text in Subject."

	| writer |
	writer := self named: aName.
	(EmailFieldKind of: aName) write: (self withoutLineBreaks: aString) with: writer.
	^ writer field
]

{ #category : 'instance creation' }
EmailFieldWriter class >> fieldNamed: aName value: aString parameters: aDictionary [

	| writer |
	writer := self named: aName.
	writer writeValue: aString parameters: aDictionary.
	^ writer field
]

{ #category : 'testing' }
EmailFieldWriter class >> isToken: aString [
	"Whether aString can be the name of a parameter, or a type. The names in use are short, and one that fills a line cannot be written."

	^ (aString size between: 1 and: 200) and: [ aString allSatisfy: [ :each | self isTokenCharacter: each ] ]
]

{ #category : 'testing' }
EmailFieldWriter class >> isTokenCharacter: aCharacter [
	"RFC 2045, 5.1. The three characters at the end have a meaning in RFC 2231."

	^ (aCharacter asInteger between: 33 and: 126) and: [ ('()<>@,;:\"/[]?=*''%' includes: aCharacter) not ]
]

{ #category : 'testing' }
EmailFieldWriter class >> isValue: aString [
	"Whether aString can be the value of a field with parameters: a type and a subtype, or one word."

	^ (aString splitOn: $/) allSatisfy: [ :each | self isToken: each ]
]

{ #category : 'accessing' }
EmailFieldWriter class >> lineLimit [
	"How many bytes a line can have without its line end: RFC 5322, 2.1.1."

	^ 998
]

{ #category : 'instance creation' }
EmailFieldWriter class >> named: aString [

	((aString size between: 1 and: self lineLimit - 1) and: [
		 aString allSatisfy: [ :each | (each asInteger between: 33 and: 126) and: [ each ~= $: ] ] ]) ifFalse: [
		EmailInvalidValue signal: 'This cannot be the name of a field: ' , aString printString ].
	^ self new setName: aString
]

{ #category : 'converting' }
EmailFieldWriter class >> withoutLineBreaks: aString [
	"A space stands for each line break."

	| lines |
	(aString anySatisfy: [ :each | each = Character cr or: [ each = Character lf ] ]) ifFalse: [ ^ aString ].
	lines := aString splitOn: [ :each | each = Character cr or: [ each = Character lf ] ].
	^ (String space join: (lines reject: [ :each | each isEmpty ])) trimBoth
]

{ #category : 'private' }
EmailFieldWriter >> encodedSizeOf: aNumber isBase64: aBoolean [
	"The marks around the text have 12 characters."

	^ 12 + (aBoolean
		   ifTrue: [ aNumber + 2 // 3 * 4 ]
		   ifFalse: [ aNumber ])
]

{ #category : 'private' }
EmailFieldWriter >> encodedWord: aString isBase64: aBoolean [

	| bytes |
	bytes := aString utf8Encoded.
	^ String streamContents: [ :output |
			  output << '=?utf-8?' << (aBoolean
				   ifTrue: [ 'B' ]
				   ifFalse: [ 'Q' ]) << '?'.
			  aBoolean
				  ifTrue: [ output << (EmailContentEncoder encode: bytes encoding: 'base64') asString ]
				  ifFalse: [ self writeLiterals: bytes on: output ].
			  output << '?=' ]
]

{ #category : 'private' }
EmailFieldWriter >> endOfWordIn: aString from: start isBase64: aBoolean [
	"The index after the last character that fits in one encoded word. When little room is left on the line, the word goes on the next one."

	| limit size |
	limit := self room < 40
		         ifTrue: [ 75 ]
		         ifFalse: [ self room ].
	size := 0.
	start to: aString size do: [ :index |
			size := size + (self sizeOf: (aString at: index) isBase64: aBoolean).
			(self encodedSizeOf: size isBase64: aBoolean) > limit ifTrue: [ ^ index ] ].
	^ aString size + 1
]

{ #category : 'accessing' }
EmailFieldWriter >> field [

	stream crlf.
	^ EmailField name: name line: stream contents utf8Encoded
]

{ #category : 'private' }
EmailFieldWriter >> group: words do: aBlock [
	"Give the words to aBlock in groups that need to be encoded, and groups that do not."

	| group isEncoded |
	group := OrderedCollection new.
	isEncoded := false.
	words do: [ :each |
			(self mustEncode: each) = isEncoded ifFalse: [
					group ifNotEmpty: [ aBlock value: group value: isEncoded ].
					group := OrderedCollection new.
					isEncoded := isEncoded not ].
			group add: each ].
	aBlock value: group value: isEncoded
]

{ #category : 'testing' }
EmailFieldWriter >> isLiteral: aByte [
	"Whether a byte stays as it is in an encoded word, also in the name of an address: RFC 2047, 5. A space is written as one character too."

	^ aByte = 32 or: [
			  (aByte between: 97 and: 122) or: [
				  (aByte between: 65 and: 90) or: [ (aByte between: 48 and: 57) or: [ #[ 33 42 43 45 47 ] includes: aByte ] ] ] ]
]

{ #category : 'testing' }
EmailFieldWriter >> isPrintableAscii: aString [

	^ aString allSatisfy: [ :each | each asInteger between: 32 and: 126 ]
]

{ #category : 'private' }
EmailFieldWriter >> isShorterInBase64: aString [

	| size |
	size := aString inject: 0 into: [ :sum :each | sum + (self sizeOf: each isBase64: false) ].
	^ aString utf8Encoded size + 2 // 3 * 4 < size
]

{ #category : 'testing' }
EmailFieldWriter >> mustEncode: aString [
	"A text that looks like an encoded word must be encoded too, or it would be read as one."

	^ aString size > 70 or: [ (self isPrintableAscii: aString) not or: [ aString includesSubstring: '=?' ] ]
]

{ #category : 'private' }
EmailFieldWriter >> percentEncoded: aCharacter [

	(self class isTokenCharacter: aCharacter) ifTrue: [ ^ aCharacter asString ].
	^ String streamContents: [ :output |
		  aCharacter asString utf8Encoded do: [ :each | output << '%' << (each printStringBase: 16 length: 2 padded: true) ] ]
]

{ #category : 'private' }
EmailFieldWriter >> piecesOf: aString size: aNumber [
	"The text with % before the bytes that need it, in pieces of at most aNumber characters."

	^ Array streamContents: [ :pieces |
			  | piece |
			  piece := WriteStream on: String new.
			  aString do: [ :each |
					  | encoded |
					  encoded := self percentEncoded: each.
					  piece position + encoded size > aNumber ifTrue: [
							  pieces nextPut: piece contents.
							  piece := WriteStream on: String new ].
					  piece nextPutAll: encoded ].
			  pieces nextPut: piece contents ]
]

{ #category : 'writing' }
EmailFieldWriter >> putEncoded: aString [
	"Write aString as encoded words of at most 75 characters, with whole characters in each."

	| isBase64 position |
	isBase64 := self isShorterInBase64: aString.
	position := 1.
	[ position <= aString size ] whileTrue: [
			| next |
			next := self endOfWordIn: aString from: position isBase64: isBase64.
			self putWord: (self encodedWord: (aString copyFrom: position to: next - 1) isBase64: isBase64).
			position := next ]
]

{ #category : 'writing' }
EmailFieldWriter >> putWord: aString [
	"Write a space and aString, on a new line when the word does not fit. All text goes through here, so no line break can come from a word, and no line is longer than the standard allows."

	| word |
	word := self class withoutLineBreaks: aString.
	word utf8Encoded size < self class lineLimit ifFalse: [
		EmailInvalidValue signal: 'This is too long for a line of a message: ' , (aString truncateWithElipsisTo: 60) ].
	word size > self room ifTrue: [
			stream crlf.
			column := 0 ].
	stream
		space;
		nextPutAll: word.
	column := column + 1 + word size
]

{ #category : 'private' }
EmailFieldWriter >> quoted: aString [

	^ String streamContents: [ :output | EmailHeaderScanner quote: aString on: output ]
]

{ #category : 'accessing' }
EmailFieldWriter >> room [
	"How many characters fit on the line after a space."

	^ 75 - column
]

{ #category : 'initialization' }
EmailFieldWriter >> setName: aString [

	name := aString.
	stream := WriteStream on: String new.
	stream << aString << ':'.
	column := aString size + 1
]

{ #category : 'private' }
EmailFieldWriter >> sizeOf: aCharacter isBase64: aBoolean [
	"The size of a character in the text of an encoded word. In base64, 3 bytes give 4 characters, so count bytes."

	| byteCount code |
	code := aCharacter asInteger.
	byteCount := code < 128
		             ifTrue: [ 1 ]
		             ifFalse: [
				             code < 2048
					             ifTrue: [ 2 ]
					             ifFalse: [
							             code < 65536
								             ifTrue: [ 3 ]
								             ifFalse: [ 4 ] ] ].
	aBoolean ifTrue: [ ^ byteCount ].
	^ (self isLiteral: code)
		  ifTrue: [ 1 ]
		  ifFalse: [ byteCount * 3 ]
]

{ #category : 'private' }
EmailFieldWriter >> suffixAfter: anIndex of: aNumber [

	^ anIndex = aNumber
		  ifTrue: [ '' ]
		  ifFalse: [ ';' ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeAddress: anAddress suffix: aString [

	| address displayName |
	address := anAddress checkedAddress.
	displayName := (self class withoutLineBreaks: (anAddress displayName ifNil: [ '' ])) trimBoth.
	displayName isEmpty
		ifTrue: [ self putWord: address , aString ]
		ifFalse: [
				self writeName: displayName suffix: ''.
				self putWord: (String streamContents: [ :output | output << '<' << address << '>' << aString ]) ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeAddresses: aCollection [
	"The collection has addresses and groups."

	aCollection doWithIndex: [ :each :index |
			each writeWith: self suffix: (index = aCollection size
					 ifTrue: [ '' ]
					 ifFalse: [ ',' ]) ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeEncodedParameter: aName value: aString suffix: aSuffix [
	"In one piece, or in several with a number: RFC 2231. A piece has whole characters."

	| pieces |
	pieces := self piecesOf: aString size: (60 - aName size max: 12).
	pieces doWithIndex: [ :piece :index |
			self putWord: (String streamContents: [ :output |
						 output << aName.
						 pieces size > 1 ifTrue: [ output << '*' << (index - 1) printString ].
						 output << '*='.
						 index = 1 ifTrue: [ output << 'utf-8''''' ].
						 output << piece << (index = pieces size
							  ifTrue: [ aSuffix ]
							  ifFalse: [ ';' ]) ]) ]
]

{ #category : 'private' }
EmailFieldWriter >> writeLiterals: aByteArray on: aStream [

	aByteArray do: [ :each |
			(self isLiteral: each)
				ifTrue: [
						aStream nextPut: (each = 32
								 ifTrue: [ $_ ]
								 ifFalse: [ each asCharacter ]) ]
				ifFalse: [
						aStream
							nextPut: $=;
							nextPutAll: (each printStringBase: 16 length: 2 padded: true) ] ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeName: aString suffix: aSuffix [
	"The name of an address or of a group: words, or a quoted string, or encoded words. A space must follow an encoded word: RFC 2047, 5."

	| words quoted |
	words := aString splitOn: Character space.
	(words allSatisfy: [ :each | (self mustEncode: each) not and: [ each isNotEmpty and: [ EmailHeaderScanner isAtom: each ] ] ])
		ifTrue: [
				words allButLastDo: [ :each | self putWord: each ].
				^ self putWord: words last , aSuffix ].
	quoted := self quoted: aString.
	((self mustEncode: aString) or: [ quoted size > 70 ]) ifFalse: [ ^ self putWord: quoted , aSuffix ].
	self putEncoded: aString.
	aSuffix ifNotEmpty: [ self putWord: aSuffix ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeParameter: aName value: aString suffix: aSuffix [
	"A text that would make a long line is written in pieces. The backslashes in a quoted text count."

	| written |
	(self class isToken: aName) ifFalse: [ EmailInvalidValue signal: 'This cannot be the name of a parameter: ' , aName printString ].
	written := (self class isToken: aString)
		           ifTrue: [ aString ]
		           ifFalse: [ self quoted: aString ].
	((self mustEncode: aString) or: [ aName size + written size > 72 ]) ifTrue: [
		^ self writeEncodedParameter: aName value: aString suffix: aSuffix ].
	self putWord: (String streamContents: [ :output | output << aName << '=' << written << aSuffix ])
]

{ #category : 'writing' }
EmailFieldWriter >> writeText: aString [
	"Encode only the words that need it, when the spaces between them are simple."

	| words |
	aString ifEmpty: [ ^ self ].
	words := aString splitOn: Character space.
	(words anySatisfy: [ :each | each isEmpty ]) ifTrue: [ ^ self putEncoded: aString ].
	self group: words do: [ :group :isEncoded |
			isEncoded
				ifTrue: [ self putEncoded: (String space join: group) ]
				ifFalse: [ group do: [ :each | self putWord: each ] ] ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeValue: aString parameters: aDictionary [

	(self class isValue: aString) ifFalse: [ EmailInvalidValue signal: 'This cannot be the value of a field with parameters: ' , aString printString ].
	self putWord: aString , (self suffixAfter: 0 of: aDictionary size).
	aDictionary keys doWithIndex: [ :key :index |
			self
				writeParameter: key
				value: (self class withoutLineBreaks: (aDictionary at: key))
				suffix: (self suffixAfter: index of: aDictionary size) ]
]

{ #category : 'writing' }
EmailFieldWriter >> writeWords: aString [
	"The words are separated by white space, and are not encoded."

	aString substrings do: [ :each | self putWord: each ]
]
