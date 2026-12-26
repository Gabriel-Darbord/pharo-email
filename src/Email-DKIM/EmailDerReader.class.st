"
I read the few things of DER (ITU-T X.690) that an RSA key is made of: integers, and values that have other values in them. I signal an EmailInvalidValue when the bytes are something else.

```smalltalk
| reader |
reader := EmailDerReader on: #[ 16r30 6 2 1 5 2 1 7 ].
reader := reader nextSequence.
reader nextInteger. ""5""
reader nextInteger. ""7""
```
"
Class {
	#name : 'EmailDerReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailDerReader class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'private' }
EmailDerReader >> fail [

	^ EmailInvalidValue signal: 'This is not an RSA key'
]

{ #category : 'reading' }
EmailDerReader >> next: aTag [
	"The bytes of the next value, which must have this tag."

	| size start |
	self nextByte = aTag ifFalse: [ ^ self fail ].
	size := self nextSize.
	start := position.
	position := position + size.
	position > (bytes size + 1) ifTrue: [ ^ self fail ].
	^ bytes copyFrom: start to: position - 1
]

{ #category : 'reading' }
EmailDerReader >> nextByte [

	| byte |
	byte := bytes at: position ifAbsent: [ ^ self fail ].
	position := position + 1.
	^ byte
]

{ #category : 'reading' }
EmailDerReader >> nextInteger [

	| integer |
	integer := self next: 2.
	(integer isEmpty or: [ integer first > 127 ]) ifTrue: [ ^ self fail ].
	^ integer inject: 0 into: [ :value :byte | value * 256 + byte ]
]

{ #category : 'testing' }
EmailDerReader >> nextIs: aTag [

	^ (bytes at: position ifAbsent: [ 0 ]) = aTag
]

{ #category : 'reading' }
EmailDerReader >> nextSequence [
	"A reader for the values in the next value."

	^ self class on: (self next: 16r30)
]

{ #category : 'reading' }
EmailDerReader >> nextSize [
	"One byte, or the number of the bytes that have it."

	| byte |
	byte := self nextByte.
	byte < 128 ifTrue: [ ^ byte ].
	(byte between: 129 and: 131) ifFalse: [ ^ self fail ].
	^ (1 to: byte - 128) inject: 0 into: [ :size :each | size * 256 + self nextByte ]
]

{ #category : 'initialization' }
EmailDerReader >> setBytes: aByteArray [

	bytes := aByteArray.
	position := 1
]

{ #category : 'reading' }
EmailDerReader >> skipRsaAlgorithm [
	"Go after the identifier of the algorithm, which must be rsaEncryption."

	(self nextSequence next: 6) = #[ 42 134 72 134 247 13 1 1 1 ] ifFalse: [ self fail ]
]
