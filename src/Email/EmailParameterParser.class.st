"
I read a value with parameters, and answer an EmailParameterizedValue.

I accept a missing semicolon, a value with spaces and without quotes, and a backslash in the name of a file: `""C:\new.txt""` keeps its backslash, because programs that write this do not know that a backslash has a meaning there.

`pieces` has, for each name, the pieces of its value by number (RFC 2231, 3). A value in one piece has the number 0.

```smalltalk
(EmailParameterParser parse: 'attachment; filename*0=""long ""; filename*1=name.txt') at: 'filename'. ""'long name.txt'""
```
"
Class {
	#name : 'EmailParameterParser',
	#superclass : 'EmailHeaderScanner',
	#instVars : [
		'value',
		'pieces'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'private' }
EmailParameterParser >> addPiece: aString named: aName [
	"The name can end with the number of a piece, and with a star when the text is encoded: RFC 2231, 3 and 4. The first of two texts wins."

	| isEncoded words number |
	isEncoded := aName endsWith: '*'.
	words := (isEncoded
		          ifTrue: [ aName allButLast ]
		          ifFalse: [ aName ]) splitOn: $*.
	number := isEncoded
		          ifTrue: [ 0 ]
		          ifFalse: [ self numberOfPlainText ].
	(words size = 2 and: [ words second isAllDigits and: [ words second size < 9 ] ]) ifTrue: [ number := words second asInteger ].
	(pieces at: words first ifAbsentPut: [ Dictionary new ])
		at: number
		ifPresent: [ self fault ]
		ifAbsentPut: [ aString -> isEncoded ]
]

{ #category : 'testing' }
EmailParameterParser >> canEscape: aCharacter [

	^ aCharacter = $" or: [ aCharacter = $\ ]
]

{ #category : 'private' }
EmailParameterParser >> decode: aCollection [
	"The first piece starts with the charset and the language: utf-8'en'text."

	| first words charset text bytes |
	first := aCollection first.
	words := first value
		         ifTrue: [ first key splitOn: $' ]
		         ifFalse: [ #(  ) ].
	charset := EmailCharset named: (words size > 2
			            ifTrue: [ words first ]
			            ifFalse: [ '' ]).
	charset isKnown ifFalse: [ faultBlock value: #unknownCharset ].
	text := words size > 2
		        ifTrue: [ first key allButFirst: words first size + words second size + 2 ]
		        ifFalse: [ first key ].
	bytes := ByteArray streamContents: [ :stream |
			         self writeBytesOf: text isEncoded: first value on: stream.
			         aCollection allButFirstDo: [ :piece | self writeBytesOf: piece key isEncoded: piece value on: stream ] ].
	^ charset decode: bytes ifInvalid: [ faultBlock value: #undecodableHeader ]
]

{ #category : 'accessing' }
EmailParameterParser >> faultKind [

	^ #invalidParameter
]

{ #category : 'initialization' }
EmailParameterParser >> initialize [

	super initialize.
	pieces := OrderedDictionary new
]

{ #category : 'testing' }
EmailParameterParser >> isSpaceBefore: anIndex [

	^ anIndex > 1 and: [ self isSpace: (input at: anIndex - 1) ]
]

{ #category : 'private' }
EmailParameterParser >> join: aDictionary of: aName [
	"The names of files often have encoded words, against RFC 2047. A boundary can look like one, and is not."

	| plain numbers |
	plain := aDictionary removeKey: self numberOfPlainText ifAbsent: [ nil ].
	plain := aDictionary ifEmpty: [ plain key ] ifNotEmpty: [
			         numbers := aDictionary keys asArray sort.
			         numbers last = (numbers size - 1) ifFalse: [ self fault ].
			         (aDictionary anySatisfy: [ :piece | piece value ]) ifTrue: [
				         ^ self decode: (numbers collect: [ :number | aDictionary at: number ]) ].
			         String streamContents: [ :stream | numbers do: [ :number | stream nextPutAll: (aDictionary at: number) key ] ] ].
	^ aName = 'boundary'
		  ifTrue: [ plain ]
		  ifFalse: [ EmailEncodedWordDecoder decode: plain onFault: faultBlock ]
]

{ #category : 'accessing' }
EmailParameterParser >> numberOfPlainText [
	"The number of a text that is not a piece. The pieces are better when there are both."

	^ -1
]

{ #category : 'parsing' }
EmailParameterParser >> parse [

	| parameters |
	self readValue.
	[
		self skipSeparators.
		self atEnd ] whileFalse: [ self readParameter ].
	parameters := OrderedDictionary new.
	pieces keysAndValuesDo: [ :name :texts | parameters at: name put: (self join: texts of: name) ].
	^ EmailParameterizedValue value: value asLowercase parameters: parameters
]

{ #category : 'private' }
EmailParameterParser >> readMoreText [
	"Go after the next word or comment. Answer false when it is not a part of the text."

	| start |
	start := position.
	(self peek = $( and: [ commentsAreClosed ]) ifTrue: [
			| end |
			self readComment.
			commentsAreClosed ifFalse: [
					position := start + 1.
					^ true ].
			end := position.
			self skipSpace.
			(self atEnd or: [ self peek = $; ]) ifTrue: [ ^ false ].
			position := end.
			^ true ].
	self peek = $( ifTrue: [ self skip ].
	self readUpToAny: (self valueDelimiters copyWith: $=).
	(self peek = $= and: [ position > start and: [ self isSpaceBefore: start ] ]) ifTrue: [
			self fault.
			position := start.
			^ false ].
	self readUpToAny: (self valueDelimiters copyWithout: $").
	^ true
]

{ #category : 'reading' }
EmailParameterParser >> readParameter [

	| name text |
	name := (self readUpToAny: (self valueDelimiters copyWith: $=)) asLowercase.
	self skipSpace.
	self peek = $= ifFalse: [
			self skipUnnamed.
			^ self fault ].
	self skip.
	self skipSpace.
	text := self peek = $"
		        ifTrue: [ self readQuotedString ]
		        ifFalse: [ self readUnquotedText ].
	name isEmpty
		ifTrue: [ self fault ]
		ifFalse: [ self addPiece: text named: name ]
]

{ #category : 'reading' }
EmailParameterParser >> readUnquotedText [
	"The text goes up to the semicolon. A comment at its end is not a part of it, and another parameter can start without a semicolon before it."

	^ String streamContents: [ :stream |
			  | delimiters start |
			  delimiters := self valueDelimiters copyWithout: $".
			  stream nextPutAll: (self readUpToAny: delimiters).
			  [
				  start := position.
				  self skipSpace.
				  self atEnd or: [ self peek = $; ] ] whileFalse: [
					  self readMoreText ifFalse: [ ^ stream contents ].
					  position = start ifTrue: [ self skip ].
					  stream nextPutAll: (input copyFrom: start to: position - 1) ] ]
]

{ #category : 'reading' }
EmailParameterParser >> readValue [
	"The value goes up to the first semicolon. A word with = in it is already a parameter."

	value := String streamContents: [ :stream |
			         | last |
			         [
				         self skipComments.
				         self atEnd or: [ self peek = $; ] ] whileFalse: [
					         | start isQuoted word |
					         start := position.
					         isQuoted := self peek = $".
					         word := isQuoted
						                 ifTrue: [ self readQuotedString ]
						                 ifFalse: [ self readUpToAny: self valueDelimiters ].
					         (isQuoted not and: [ word includes: $= ]) ifTrue: [
							         self fault.
							         position := start.
							         ^ value := stream contents ].
					         (last isNil or: [ last = $/ or: [ word beginsWith: '/' ] ])
						         ifFalse: [ self fault ]
						         ifTrue: [
								         stream nextPutAll: word.
								         word ifNotEmpty: [ last := word last ] ] ] ]
]

{ #category : 'reading' }
EmailParameterParser >> skipSeparators [

	[
		self skipComments.
		self peek = $; ] whileTrue: [ self skip ]
]

{ #category : 'private' }
EmailParameterParser >> skipUnnamed [
	"A word without = is not a parameter. The reader must go on, even when the word was empty."

	self peek = $" ifTrue: [ self readQuotedString ]
]

{ #category : 'accessing' }
EmailParameterParser >> valueDelimiters [

	^ String
		  with: $;
		  with: $(
		  with: $"
		  with: Character space
		  with: Character tab
]

{ #category : 'private' }
EmailParameterParser >> writeBytesOf: aString isEncoded: aBoolean on: aStream [
	"In an encoded text, %E9 is one byte."

	| bytes index |
	bytes := aString utf8Encoded.
	aBoolean ifFalse: [ ^ aStream nextPutAll: bytes ].
	index := 1.
	[ index <= bytes size ] whileTrue: [
			| byte |
			byte := (bytes at: index) = 37
				        ifTrue: [
				        EmailQuotedPrintableDecoder
					        byteFromDigits: (bytes at: index + 1 ifAbsent: [ 0 ])
					        and: (bytes at: index + 2 ifAbsent: [ 0 ]) ]
				        ifFalse: [ -1 ].
			byte < 0
				ifTrue: [
						aStream nextPut: (bytes at: index).
						index := index + 1 ]
				ifFalse: [
						aStream nextPut: byte.
						index := index + 3 ] ]
]
