"
I am the public key that checks the signatures of a domain. The program gives me: I do not ask the DNS. A program that has a DNS client gives the text of the TXT record whose name EmailSignature>>#keyName tells:

```smalltalk
| key |
key := EmailPublicKey fromRecord: 'v=DKIM1; k=rsa; p='.
key isRevoked. ""true""
```

A key can also come from a file, as `openssl rsa -pubout` writes it:

```smalltalk
EmailPublicKey fromPem: 'key.pem' asFileReference contents
```

I signal an EmailInvalidValue when the text has no key that I can use.
"
Class {
	#name : 'EmailPublicKey',
	#superclass : 'EmailRsaKey',
	#instVars : [
		'tags'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailPublicKey class >> fromRecord: aString [
	"The key in the text of a TXT record: RFC 6376, 3.6.1. A DNS client may give the text in pieces: join them first."

	| tags bytes |
	tags := EmailTagList from: aString.
	(tags at: 'v' ifAbsent: [ 'DKIM1' ]) = 'DKIM1' ifFalse: [ EmailInvalidValue signal: 'This is not the record of a DKIM key' ].
	(tags at: 'k' ifAbsent: [ 'rsa' ]) = 'rsa' ifFalse: [ EmailInvalidValue signal: ('Keys of the type {1} are not supported' format: { (tags at: 'k') }) ].
	((tags at: 'h') isNil or: [ (tags wordsAt: 'h') includes: 'sha256' ]) ifFalse: [ EmailInvalidValue signal: 'The key is not for SHA-256' ].
	((tags at: 's') isNil or: [ (tags wordsAt: 's') includesAny: #( '*' 'email' ) ]) ifFalse: [ EmailInvalidValue signal: 'The key is not for mail' ].
	(tags at: 'p') ifNil: [ EmailInvalidValue signal: 'The record has no key' ].
	bytes := tags bytesAt: 'p'.
	^ (bytes isEmpty
		   ifTrue: [ self new ]
		   ifFalse: [ self fromBytes: bytes ]) setTags: tags
]

{ #category : 'testing' }
EmailPublicKey >> isForSubdomains [
	"Whether a signature can name somebody of a domain under the one of the key."

	^ tags isNil or: [ ((tags wordsAt: 't') includes: 's') not ]
]

{ #category : 'testing' }
EmailPublicKey >> isRevoked [
	"Whether the owner of the domain withdrew me: the record is there, without a key."

	^ modulus isNil
]

{ #category : 'testing' }
EmailPublicKey >> isSignature: aByteArray of: anotherByteArray [
	"Whether the first bytes are the signature of the second ones."

	| number |
	aByteArray size = self byteCount ifFalse: [ ^ false ].
	number := self integerFrom: aByteArray.
	^ number < modulus and: [ (number raisedTo: exponent modulo: modulus) = (self encode: anotherByteArray) ]
]

{ #category : 'testing' }
EmailPublicKey >> isTest [
	"Whether the owner of the domain only tries DKIM. A signature that fails then means nothing."

	^ tags isNotNil and: [ (tags wordsAt: 't') includes: 'y' ]
]

{ #category : 'initialization' }
EmailPublicKey >> readFrom: aDerReader [
	"The two numbers are alone, or inside a value that tells the algorithm (RFC 5280, 4.1.2.7)."

	| reader |
	reader := aDerReader.
	(reader nextIs: 16r30) ifTrue: [
			reader skipRsaAlgorithm.
			reader := (EmailDerReader on: (reader next: 3) allButFirst) nextSequence ].
	modulus := reader nextInteger.
	exponent := reader nextInteger.
	self checkSize
]

{ #category : 'initialization' }
EmailPublicKey >> setModulus: aNumber exponent: anotherNumber [

	modulus := aNumber.
	exponent := anotherNumber
]

{ #category : 'initialization' }
EmailPublicKey >> setTags: aTagList [

	tags := aTagList
]
