"
I write base64 in lines of 76 characters, one block of the content after the other.

```smalltalk
(EmailContentEncoder encode: 'Hello' asByteArray encoding: 'base64') asString. ""'SGVsbG8='""
```
"
Class {
	#name : 'EmailBase64Encoder',
	#superclass : 'EmailContentEncoder',
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'accessing' }
EmailBase64Encoder >> characters [

	^ #[ 65 66 67 68 69 70 71 72 73 74 75 76 77 78 79 80 81 82 83 84 85 86 87 88 89 90 97 98 99 100 101 102 103 104 105 106 107 108
	     109 110 111 112 113 114 115 116 117 118 119 120 121 122 48 49 50 51 52 53 54 55 56 57 43 47 ]
]

{ #category : 'private' }
EmailBase64Encoder >> encode: aByteArray at: anIndex into: anOutput at: aPosition [
	"Encode up to 3 bytes as 4 characters. An = stands for each byte that is missing."

	| missing bits characters |
	characters := self characters.
	missing := anIndex + 2 - aByteArray size max: 0.
	bits := (aByteArray at: anIndex) bitShift: 16.
	missing < 2 ifTrue: [ bits := bits + ((aByteArray at: anIndex + 1) bitShift: 8) ].
	missing < 1 ifTrue: [ bits := bits + (aByteArray at: anIndex + 2) ].
	anOutput
		at: aPosition put: (characters at: (bits bitShift: -18) + 1);
		at: aPosition + 1 put: (characters at: ((bits bitShift: -12) bitAnd: 63) + 1);
		at: aPosition + 2 put: (missing > 1
				 ifTrue: [ 61 ]
				 ifFalse: [ characters at: ((bits bitShift: -6) bitAnd: 63) + 1 ]);
		at: aPosition + 3 put: (missing > 0
				 ifTrue: [ 61 ]
				 ifFalse: [ characters at: (bits bitAnd: 63) + 1 ])
]

{ #category : 'encoding' }
EmailBase64Encoder >> encode: aSegment with: aWriter [
	"57 bytes make a line."

	aSegment start to: aSegment stop - 1 by: 57 * 1024 do: [ :start |
			| bytes |
			start > aSegment start ifTrue: [ aWriter newLine ].
			bytes := aSegment source copyFrom: start to: (start + (57 * 1024) min: aSegment stop).
			aWriter nextPutLines: (self encodeLines: bytes) ]
]

{ #category : 'private' }
EmailBase64Encoder >> encodeLines: aByteArray [

	| output position |
	output := ByteArray new: aByteArray size + 2 // 3 * 4 + (aByteArray size - 1 // 57 * 2).
	position := 1.
	1 to: aByteArray size by: 3 do: [ :index |
			(index > 1 and: [ index \\ 57 = 1 ]) ifTrue: [
					output
						at: position put: 13;
						at: position + 1 put: 10.
					position := position + 2 ].
			self
				encode: aByteArray
				at: index
				into: output
				at: position.
			position := position + 4 ].
	^ output
]
