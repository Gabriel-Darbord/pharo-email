"
I test the keys of signatures: how they are read, and what is refused.
"
Class {
	#name : 'EmailKeyTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Signatures',
	#package : 'Email-Tests',
	#tag : 'Signatures'
}

{ #category : 'tests' }
EmailKeyTest >> testPrintsNoSecret [

	self
		assert: (EmailPrivateKey fromPem: (EmailTestFiles textOf: 'test.private')) printString
		equals: 'an EmailPrivateKey (1024 bits)'
]

{ #category : 'tests' }
EmailKeyTest >> testPrivateKeys [
	"The same kind of key in its two forms, with the record of its public key."

	{
		('test.private' -> 'test.txt').
		('2048_testkey.key' -> '2048_testkey_wo_markers.pub.txt').
		('2048_testkey_PKCS8.key' -> '2048_testkey_PKCS8.key.pub.txt') } do: [ :each |
		| private public bytes |
		private := EmailPrivateKey fromPem: (EmailTestFiles textOf: each key).
		public := EmailPublicKey fromRecord: (EmailTestFiles textOf: each value).
		bytes := private signatureOf: #[ 1 2 3 ].
		self assert: bytes size equals: public byteCount.
		self assert: (public isSignature: bytes of: #[ 1 2 3 ]).
		self assert: (private publicKey isSignature: bytes of: #[ 1 2 3 ]).
		self deny: (public isSignature: bytes of: #[ 1 2 4 ]).
		self deny: (public isSignature: bytes allButLast of: #[ 1 2 3 ]).
		self deny: (public isSignature: (ByteArray new: bytes size withAll: 255) of: #[ 1 2 3 ]) ]
]

{ #category : 'tests' }
EmailKeyTest >> testRecordTags [

	| record key |
	record := EmailTestFiles textOf: 'test.txt'.
	key := EmailPublicKey fromRecord: record.
	self assert: key size equals: 1024.
	self assert: key isForSubdomains.
	self deny: key isTest.
	self deny: key isRevoked.
	key := EmailPublicKey fromRecord: 't=y:s; ' , record.
	self deny: key isForSubdomains.
	self assert: key isTest.
	self assert: (EmailPublicKey fromRecord: 'v=DKIM1; p=') isRevoked
]

{ #category : 'tests' }
EmailKeyTest >> testRefusedPrivateKeys [

	{
		''.
		'-----BEGIN PRIVATE KEY-----'.
		'-----BEGIN PRIVATE KEY-----
AAAA
-----END PRIVATE KEY-----'.
		(EmailTestFiles textOf: 'test.private') withUnixLineEndings lines allButLast joinUsing: String lf } do: [ :each |
		self should: [ EmailPrivateKey fromPem: each ] raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailKeyTest >> testRefusedRecords [

	| key |
	key := (EmailTestFiles textOf: 'test.txt') copyAfter: $;.
	{
		''.
		'v=DKIM1'.
		'v=DKIM2; ' , key.
		'h=sha1; ' , key.
		's=other; ' , key.
		'p=x; ' , key.
		'v=DKIM1; p=***'.
		'v=DKIM1; p=€€€€'.
		'v=DKIM1; p=AAAA'.
		'v=DKIM1; p=MAA='.
		'v=DKIM1; p=MIP///8='.
		(EmailTestFiles textOf: 'badk.txt') } do: [ :each | self should: [ EmailPublicKey fromRecord: each ] raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailKeyTest >> testShortKeys [
	"A value of 512 bits, which RFC 8301 forbids."

	| bytes |
	bytes := #[ 48 71 2 65 0 ] , (ByteArray new: 64 withAll: 255) , #[ 2 1 3 ].
	bytes at: 2 put: bytes size - 2.
	self should: [ EmailPublicKey fromBytes: bytes ] raise: EmailInvalidValue whoseDescriptionIncludes: '512' description: 'the size'
]
