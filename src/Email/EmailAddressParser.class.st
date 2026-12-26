"
I read a list of addresses, and answer the addresses and the groups in their order.

```smalltalk
(EmailAddressParser parse: 'Ana <ana@example.org>, bob@example.org (Bob)') size. ""2""
```

I accept what old and broken programs write: a route before an address, spaces around the dots, a name without quotes, a semicolon between addresses, a missing `>`. A name after the address, in a comment, is taken as the display name.

`words` are the pieces that came before the character that tells what they are.
"
Class {
	#name : 'EmailAddressParser',
	#superclass : 'EmailHeaderScanner',
	#instVars : [
		'words',
		'wordDecoder'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'reading' }
EmailAddressParser >> addressNamed: aStringOrNil localPart: aString [
	"The position is at the @, or somewhere else when there is no domain. When there are two @, the last one counts."

	| parts address |
	parts := OrderedCollection with: aString.
	[ self peek = $@ ] whileTrue: [
			self skip.
			parts add: self readDomain ].
	address := parts size = 1
		           ifTrue: [ EmailAddress displayName: aStringOrNil localPart: aString domain: nil ]
		           ifFalse: [
		           EmailAddress displayName: aStringOrNil localPart: ('@' join: parts allButLast) domain: (parts last ifEmpty: [ nil ]) ].
	(parts size = 2 and: [ address hasValidDomain ]) ifFalse: [ self fault ].
	^ address
]

{ #category : 'private' }
EmailAddressParser >> displayName [
	"The words as a text, or nil."

	^ words ifEmpty: [ nil ] ifNotEmpty: [ EmailEncodedWordDecoder decode: (String space join: words) onFault: faultBlock ]
]

{ #category : 'accessing' }
EmailAddressParser >> faultKind [

	^ #invalidAddress
]

{ #category : 'parsing' }
EmailAddressParser >> parse [

	^ Array streamContents: [ :stream |
			  [
				  self skipSeparators.
				  self atEnd ] whileFalse: [ self readEntryIfGroup: [ stream nextPut: self readGroup ] on: stream ] ]
]

{ #category : 'reading' }
EmailAddressParser >> readAngleAddress [
	"The position is at the <. A route before the address counts no more: RFC 5322, 4.4."

	| name address |
	name := self displayName.
	self skip.
	self skipComments.
	self peek = $@ ifTrue: [
			self readUpToAny: ':>'.
			self peek = $: ifTrue: [ self skip ] ].
	words removeAll.
	[
		self skipComments.
		self atEnd or: [ '@>,;' includes: self peek ] ] whileFalse: [ words add: self readWord ].
	address := self addressNamed: name localPart: ('' join: words).
	self peek = $> ifFalse: [
			self fault.
			self readUpToAny: '>,' ].
	self peek = $> ifTrue: [ self skip ].
	self skipRest.
	^ address
]

{ #category : 'reading' }
EmailAddressParser >> readBareAddress [
	"The position is at the @. The words before it are the local part, which can have spaces around its dots, and before that a name without angle brackets."

	| localPart name address |
	localPart := self removeLocalPart.
	name := self displayName.
	(localPart isEmpty or: [ name isNotNil ]) ifTrue: [ self fault ].
	comment := nil.
	address := self addressNamed: name localPart: localPart.
	self skipRest.
	^ (address displayName isNil and: [ comment isNotNil and: [ comment isNotEmpty ] ])
		  ifFalse: [ address ]
		  ifTrue: [
				  EmailAddress
					  displayName: (EmailEncodedWordDecoder decode: comment onFault: faultBlock)
					  localPart: address localPart
					  domain: address domain ]
]

{ #category : 'reading' }
EmailAddressParser >> readDomain [
	"A domain can have spaces and comments around its dots: RFC 5322, 4.4."

	^ String streamContents: [ :stream |
			  | last |
			  [
				  | word |
				  self skipComments.
				  word := self readDomainWord: last.
				  stream nextPutAll: word.
				  last := word ifEmpty: [ nil ] ifNotEmpty: [ word last ].
				  last isNotNil ] whileTrue ]
]

{ #category : 'private' }
EmailAddressParser >> readDomainWord: aCharacterOrNil [
	"The next word, when it goes on the domain after a word that ends with aCharacterOrNil. Else an empty string."

	| start |
	(aCharacterOrNil isNil or: [ aCharacterOrNil = $. or: [ self peek = $. ] ]) ifFalse: [ ^ '' ].
	self peek = $[ ifFalse: [ ^ self readUpToAny: self wordDelimiters ].
	start := position.
	self readUpToAny: ']>,'.
	self peek = $] ifTrue: [ self skip ].
	^ input copyFrom: start to: position - 1
]

{ #category : 'reading' }
EmailAddressParser >> readEntryIfGroup: aBlock on: aStream [
	"Read words up to a character that tells what they are. aBlock reads a group, whose name the words are."

	words removeAll.
	[
		self skipComments.
		self atEnd or: [ ',;' includes: self peek ] ] whileFalse: [
			self peek = $< ifTrue: [ ^ aStream nextPut: self readAngleAddress ].
			self peek = $@ ifTrue: [ ^ aStream nextPut: self readBareAddress ].
			self peek = $:
				ifTrue: [ ^ aBlock value ]
				ifFalse: [ words add: self readWord ] ].
	self readNameOnlyOn: aStream
]

{ #category : 'reading' }
EmailAddressParser >> readGroup [
	"The position is at the colon after the name."

	| name |
	name := self displayName.
	self skip.
	^ EmailAddressGroup name: (name ifNil: [ '' ]) addresses: (Array streamContents: [ :stream |
				   [
					   self skipComments.
					   comment := nil.
					   self atEnd or: [ self peek = $; ] ] whileFalse: [
						   self peek = $,
							   ifTrue: [ self skip ]
							   ifFalse: [
									   self
										   readEntryIfGroup: [
												   self fault.
												   self skip ]
										   on: stream ] ].
				   self atEnd
					   ifTrue: [ self fault ]
					   ifFalse: [ self skip ] ])
]

{ #category : 'private' }
EmailAddressParser >> readNameOnlyOn: aStream [
	"A word without a domain is a local address. Several words are nothing."

	self fault.
	words size = 1 ifTrue: [ aStream nextPut: (EmailAddress displayName: nil localPart: words first domain: nil) ]
]

{ #category : 'reading' }
EmailAddressParser >> readWord [
	"An encoded word can have any character in it, although the standard forbids it. A quotation mark without a second one is dropped: it must not hide the address after it."

	| start end |
	self peek = $" ifTrue: [
			(input indexOf: $" startingAt: position + 1 ifAbsent: [ 0 ]) > 0 ifTrue: [ ^ self readQuotedString ].
			self fault.
			self skip ].
	start := position.
	(self peek = $= and: [ (input at: position + 1 ifAbsent: [ nil ]) = $? ]) ifTrue: [
			end := wordDecoder endOfWordAt: position.
			end > 0 ifTrue: [ position := end ] ].
	self readUpToAny: self wordDelimiters.
	(position = start and: [ self atEnd not ]) ifTrue: [
			self fault.
			self skip ].
	^ input copyFrom: start to: position - 1
]

{ #category : 'private' }
EmailAddressParser >> removeLocalPart [
	"The last word, with the words before it as long as a dot joins them."

	| parts |
	parts := OrderedCollection new.
	words ifNotEmpty: [ parts add: words removeLast ].
	[ words isNotEmpty and: [ (parts first beginsWith: '.') or: [ words last endsWith: '.' ] ] ] whileTrue: [
		parts addFirst: words removeLast ].
	^ '' join: parts
]

{ #category : 'initialization' }
EmailAddressParser >> setInput: aString faultBlock: aBlock [

	super setInput: aString faultBlock: aBlock.
	words := OrderedCollection new.
	wordDecoder := EmailEncodedWordDecoder new setInput: aString faultBlock: aBlock
]

{ #category : 'private' }
EmailAddressParser >> skipRest [
	"There can be nothing but comments between an address and the next comma."

	[
		self skipComments.
		self atEnd or: [ ',;' includes: self peek ] ] whileFalse: [
			self fault.
			self readWord ]
]

{ #category : 'reading' }
EmailAddressParser >> skipSeparators [
	"Some programs write a semicolon between addresses."

	[
		self skipComments.
		self atEnd not and: [ ',;' includes: self peek ] ] whileTrue: [ self skip ].
	comment := nil
]

{ #category : 'accessing' }
EmailAddressParser >> wordDelimiters [

	^ String streamContents: [ :stream |
			  stream << ' (<>@,;:"'.
			  stream
				  tab;
				  cr;
				  lf ]
]
