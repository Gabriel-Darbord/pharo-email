"
I read the identifiers of messages in Message-ID, In-Reply-To, References and Content-ID, and answer them without their angle brackets.

```smalltalk
EmailIdentifierParser parse: '<1@example.org> <2@example.org>'. ""#('1@example.org' '2@example.org')""
```

Old programs write words in In-Reply-To. I leave out a word that has no `@`.
"
Class {
	#name : 'EmailIdentifierParser',
	#superclass : 'EmailHeaderScanner',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'converting' }
EmailIdentifierParser class >> textOf: aCollection [
	"The identifiers as they are written in a header."

	aCollection do: [ :each |
			(each isNotEmpty and: [ each allSatisfy: [ :character | character asInteger > 32 and: [ ('<>' includes: character) not ] ] ])
				ifFalse: [ EmailInvalidValue signal: 'This cannot be an identifier: ' , each printString ] ].
	^ String streamContents: [ :stream | aCollection do: [ :each | stream << '<' << each << '>' ] separatedBy: [ stream space ] ]
]

{ #category : 'accessing' }
EmailIdentifierParser >> faultKind [

	^ #invalidIdentifier
]

{ #category : 'parsing' }
EmailIdentifierParser >> parse [

	^ Array streamContents: [ :stream |
			  [
				  self skipComments.
				  self atEnd ] whileFalse: [ self readIdentifierOn: stream ] ]
]

{ #category : 'private' }
EmailIdentifierParser >> readIdentifierOn: aStream [

	| text |
	self peek = $< ifFalse: [ ^ self readWordOn: aStream ].
	self skip.
	text := (self readUpToAny: '<>') reject: [ :each | self isSpace: each ].
	self peek = $>
		ifTrue: [ self skip ]
		ifFalse: [ self fault ].
	text isEmpty
		ifTrue: [ self fault ]
		ifFalse: [ aStream nextPut: text ]
]

{ #category : 'private' }
EmailIdentifierParser >> readWordOn: aStream [

	| word |
	self fault.
	self peek = $" ifTrue: [ ^ self readQuotedString ].
	word := self readUpToAny: self wordDelimiters.
	word isEmpty ifTrue: [ ^ self skip ].
	(word includes: $@) ifTrue: [ aStream nextPut: word ]
]

{ #category : 'accessing' }
EmailIdentifierParser >> wordDelimiters [

	^ String streamContents: [ :stream |
			  stream << ' (<>,;"'.
			  stream
				  tab;
				  cr;
				  lf ]
]
