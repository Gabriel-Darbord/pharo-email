"
I decode base64. I skip the characters that do not belong to it, as RFC 2045, 6.8 asks, and stop at the first `=`, which ends the data. So a text that a mailing list added after the data does no harm.

```smalltalk
(EmailContentDecoder decode: 'SGVs*bG8= a note' asByteArray encoding: 'base64') asString. ""'Hello'""
```
"
Class {
	#name : 'EmailBase64Decoder',
	#superclass : 'EmailContentDecoder',
	#instVars : [
		'bits',
		'count',
		'isFinished',
		'padding'
	],
	#classInstVars : [
		'values'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailBase64Decoder class >> names [

	^ #( 'base64' 'base-64' 'x-base64' )
]

{ #category : 'private' }
EmailBase64Decoder class >> newValues [

	| table |
	table := ByteArray new: 256 withAll: 66.
	#[ 9 10 11 12 13 32 ] do: [ :byte | table at: byte + 1 put: 65 ].
	table at: $= asciiValue + 1 put: 64.
	'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' doWithIndex: [ :character :index |
		table at: character asciiValue + 1 put: index - 1 ].
	^ table
]

{ #category : 'accessing' }
EmailBase64Decoder class >> values [
	"The value of each byte: 0 to 63 for the characters of base64, 64 for =, 65 for white space, and 66 for all others."

	^ values ifNil: [ values := self newValues ]
]

{ #category : 'decoding' }
EmailBase64Decoder >> decodeBlock: aByteArray [
	"`bits` has the values of the last `count` characters, up to 3."

	| values bytes size |
	values := self class values.
	bytes := ByteArray new: aByteArray size + 3 // 4 * 3 + 3.
	size := 0.
	1 to: aByteArray size do: [ :index |
			| value |
			value := values at: (aByteArray at: index) + 1.
			(value < 64 and: [ isFinished not ])
				ifTrue: [
						bits := (bits bitShift: 6) + value.
						count := count + 1.
						count = 4 ifTrue: [
								bytes
									at: size + 1 put: (bits bitShift: -16);
									at: size + 2 put: ((bits bitShift: -8) bitAnd: 255);
									at: size + 3 put: (bits bitAnd: 255).
								size := size + 3.
								bits := count := 0 ] ]
				ifFalse: [ value = 65 ifFalse: [ self handleOther: value ] ] ].
	output next: size putAll: bytes startingAt: 1
]

{ #category : 'decoding' }
EmailBase64Decoder >> finish [
	"Two characters left give one byte and need two =, and three give two bytes and need one =."

	count = 0 ifTrue: [ ^ self ].
	self isComplete ifFalse: [ self fault: #truncatedBase64 ].
	count = 2 ifTrue: [ output nextPut: (bits bitShift: -4) ].
	count = 3 ifTrue: [
			output
				nextPut: (bits bitShift: -10);
				nextPut: ((bits bitShift: -2) bitAnd: 255) ].
	count := 0
]

{ #category : 'private' }
EmailBase64Decoder >> handleOther: aValue [
	"The character is =, does not belong to base64, or comes after the end of the data. One = more than the data needs is after the end too."

	(isFinished and: [ aValue ~= 64 or: [ self isComplete ] ]) ifTrue: [ ^ self fault: #dataAfterBase64 ].
	(aValue ~= 64 or: [ count < 2 ]) ifTrue: [ ^ self fault: #invalidBase64 ].
	isFinished := true.
	padding := padding + 1
]

{ #category : 'initialization' }
EmailBase64Decoder >> initialize [

	super initialize.
	bits := count := padding := 0.
	isFinished := false
]

{ #category : 'testing' }
EmailBase64Decoder >> isComplete [
	"Whether the last group has its 4 characters, with the = among them."

	^ count + padding = 4
]
