"
I am the address of a mailbox, and the name of who has it.

```smalltalk
| address |
address := EmailAddress fromString: '=?utf-8?Q?Ren=C3=A9?= Roe <rene@example.org>'.
address displayName. ""'René Roe'""
address address. ""'rene@example.org'""
address localPart. ""'rene'""
address domain. ""'example.org'""
```

The name is nil when there is none. The domain is nil when it is missing, as in `<MAILER-DAEMON>`. Two addresses are equal when their names, local parts and domains are. Domains are compared without case.
"
Class {
	#name : 'EmailAddress',
	#superclass : 'Object',
	#instVars : [
		'displayName',
		'localPart',
		'domain'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'instance creation' }
EmailAddress class >> displayName: aStringOrNil localPart: localPart domain: domainOrNil [

	^ self new setDisplayName: aStringOrNil localPart: localPart domain: domainOrNil
]

{ #category : 'instance creation' }
EmailAddress class >> fromString: aString [
	"The first address in aString, or nil."

	^ (EmailAddressParser parse: aString)
		  ifEmpty: [ nil ]
		  ifNotEmpty: [ :entries | entries first addresses ifEmpty: [ nil ] ifNotEmpty: [ :all | all first ] ]
]

{ #category : 'comparing' }
EmailAddress >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self species = anObject species ifFalse: [ ^ false ].
	^ displayName = anObject displayName and: [
		  localPart = anObject localPart and: [
			  domain = anObject domain or: [ domain isNotNil and: [ domain sameAs: anObject domain ] ] ] ]
]

{ #category : 'accessing' }
EmailAddress >> address [
	"The address without the name, as it is written in a message. It is empty for `<>`."

	(localPart isEmpty and: [ domain isNil ]) ifTrue: [ ^ '' ].
	^ String streamContents: [ :stream |
			  self isDotAtom
				  ifTrue: [ stream nextPutAll: localPart ]
				  ifFalse: [ EmailHeaderScanner quote: localPart on: stream ].
			  domain ifNotNil: [ stream << '@' << domain ] ]
]

{ #category : 'accessing' }
EmailAddress >> addresses [
	"A group answers several."

	^ { self }
]

{ #category : 'accessing' }
EmailAddress >> checkedAddress [
	"The address without the name. Signal an error when it cannot be in a command or in a field."

	self isValid ifFalse: [ EmailInvalidValue signal: 'This is not an address: ' , self address printString ].
	^ self address
]

{ #category : 'accessing' }
EmailAddress >> displayName [

	^ displayName
]

{ #category : 'accessing' }
EmailAddress >> domain [

	^ domain
]

{ #category : 'testing' }
EmailAddress >> hasValidDomain [
	"Words with a dot between them, or the number of a computer in brackets, such as [192.0.2.1]: RFC 5322, 3.4.1."

	domain ifNil: [ ^ false ].
	(domain size > 2 and: [ domain first = $[ and: [ domain last = $] ] ]) ifTrue: [
			^ (domain copyFrom: 2 to: domain size - 1) noneSatisfy: [ :each |
				  each asInteger < 33 or: [ each asInteger = 127 or: [ '<>()@,;\"[]' includes: each ] ] ] ].
	^ (domain splitOn: $.) allSatisfy: [ :word | word isNotEmpty and: [ EmailHeaderScanner isAtom: word ] ]
]

{ #category : 'comparing' }
EmailAddress >> hash [

	^ localPart hash
]

{ #category : 'testing' }
EmailAddress >> isDotAtom [
	"Whether the local part needs no quotes: RFC 5322, 3.2.3."

	^ (localPart splitOn: $.) allSatisfy: [ :word | word isNotEmpty and: [ EmailHeaderScanner isAtom: word ] ]
]

{ #category : 'testing' }
EmailAddress >> isValid [
	"Whether I have both parts, a domain that follows the standard, and no character that would end the address."

	^ self hasValidDomain and: [
		  localPart isNotEmpty and: [ localPart noneSatisfy: [ :each | each asInteger < 32 or: [ each asInteger = 127 ] ] ] ]
]

{ #category : 'accessing' }
EmailAddress >> localPart [
	"What is before the @, without quotes."

	^ localPart
]

{ #category : 'printing' }
EmailAddress >> printOn: aStream [

	super printOn: aStream.
	aStream << ' ('.
	displayName ifNotNil: [ aStream << displayName << ' ' ].
	aStream << '<' << self address << '>)'
]

{ #category : 'initialization' }
EmailAddress >> setDisplayName: aStringOrNil localPart: aLocalPart domain: domainOrNil [

	displayName := aStringOrNil.
	localPart := aLocalPart.
	domain := domainOrNil
]

{ #category : 'writing' }
EmailAddress >> writeWith: aFieldWriter suffix: aString [

	aFieldWriter writeAddress: self suffix: aString
]
