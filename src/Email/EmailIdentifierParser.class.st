"
I read the identifiers of messages in Message-ID, In-Reply-To, References and Content-ID, and answer them without their angle brackets.

```smalltalk
EmailIdentifierParser parse: '<1@example.org> <2@example.org>'. ""#('1@example.org' '2@example.org')""
```

Old programs write words in In-Reply-To. I leave out a word that has no `@`. My class side writes identifiers, and refuses those that are against RFC 5322, 3.6.4.
"
Class {
	#name : 'EmailIdentifierParser',
	#superclass : 'EmailHeaderScanner',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'converting' }
EmailIdentifierParser class >> checkedIdentifier: aString [
	"Signal an error when aString cannot be in a new field."

	(self isWritable: aString) ifFalse: [
		EmailInvalidValue signal: 'This cannot be an identifier: ' , (aString printString truncateWithElipsisTo: 60) ].
	^ aString
]

{ #category : 'testing' }
EmailIdentifierParser class >> isWritable: aString [
	"Whether aString follows RFC 5322, 3.6.4, and fits on one line between angle brackets. It looks like an address."

	| address |
	address := EmailAddress displayName: nil localPart: (aString copyUpToLast: $@) domain: (aString copyAfterLast: $@).
	^ address isDotAtom and: [ address hasValidDomain and: [ aString utf8Encoded size < (EmailFieldWriter lineLimit - 2) ] ]
]

{ #category : 'converting' }
EmailIdentifierParser class >> textOf: aCollection [
	"The identifiers as they are written in a header. A field without one is wrong."

	aCollection ifEmpty: [ EmailInvalidValue signal: 'There is no identifier' ].
	^ String streamContents: [ :stream |
		  aCollection do: [ :each | stream << '<' << (self checkedIdentifier: each) << '>' ] separatedBy: [ stream space ] ]
]

{ #category : 'accessing' }
EmailIdentifierParser >> faultKind [

	^ #invalidIdentifier
]

{ #category : 'testing' }
EmailIdentifierParser >> isCorrect: aString [
	"RFC 5322, 3.6.4. In an old message, the left side can be in quotes: 4.5.4."

	| left address |
	left := aString copyUpToLast: $@.
	address := EmailAddress displayName: nil localPart: left domain: (aString copyAfterLast: $@).
	^ address hasValidDomain and: [ address isDotAtom or: [ left size > 1 and: [ left first = $" and: [ left last = $" ] ] ] ]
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
	(self isCorrect: text) ifFalse: [ self fault ].
	self peek = $>
		ifTrue: [ self skip ]
		ifFalse: [ self fault ].
	text ifNotEmpty: [ aStream nextPut: text ]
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
