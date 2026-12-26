"
I make a plain text of a page, for a message that has no text. I know the elements that start a new line, and drop scripts, styles and all other marks. I am not a parser of HTML: I do not build a page.

```smalltalk
EmailHtmlToText convert: '<p>Caf&eacute; &amp; tea</p><script>x()</script>'. ""'Café & tea'""
```

The lines of the text end with the line end of Pharo.
"
Class {
	#name : 'EmailHtmlToText',
	#superclass : 'Object',
	#instVars : [
		'input',
		'position',
		'output',
		'isSpacePending',
		'newLines',
		'preDepth',
		'entities',
		'commentsAreClosed'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'converting' }
EmailHtmlToText class >> convert: aString [

	^ (self new setInput: aString) convert
]

{ #category : 'accessing' }
EmailHtmlToText class >> entities [
	"The names of characters that mail uses most: those of Latin-1 from 160 on, and some others."

	| names entities |
	names := 'nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr deg plusmn sup2 sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest Agrave Aacute Acirc Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml Igrave Iacute Icirc Iuml ETH Ntilde Ograve Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml Yacute THORN szlig agrave aacute acirc atilde auml aring aelig ccedil egrave eacute ecirc euml igrave iacute icirc iuml eth ntilde ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml yacute thorn yuml'
		         substrings.
	entities := Dictionary new.
	names doWithIndex: [ :each :index | entities at: each put: 159 + index ].
	#( 'amp' 38 'lt' 60 'gt' 62 'quot' 34 'apos' 39 'ndash' 8211 'mdash' 8212 'lsquo' 8216 'rsquo' 8217 'sbquo' 8218 'ldquo' 8220
	   'rdquo' 8221 'bdquo' 8222 'bull' 8226 'hellip' 8230 'euro' 8364 'trade' 8482 'larr' 8592 'rarr' 8594 'zwnj' 8204 'zwj' 8205
	   'OElig' 338 'oelig' 339 ) pairsDo: [ :each :code | entities at: each put: code ].
	^ entities
]

{ #category : 'converting' }
EmailHtmlToText class >> escape: aString on: aStream [
	"Write a text so that a page shows it as it is."

	aString do: [ :each |
			('<>&"' includes: each)
				ifTrue: [ (aStream << '&' << (#( 'lt' 'gt' 'amp' 'quot' ) at: ('<>&"' indexOf: each))) << ';' ]
				ifFalse: [ aStream nextPut: each ] ]
]

{ #category : 'private' }
EmailHtmlToText >> attribute: aName in: aString [
	"The text of an attribute that is in quotes, or an empty text."

	| start quote end |
	start := aString
		         findString: (String streamContents: [ :stream | stream << ' ' << aName << '=' ])
		         startingAt: 1
		         caseSensitive: false.
	start = 0 ifTrue: [ ^ '' ].
	start := start + aName size + 2.
	quote := aString at: start ifAbsent: [ ^ '' ].
	(quote = $" or: [ quote = $' ]) ifFalse: [ ^ '' ].
	end := aString indexOf: quote startingAt: start + 1 ifAbsent: [ ^ '' ].
	^ self decodeEntities: (aString copyFrom: start + 1 to: end - 1)
]

{ #category : 'private' }
EmailHtmlToText >> codeOf: aString [
	"The code of the character with a name or a number, or nil."

	| isHexadecimal digits code |
	(aString beginsWith: '#') ifFalse: [ ^ entities at: aString ifAbsent: [ nil ] ].
	isHexadecimal := aString size > 1 and: [ 'xX' includes: aString second ].
	digits := aString allButFirst: (isHexadecimal
			           ifTrue: [ 2 ]
			           ifFalse: [ 1 ]).
	code := self numberFrom: digits base: (isHexadecimal
			         ifTrue: [ 16 ]
			         ifFalse: [ 10 ]).
	^ ((code between: 1 and: 16r10FFFF) and: [ (code between: 16rD800 and: 16rDFFF) not ]) ifTrue: [ code ]
]

{ #category : 'converting' }
EmailHtmlToText >> convert [

	[ position <= input size ] whileTrue: [
			| end |
			end := input indexOf: $< startingAt: position ifAbsent: [ input size + 1 ].
			self writeText: (self decodeEntities: (input copyFrom: position to: end - 1)).
			position := end.
			position <= input size ifTrue: [ self readMark ] ].
	^ output contents
]

{ #category : 'private' }
EmailHtmlToText >> decodeEntities: aString [

	| index |
	(aString includes: $&) ifFalse: [ ^ aString ].
	index := 1.
	^ String streamContents: [ :stream |
			  [ index <= aString size ] whileTrue: [
					  | end code |
					  end := (aString at: index) = $&
						         ifTrue: [ self endOfEntityIn: aString from: index ]
						         ifFalse: [ 0 ].
					  code := end = 0 ifFalse: [ self codeOf: (aString copyFrom: index + 1 to: end - 1) ].
					  code
						  ifNil: [
								  stream nextPut: (aString at: index).
								  index := index + 1 ]
						  ifNotNil: [
								  stream nextPut: (Character value: code).
								  index := end + 1 ] ] ]
]

{ #category : 'private' }
EmailHtmlToText >> endOfEntityIn: aString from: anIndex [
	"The index of the semicolon, or 0. No name in my table is long."

	anIndex + 1 to: (anIndex + 10 min: aString size) do: [ :index | (aString at: index) = $; ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'private' }
EmailHtmlToText >> numberFrom: aString base: aNumber [
	"Answer 0 when aString is not a number."

	| values |
	values := aString collect: [ :each | each asUppercase digitValue ] as: Array.
	(values allSatisfy: [ :each | each between: 0 and: aNumber - 1 ]) ifFalse: [ ^ 0 ].
	^ values inject: 0 into: [ :sum :each | sum * aNumber + each ]
]

{ #category : 'private' }
EmailHtmlToText >> readAttributes [
	"Go after the > that ends the mark. A > between quotes does not end it."

	| start quote |
	start := position.
	[ position <= input size ] whileTrue: [
			| character |
			character := input at: position.
			position := position + 1.
			quote
				ifNil: [
						character = $> ifTrue: [ ^ input copyFrom: start to: position - 2 ].
						(character = $" or: [ character = $' ]) ifTrue: [ quote := character ] ]
				ifNotNil: [ character = quote ifTrue: [ quote := nil ] ] ].
	^ input copyFrom: start to: input size
]

{ #category : 'private' }
EmailHtmlToText >> readElement [

	| start isEnd name mark |
	isEnd := (input at: position + 1) = $/.
	start := position + (isEnd
		          ifTrue: [ 2 ]
		          ifFalse: [ 1 ]).
	position := start.
	[ position <= input size and: [ (input at: position) isAlphaNumeric ] ] whileTrue: [ position := position + 1 ].
	name := (input copyFrom: start to: position - 1) asLowercase.
	mark := self readAttributes.
	(isEnd not and: [ #( 'script' 'style' 'title' ) includes: name ]) ifTrue: [ ^ self skipContentsOf: name ].
	self useElement: name isEnd: isEnd attributes: mark
]

{ #category : 'private' }
EmailHtmlToText >> readMark [
	"The position is at a <. When no name follows, it is a part of the text."

	| next |
	next := input at: position + 1 ifAbsent: [ Character space ].
	next = $! | (next = $?) ifTrue: [ ^ self skipDeclaration ].
	(next isLetter or: [ next = $/ ]) ifFalse: [
			position := position + 1.
			^ self writeText: '<' ].
	self readElement
]

{ #category : 'initialization' }
EmailHtmlToText >> setInput: aString [

	input := aString.
	position := 1.
	output := WriteStream on: String new.
	entities := self class entities.
	commentsAreClosed := true.
	isSpacePending := false.
	newLines := 0.
	preDepth := 0
]

{ #category : 'private' }
EmailHtmlToText >> skipContentsOf: aName [

	| end |
	end := input findString: '</' , aName startingAt: position caseSensitive: false.
	position := end > 0
		            ifTrue: [ (input indexOf: $> startingAt: end ifAbsent: [ input size ]) + 1 ]
		            ifFalse: [ input size + 1 ]
]

{ #category : 'private' }
EmailHtmlToText >> skipDeclaration [
	"A comment that is not closed goes up to the next >."

	| end |
	end := (commentsAreClosed and: [
		        (input at: position + 2 ifAbsent: [ nil ]) = $- and: [ (input at: position + 3 ifAbsent: [ nil ]) = $- ] ])
		       ifTrue: [ input findString: '-->' startingAt: position + 4 ]
		       ifFalse: [ -1 ].
	end = 0 ifTrue: [ commentsAreClosed := false ].
	position := end > 0
		            ifTrue: [ end + 3 ]
		            ifFalse: [ (input indexOf: $> startingAt: position ifAbsent: [ input size ]) + 1 ]
]

{ #category : 'private' }
EmailHtmlToText >> useElement: aName isEnd: aBoolean attributes: aString [

	aName = 'br' ifTrue: [ ^ newLines := newLines + 1 ].
	aName = 'pre' ifTrue: [
			preDepth := preDepth + (aBoolean
				             ifTrue: [ -1 ]
				             ifFalse: [ 1 ]) max: 0 ].
	(#( 'p' 'h1' 'h2' 'h3' 'h4' 'h5' 'h6' 'ul' 'ol' 'dl' 'pre' 'table' 'blockquote' 'hr' ) includes: aName) ifTrue: [
		^ newLines := newLines max: 2 ].
	(#( 'div' 'tr' 'li' 'dt' 'dd' 'section' 'article' 'header' 'footer' 'body' 'address' 'center' ) includes: aName) ifTrue: [
		newLines := newLines max: 1 ].
	(#( 'td' 'th' ) includes: aName) ifTrue: [ isSpacePending := true ].
	(aName = 'li' and: [ aBoolean not ]) ifTrue: [ self writeText: '- ' ].
	aName = 'img' ifTrue: [ self writeText: (self attribute: 'alt' in: aString) ]
]

{ #category : 'private' }
EmailHtmlToText >> writeCharacter: aCharacter [
	"The space of an entity &nbsp; is a normal space in a text."

	output position = 0 ifTrue: [
			isSpacePending := false.
			newLines := 0 ].
	newLines > 0
		ifTrue: [ newLines timesRepeat: [ output cr ] ]
		ifFalse: [ isSpacePending ifTrue: [ output space ] ].
	newLines := 0.
	isSpacePending := false.
	output nextPut: (aCharacter = Character nbsp
			 ifTrue: [ Character space ]
			 ifFalse: [ aCharacter ])
]

{ #category : 'private' }
EmailHtmlToText >> writeText: aString [
	"Many spaces are one, except in preformatted text."

	aString do: [ :each |
			(each isSeparator and: [ preDepth = 0 ])
				ifTrue: [ isSpacePending := true ]
				ifFalse: [ self writeCharacter: each ] ]
]
