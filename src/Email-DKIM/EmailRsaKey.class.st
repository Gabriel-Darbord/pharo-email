"
I am one half of a pair of RSA keys: EmailPublicKey checks signatures, and EmailPrivateKey makes them. Both use RSASSA-PKCS1-v1_5 with SHA-256 (RFC 8017), which DKIM calls `rsa-sha256`.

```smalltalk
EmailRsaKey pemContents: '-----BEGIN PUBLIC KEY-----
AAEC
-----END PUBLIC KEY-----'. ""#[0 1 2]""
```
"
Class {
	#name : 'EmailRsaKey',
	#superclass : 'Object',
	#instVars : [
		'modulus',
		'exponent'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailRsaKey class >> fromBytes: aByteArray [

	^ self new readFrom: (EmailDerReader on: aByteArray) nextSequence
]

{ #category : 'instance creation' }
EmailRsaKey class >> fromPem: aString [

	^ self fromBytes: (self pemContents: aString)
]

{ #category : 'instance creation' }
EmailRsaKey class >> pemContents: aString [
	"The bytes in a file of the form PEM: base64 between a line BEGIN and a line END."

	| lines start stop |
	lines := aString lines collect: [ :each | each trimBoth ].
	start := lines findFirst: [ :each | each beginsWith: '-----BEGIN ' ].
	stop := lines findFirst: [ :each | each beginsWith: '-----END ' ].
	(start > 0 and: [ stop > start ]) ifFalse: [ EmailInvalidValue signal: 'This is not a file of the form PEM' ].
	^ EmailContentDecoder
		  decode: ('' join: (lines copyFrom: start + 1 to: stop - 1)) asByteArray
		  encoding: 'base64'
		  onFault: [ :kind | EmailInvalidValue signal: 'The key is not base64. A key with a password cannot be read' ]
]

{ #category : 'private' }
EmailRsaKey >> byteCount [
	"The number of bytes of a signature."

	^ self size + 7 // 8
]

{ #category : 'private' }
EmailRsaKey >> checkSize [
	"RFC 8301, 3.2 forbids shorter keys. A longer one only costs time: the owner of the domain chooses it, and may be hostile."

	(self size between: 1024 and: 8192) ifFalse: [ EmailInvalidValue signal: ('A key of {1} bits is not accepted' format: { self size }) ].
	(exponent odd and: [ exponent between: 3 and: 16r1FFFFFFFF ]) ifFalse: [ EmailInvalidValue signal: 'The exponent of the key is not accepted' ]
]

{ #category : 'private' }
EmailRsaKey >> encode: aByteArray [
	"The number whose power is the signature: EMSA-PKCS1-v1_5 (RFC 8017, 9.2) of the SHA-256 of the bytes."

	| suffix encoded |
	suffix := #[ 0 16r30 16r31 16r30 16r0D 16r06 16r09 16r60 16r86 16r48 16r01 16r65 16r03 16r04 16r02 16r01 16r05 16r00 16r04 16r20 ]
	          , (SHA256 hashMessage: aByteArray).
	encoded := ByteArray new: self byteCount withAll: 255.
	encoded
		at: 1 put: 0;
		at: 2 put: 1;
		replaceFrom: encoded size - suffix size + 1 to: encoded size with: suffix startingAt: 1.
	^ self integerFrom: encoded
]

{ #category : 'private' }
EmailRsaKey >> integerFrom: aByteArray [

	^ aByteArray inject: 0 into: [ :value :byte | value * 256 + byte ]
]

{ #category : 'printing' }
EmailRsaKey >> printOn: aStream [
	"Never show what is in a private key."

	super printOn: aStream.
	modulus ifNotNil: [ aStream << ' ('; print: self size; << ' bits)' ]
]

{ #category : 'initialization' }
EmailRsaKey >> readFrom: aDerReader [

	self subclassResponsibility
]

{ #category : 'accessing' }
EmailRsaKey >> size [
	"The number of bits."

	^ modulus highBit
]
