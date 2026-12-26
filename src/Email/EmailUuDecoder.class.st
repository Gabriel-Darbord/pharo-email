"
I decode uuencode, which mail used before base64. The data is between a line `begin 644 name` and a line `end`. My `place` is #before, #inside or #after the data.

```smalltalk
| lines |
lines := String crlf join: #( 'begin 644 hello.txt' '%2&5L;&\' '`' 'end' '' ).
(EmailContentDecoder decode: lines asByteArray encoding: 'x-uuencode') asString. ""'Hello'""
```
"
Class {
	#name : 'EmailUuDecoder',
	#superclass : 'EmailContentDecoder',
	#instVars : [
		'rest',
		'place'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailUuDecoder class >> names [

	^ #( 'x-uuencode' 'uuencode' 'x-uue' 'uue' )
]

{ #category : 'decoding' }
EmailUuDecoder >> decodeBlock: aByteArray [
	"A line of uuencode is short. When there is no line end for long, the start of the line is dropped."

	| bytes start end |
	bytes := rest , aByteArray.
	start := 1.
	[ (end := bytes indexOf: 10 startingAt: start) > 0 ] whileTrue: [
			self decodeLine: (bytes copyFrom: start to: end - 1).
			start := end + 1 ].
	rest := bytes copyFrom: start to: bytes size.
	rest size > 1000 ifFalse: [ ^ self ].
	self fault: #invalidUuencode.
	rest := #[  ]
]

{ #category : 'private' }
EmailUuDecoder >> decodeData: aByteArray [
	"The first character gives the number of bytes. Then 4 characters give 3 bytes. White space at the end of the line can be lost, so what is missing counts as 0."

	| bytes size |
	size := aByteArray first - 32 bitAnd: 63.
	bytes := ByteArray new: size + 2 // 3 * 3.
	1 to: size by: 3 do: [ :index |
			| bits |
			bits := 0.
			0 to: 3 do: [ :offset |
			bits := (bits bitShift: 6) + ((aByteArray at: index - 1 // 3 * 4 + 2 + offset ifAbsent: [ 32 ]) - 32 bitAnd: 63) ].
			bytes
				at: index put: (bits bitShift: -16);
				at: index + 1 put: ((bits bitShift: -8) bitAnd: 255);
				at: index + 2 put: (bits bitAnd: 255) ].
	output next: size putAll: bytes startingAt: 1
]

{ #category : 'private' }
EmailUuDecoder >> decodeLine: aByteArray [

	| line |
	line := (aByteArray isNotEmpty and: [ aByteArray last = 13 ])
		        ifTrue: [ aByteArray allButLast ]
		        ifFalse: [ aByteArray ].
	place == #before ifTrue: [ ^ (line beginsWith: 'begin ' asByteArray) ifTrue: [ place := #inside ] ].
	(place == #after or: [ line isEmpty ]) ifTrue: [ ^ self ].
	line asString trimRight = 'end'
		ifTrue: [ place := #after ]
		ifFalse: [ self decodeData: line ]
]

{ #category : 'decoding' }
EmailUuDecoder >> finish [

	self decodeLine: rest.
	place == #after ifFalse: [ self fault: #invalidUuencode ]
]

{ #category : 'initialization' }
EmailUuDecoder >> initialize [

	super initialize.
	rest := #[  ].
	place := #before
]
