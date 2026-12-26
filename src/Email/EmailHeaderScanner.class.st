"
I read the pieces that the values of fields are made of: white space, comments, quoted strings and words. My subclasses read addresses, parameters, dates and identifiers with them.

I accept what is not finished: a quoted string or a comment without an end goes up to the end of the value.

```smalltalk
EmailHeaderScanner isAtom: 'Ana'. ""true""
EmailHeaderScanner isAtom: 'Roe, Bob'. ""false""
```
"
Class {
	#name : 'EmailHeaderScanner',
	#superclass : 'Object',
	#instVars : [
		'input',
		'position',
		'faultBlock',
		'comment',
		'commentsAreClosed'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'testing' }
EmailHeaderScanner class >> isAtom: aString [
	"Whether all characters can be in an atom: RFC 5322, 3.2.3 and RFC 6532, 3.2."

	^ aString allSatisfy: [ :each |
			  each asInteger > 127 or: [
				  (each between: $a and: $z) or: [ (each between: $A and: $Z) or: [ '0123456789!#$%&''*+-/=?^_`{|}~' includes: each ] ] ] ]
]

{ #category : 'instance creation' }
EmailHeaderScanner class >> parse: aString [

	^ self parse: aString onFault: [ :kind |  ]
]

{ #category : 'instance creation' }
EmailHeaderScanner class >> parse: aString onFault: aBlock [
	"Give the kind of each fault to aBlock."

	^ (self new setInput: aString faultBlock: aBlock) parse
]

{ #category : 'writing' }
EmailHeaderScanner class >> quote: aString on: aStream [

	aStream nextPut: $".
	aString do: [ :each |
			(each = $" or: [ each = $\ ]) ifTrue: [ aStream nextPut: $\ ].
			aStream nextPut: each ].
	aStream nextPut: $"
]

{ #category : 'testing' }
EmailHeaderScanner >> atEnd [

	^ position > input size
]

{ #category : 'testing' }
EmailHeaderScanner >> canEscape: aCharacter [
	"Whether a backslash before aCharacter has a meaning."

	^ true
]

{ #category : 'private' }
EmailHeaderScanner >> fault [

	faultBlock value: self faultKind
]

{ #category : 'accessing' }
EmailHeaderScanner >> faultKind [
	"The kind of the faults that I find."

	^ self subclassResponsibility
]

{ #category : 'testing' }
EmailHeaderScanner >> isSpace: aCharacter [

	^ aCharacter = Character space or: [
		  aCharacter = Character tab or: [ aCharacter = Character cr or: [ aCharacter = Character lf ] ] ]
]

{ #category : 'reading' }
EmailHeaderScanner >> next [

	| character |
	character := input at: position.
	position := position + 1.
	^ character
]

{ #category : 'parsing' }
EmailHeaderScanner >> parse [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
EmailHeaderScanner >> peek [
	"The next character, or nil at the end."

	^ position <= input size ifTrue: [ input at: position ]
]

{ #category : 'reading' }
EmailHeaderScanner >> readComment [
	"The position is at a parenthesis. Comments can be nested. Answer the text inside, without the backslashes."

	| depth |
	self skip.
	depth := 1.
	^ String streamContents: [ :stream |
			  [ depth > 0 and: [ self atEnd not ] ] whileTrue: [
					  | character |
					  character := self next.
					  character = $( ifTrue: [ depth := depth + 1 ].
					  character = $) ifTrue: [ depth := depth - 1 ].
					  (character = $\ and: [ self atEnd not ]) ifTrue: [ character := self next ].
					  depth > 0 ifTrue: [ stream nextPut: character ] ].
			  depth > 0 ifTrue: [
					  commentsAreClosed := false.
					  self fault ] ]
]

{ #category : 'reading' }
EmailHeaderScanner >> readQuotedString [
	"The position is at a quotation mark. Answer the text up to the next one, without the backslashes."

	self skip.
	^ String streamContents: [ :stream |
			  [ self atEnd or: [ self peek = $" ] ] whileFalse: [
					  | character |
					  character := self next.
					  (character = $\ and: [ self atEnd not and: [ self canEscape: self peek ] ]) ifTrue: [ character := self next ].
					  stream nextPut: character ].
			  self atEnd
				  ifTrue: [ self fault ]
				  ifFalse: [ self skip ] ]
]

{ #category : 'reading' }
EmailHeaderScanner >> readUpToAny: aString [
	"The text before the next character that is in aString, or before the end."

	| start |
	start := position.
	[ self atEnd or: [ aString includes: (input at: position) ] ] whileFalse: [ position := position + 1 ].
	^ input copyFrom: start to: position - 1
]

{ #category : 'initialization' }
EmailHeaderScanner >> setInput: aString faultBlock: aBlock [

	input := aString.
	faultBlock := aBlock.
	position := 1.
	commentsAreClosed := true
]

{ #category : 'reading' }
EmailHeaderScanner >> skip [

	position := position + 1
]

{ #category : 'reading' }
EmailHeaderScanner >> skipComments [
	"Skip white space and comments. The last comment stays in `comment`."

	[
		self skipSpace.
		self peek = $( ] whileTrue: [ comment := self readComment ]
]

{ #category : 'reading' }
EmailHeaderScanner >> skipSpace [

	[ self atEnd not and: [ self isSpace: (input at: position) ] ] whileTrue: [ position := position + 1 ]
]
