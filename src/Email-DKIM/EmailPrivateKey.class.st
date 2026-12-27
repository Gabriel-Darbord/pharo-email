"
I am the private key that signs messages. I come from a file in one of the two usual forms, `BEGIN RSA PRIVATE KEY` or `BEGIN PRIVATE KEY`. A file with a password is not read.

```smalltalk
EmailPrivateKey fromPem: 'private.pem' asFileReference contents
```

The time that I need depends on my value, because the large integers of Pharo work so. Somebody who can measure this time for many signatures could learn something about me. Do not use me in a server that signs what strangers ask for.
"
Class {
	#name : 'EmailPrivateKey',
	#superclass : 'EmailRsaKey',
	#instVars : [
		'privateExponent'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'accessing' }
EmailPrivateKey >> publicKey [

	^ EmailPublicKey new setModulus: modulus exponent: exponent
]

{ #category : 'initialization' }
EmailPrivateKey >> readFrom: aDerReader [
	"RFC 8017, A.1.2, which can be inside a value that tells the algorithm (RFC 5208, 5)."

	| reader |
	reader := aDerReader.
	reader nextInteger.
	(reader nextIs: 16r30) ifTrue: [
			reader skipRsaAlgorithm.
			reader := (EmailDerReader on: (reader next: 4)) nextSequence.
			reader nextInteger ].
	modulus := reader nextInteger.
	exponent := reader nextInteger.
	privateExponent := reader nextInteger.
	self checkSize
]

{ #category : 'signing' }
EmailPrivateKey >> signatureOf: aByteArray [
	"I check the signature before I give it: a wrong one could tell the key."

	| encoded number |
	encoded := self encode: aByteArray.
	number := encoded raisedTo: privateExponent modulo: modulus.
	(number raisedTo: exponent modulo: modulus) = encoded ifFalse: [ EmailInvalidValue signal: 'The numbers of the key do not fit each other' ].
	^ number asByteArrayOfSize: self byteCount
]
