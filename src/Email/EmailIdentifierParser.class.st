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
EmailIdentifierParser class >> checkedIdentifier: aString [
	"Signal an error when aString cannot be the identifier of something new: RFC 5322, 3.6.4. It looks like an address."

	| address |
	address := EmailAddress displayName: nil localPart: (aString copyUpToLast: $@) domain: (aString copyAfterLast: $@).
	(address isDotAtom and: [ address hasValidDomain ]) ifFalse: [
		EmailInvalidValue signal: 'This cannot be an identifier: ' , aString printString ].
	^ aString
]

{ #category : 'testing' }
EmailIdentifierParser class >> isWritable: aString [
	"Whether aString can be between angle brackets on one line. The identifier of a message of somebody else can be against the rules, and an answer names it as it is."

	^ aString isNotEmpty and: [
			  aString utf8Encoded size < (EmailFieldWriter lineLimit - 2) and: [
				  aString allSatisfy: [ :each | each asInteger > 32 and: [ each asInteger ~= 127 and: [ ('<>' includes: each) not ] ] ] ] ]
]

{ #category : 'converting' }
EmailIdentifierParser class >> textOf: aCollection [
	"The identifiers as they are written in a header."

	aCollection do: [ :each |
			(self isWritable: each) ifFalse: [
				EmailInvalidValue signal: 'This cannot be an identifier: ' , (each printString truncateWithElipsisTo: 60) ] ].
	^ String streamContents: [ :stream | aCollection do: [ :each | stream << '<' << each << '>' ] separatedBy: [ stream space ] ]
]

{ #category : 'accessing' }
EmailIdentifierParser >> faultKind [

	^ #invalidIdentifier
]

{ #category : 'testing' }
EmailIdentifierParser >> hasBothSides: aString [
	"RFC 5322, 3.6.4 asks for something before and after the @."

	| index |
	index := aString indexOf: $@.
	^ index > 1 and: [ index < aString size ]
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
	(self hasBothSides: text) ifFalse: [ self fault ].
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
