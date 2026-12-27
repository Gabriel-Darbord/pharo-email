"
I damage messages, as a bad program or a bad line would do: I change, remove, repeat and move bytes and lines, and put pieces in the middle that mean something in a message. The same seed gives the same damage.

```smalltalk
| damager bytes |
damager := EmailDamager seed: 112 samples: { 'Subject: Hello' asByteArray }.
bytes := damager next.
(EmailMessage fromBytes: bytes) asByteArray = bytes. ""true""
```
"
Class {
	#name : 'EmailDamager',
	#superclass : 'Object',
	#instVars : [
		'random',
		'samples'
	],
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'instance creation' }
EmailDamager class >> seed: anInteger samples: aCollection [
	"The samples are the bytes of the messages to damage."

	^ self new setSeed: anInteger samples: aCollection
]

{ #category : 'damaging' }
EmailDamager >> damage: aByteArray [

	| kind start stop |
	start := random nextInteger: aByteArray size + 1.
	stop := aByteArray size min: start + (random nextInteger: 200).
	kind := random nextInteger: 9.
	kind = 1 ifTrue: [ ^ aByteArray first: start - 1 ].
	kind = 2 ifTrue: [ ^ self replaceFrom: start to: stop in: aByteArray with: #[  ] ].
	kind = 3 ifTrue: [ ^ self replaceFrom: start to: start - 1 in: aByteArray with: (aByteArray copyFrom: start to: stop) ].
	kind = 4 ifTrue: [ ^ self replaceFrom: start to: start - 1 in: aByteArray with: self someBytes ].
	kind < 7 ifTrue: [ ^ self replaceFrom: start to: (start min: aByteArray size) in: aByteArray with: self someBytes ].
	kind = 7 ifTrue: [ ^ self replaceFrom: start to: start - 1 in: aByteArray with: self somePiece ].
	^ self damageLinesOf: aByteArray
]

{ #category : 'damaging' }
EmailDamager >> damageLinesOf: aByteArray [
	"Remove, repeat or move a line, or change its end."

	| kind start stop line rest |
	start := aByteArray indexOf: 10 startingAt: (random nextInteger: aByteArray size + 1).
	start = 0 ifTrue: [ ^ aByteArray ].
	stop := aByteArray indexOf: 10 startingAt: start + 1.
	stop = 0 ifTrue: [ stop := aByteArray size ].
	line := aByteArray copyFrom: start + 1 to: stop.
	kind := random nextInteger: 4.
	kind = 1 ifTrue: [ ^ self replaceFrom: start + 1 to: start in: aByteArray with: line ].
	kind = 2 ifTrue: [ ^ self replaceFrom: start to: start in: aByteArray with: #[ 13 ] ].
	rest := self replaceFrom: start + 1 to: stop in: aByteArray with: #[  ].
	kind = 3 ifTrue: [ ^ rest ].
	start := random nextInteger: rest size + 1.
	^ self replaceFrom: start to: start - 1 in: rest with: line
]

{ #category : 'damaging' }
EmailDamager >> next [
	"The bytes of a sample with one to eight damages."

	^ (1 to: (random nextInteger: 8)) inject: (samples at: (random nextInteger: samples size)) into: [ :bytes :each | self damage: bytes ]
]

{ #category : 'private' }
EmailDamager >> replaceFrom: start to: stop in: aByteArray with: anotherByteArray [

	^ (aByteArray first: start - 1) , anotherByteArray , (aByteArray allButFirst: stop)
]

{ #category : 'initialization' }
EmailDamager >> setSeed: anInteger samples: aCollection [

	random := Random seed: anInteger.
	samples := aCollection
]

{ #category : 'private' }
EmailDamager >> someBytes [

	^ (1 to: (random nextInteger: 5)) collect: [ :each | (random nextInteger: 256) - 1 ] as: ByteArray
]

{ #category : 'private' }
EmailDamager >> somePiece [
	"Something that has a meaning, where it is not expected."

	| pieces |
	pieces := #( ' ' ':' ';' '"' '(' '<' '\' '=' '=?' '?=' '=?utf-8?B?' '=?x?q?' '--' '&' '<!--' '%' '*0*=' 'boundary=' 'boundary=""' 'charset=utf-7'
	             'Content-Type: multipart/mixed; boundary=a' 'Content-Type: message/rfc822' 'Content-Transfer-Encoding: base64'
	             'Content-Transfer-Encoding: quoted-printable' 'From ' ).
	^ (pieces at: (random nextInteger: pieces size)) asByteArray , (#( #[  ] #[ 10 ] #[ 13 10 ] #[ 13 10 13 10 ] ) at: (random nextInteger: 4))
]
