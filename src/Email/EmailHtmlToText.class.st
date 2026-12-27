"
I make a plain text of a page, for a message that has no text. I know the elements that start a new line, and drop scripts, styles and all other marks.

```smalltalk
EmailHtmlToText convert: '<p>Caf&eacute; &amp; tea</p><script>x()</script>'. ""'Café & tea'""
```

The lines of the text end with the line end of Pharo.

"
Class {
	#name : 'EmailHtmlToText',
	#superclass : 'EmailHtmlScanner',
	#instVars : [
		'output',
		'isSpacePending',
		'newLines',
		'preDepth'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'converting' }
EmailHtmlToText class >> convert: aString [

	^ (self new setInput: aString) convert
]

{ #category : 'converting' }
EmailHtmlToText class >> escape: aString on: aStream [
	"Write a text so that a page shows it as it is."

	aString do: [ :each |
			('<>&"' includes: each)
				ifTrue: [ (aStream << '&' << (#( 'lt' 'gt' 'amp' 'quot' ) at: ('<>&"' indexOf: each))) << ';' ]
				ifFalse: [ aStream nextPut: each ] ]
]

{ #category : 'converting' }
EmailHtmlToText >> convert [

	self scan.
	^ output contents
]

{ #category : 'initialization' }
EmailHtmlToText >> setInput: aString [

	super setInput: aString.
	output := WriteStream on: String new.
	isSpacePending := false.
	newLines := 0.
	preDepth := 0
]

{ #category : 'hooks' }
EmailHtmlToText >> useElement: aName isEnd: aBoolean attributes: start to: end [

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
	aName = 'img' ifTrue: [
		self attributesFrom: start to: end do: [ :name :from :to | name = 'alt' ifTrue: [ self useText: from to: to ] ] ]
]

{ #category : 'hooks' }
EmailHtmlToText >> useText: start to: end [

	self writeText: (self decodeEntities: (input copyFrom: start to: end))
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
