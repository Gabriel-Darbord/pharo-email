"
I go through the marks and the texts of a page. My subclasses say what to do with each: EmailHtmlToText makes a text, and EmailPictureScanner finds the addresses of pictures. I am not a parser of HTML: I do not build a page.

A subclass has these messages:

- #useText:to: for a text between two marks;
- #useElement:isEnd:attributes:to: for a mark;
- #useStyle:to: for the contents of an element `style`.

They get places in `input`. I skip comments, scripts and the title.
"
Class {
	#name : 'EmailHtmlScanner',
	#superclass : 'Object',
	#instVars : [
		'input',
		'position',
		'commentsAreClosed',
		'entities'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'accessing' }
EmailHtmlScanner class >> entities [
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

{ #category : 'reading' }
EmailHtmlScanner >> attributesFrom: start to: end do: aBlock [
	"Give the name of each attribute in lower case to aBlock, and where its value starts and ends. A value can be in quotes or not."

	| index |
	index := start.
	[
		index := self skipSpaceFrom: index to: end.
		index <= end ] whileTrue: [
			| name valueStart valueEnd |
			name := input copyFrom: index to: (self endOfNameFrom: index to: end).
			index := self skipSpaceFrom: index + name size to: end.
			(index <= end and: [ (input at: index) = $= ])
				ifFalse: [ name isEmpty ifTrue: [ index := index + 1 ] ]
				ifTrue: [
						valueStart := self skipSpaceFrom: index + 1 to: end.
						valueEnd := self endOfValueFrom: valueStart to: end.
						index := valueEnd + 1.
						(valueStart <= end and: [ '"''' includes: (input at: valueStart) ]) ifTrue: [
								valueStart := valueStart + 1.
								index := valueEnd + 2 ].
						aBlock value: name asLowercase value: valueStart value: valueEnd ] ]
]

{ #category : 'private' }
EmailHtmlScanner >> codeOf: aString [
	"The code of the character with a name or a number, or nil."

	| isHexadecimal digits code |
	(aString beginsWith: '#') ifFalse: [ ^ self entities at: aString ifAbsent: [ nil ] ].
	isHexadecimal := aString size > 1 and: [ 'xX' includes: aString second ].
	digits := aString allButFirst: (isHexadecimal
			           ifTrue: [ 2 ]
			           ifFalse: [ 1 ]).
	code := self numberFrom: digits base: (isHexadecimal
			         ifTrue: [ 16 ]
			         ifFalse: [ 10 ]).
	^ ((code between: 1 and: 16r10FFFF) and: [ (code between: 16rD800 and: 16rDFFF) not ]) ifTrue: [ code ]
]

{ #category : 'private' }
EmailHtmlScanner >> decodeEntities: aString [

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
EmailHtmlScanner >> endOfEntityIn: aString from: anIndex [
	"The index of the semicolon, or 0. No name in my table is long."

	anIndex + 1 to: (anIndex + 10 min: aString size) do: [ :index | (aString at: index) = $; ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'private' }
EmailHtmlScanner >> endOfNameFrom: start to: end [
	"The index of the last character of the name of an attribute."

	start to: end do: [ :index |
			| character |
			character := input at: index.
			(character isSeparator or: [ '=/' includes: character ]) ifTrue: [ ^ index - 1 ] ].
	^ end
]

{ #category : 'private' }
EmailHtmlScanner >> endOfValueFrom: start to: end [
	"The index of the last character of the value, without its quotes."

	| first |
	start > end ifTrue: [ ^ end ].
	first := input at: start.
	('"''' includes: first) ifTrue: [ ^ ((input indexOf: first startingAt: start + 1 ifAbsent: [ end + 1 ]) min: end + 1) - 1 ].
	start to: end do: [ :index | (input at: index) isSeparator ifTrue: [ ^ index - 1 ] ].
	^ end
]

{ #category : 'accessing' }
EmailHtmlScanner >> entities [

	^ entities ifNil: [ entities := self class entities ]
]

{ #category : 'private' }
EmailHtmlScanner >> numberFrom: aString base: aNumber [
	"Answer 0 when aString is not a number."

	| values |
	values := aString collect: [ :each | each asUppercase digitValue ] as: Array.
	(values allSatisfy: [ :each | each between: 0 and: aNumber - 1 ]) ifFalse: [ ^ 0 ].
	^ values inject: 0 into: [ :sum :each | sum * aNumber + each ]
]

{ #category : 'private' }
EmailHtmlScanner >> readContentsOf: aName [
	"The contents of these elements are no text and have no marks."

	| end |
	end := input findString: '</' , aName startingAt: position caseSensitive: false.
	end = 0 ifTrue: [ end := input size + 1 ].
	aName = 'style' ifTrue: [ self useStyle: position to: end - 1 ].
	position := (input indexOf: $> startingAt: end ifAbsent: [ input size ]) + 1
]

{ #category : 'private' }
EmailHtmlScanner >> readElement [

	| start isEnd name |
	isEnd := (input at: position + 1) = $/.
	start := position + (isEnd
		          ifTrue: [ 2 ]
		          ifFalse: [ 1 ]).
	position := start.
	[ position <= input size and: [ (input at: position) isAlphaNumeric ] ] whileTrue: [ position := position + 1 ].
	name := (input copyFrom: start to: position - 1) asLowercase.
	self
		useElement: name
		isEnd: isEnd
		attributes: position
		to: self skipAttributes.
	(isEnd not and: [ #( 'script' 'style' 'title' ) includes: name ]) ifTrue: [ self readContentsOf: name ]
]

{ #category : 'private' }
EmailHtmlScanner >> readMark [
	"The position is at a <. When no name follows, it is a part of the text."

	| next |
	next := input at: position + 1 ifAbsent: [ Character space ].
	next = $! | (next = $?) ifTrue: [ ^ self skipDeclaration ].
	(next isLetter or: [ next = $/ ]) ifTrue: [ ^ self readElement ].
	position := position + 1.
	self useText: position - 1 to: position - 1
]

{ #category : 'reading' }
EmailHtmlScanner >> scan [

	[ position <= input size ] whileTrue: [
			| end |
			end := input indexOf: $< startingAt: position ifAbsent: [ input size + 1 ].
			self useText: position to: end - 1.
			position := end.
			position <= input size ifTrue: [ self readMark ] ]
]

{ #category : 'initialization' }
EmailHtmlScanner >> setInput: aString [

	input := aString.
	position := 1.
	commentsAreClosed := true
]

{ #category : 'private' }
EmailHtmlScanner >> skipAttributes [
	"Go after the > that ends the mark, or to the end, and answer where the attributes end. A > between quotes does not end the mark."

	| quote |
	[ position <= input size ] whileTrue: [
			| character |
			character := input at: position.
			position := position + 1.
			quote
				ifNil: [
						character = $> ifTrue: [ ^ position - 2 ].
						(character = $" or: [ character = $' ]) ifTrue: [ quote := character ] ]
				ifNotNil: [ character = quote ifTrue: [ quote := nil ] ] ].
	^ input size
]

{ #category : 'private' }
EmailHtmlScanner >> skipDeclaration [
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
EmailHtmlScanner >> skipSpaceFrom: start to: end [
	"The index of the next character that is no white space, or end + 1."

	start to: end do: [ :index | (input at: index) isSeparator ifFalse: [ ^ index ] ].
	^ end + 1
]

{ #category : 'hooks' }
EmailHtmlScanner >> useElement: aName isEnd: aBoolean attributes: start to: end [
	"There is a mark with this name in lower case. Its attributes are at these places of the input."

	self subclassResponsibility
]

{ #category : 'hooks' }
EmailHtmlScanner >> useStyle: start to: end [
	"The contents of an element `style` are at these places of the input."

	
]

{ #category : 'hooks' }
EmailHtmlScanner >> useText: start to: end [
	"There is a text at these places of the input. It can be empty."

	
]
