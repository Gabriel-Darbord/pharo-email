"
I am a stream that finds which word Content-Transfer-Encoding needs for lines that are not encoded: `7bit`, `8bit` or `binary` (RFC 2045, 2.7 to 2.9). Only `binary` allows a line of more than 998 bytes, a byte 0, and a CR or LF that does not end a line.

```smalltalk
| finder |
finder := EmailEncodingFinder lineEnd: String crlf.
finder nextPutAll: 'Hello' asByteArray.
finder encoding. ""'7bit'""
finder nextPutAll: #[ 195 169 13 10 ].
finder encoding. ""'8bit'""
finder nextPutAll: (ByteArray new: 999 withAll: 97).
finder encoding. ""'binary'""
```
"
Class {
	#name : 'EmailEncodingFinder',
	#superclass : 'EmailNullStream',
	#instVars : [
		'lineEnd',
		'lineSize',
		'previous',
		'isBinary'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
EmailEncodingFinder class >> lineEnd: aString [
	"The lines that I get end with aString."

	^ self new setLineEnd: aString asByteArray
]

{ #category : 'accessing' }
EmailEncodingFinder >> encoding [

	isBinary ifTrue: [ ^ 'binary' ].
	^ isAscii
		  ifTrue: [ '7bit' ]
		  ifFalse: [ '8bit' ]
]

{ #category : 'initialization' }
EmailEncodingFinder >> initialize [

	super initialize.
	lineSize := previous := 0.
	isBinary := false
]

{ #category : 'testing' }
EmailEncodingFinder >> isWrongAfterPrevious: aByte [
	"A CR is only right before a LF, and a LF only after a CR. In a message with other line ends, the last byte of its line end is right alone."

	(previous = 13 and: [ aByte ~= 10 and: [ lineEnd last ~= 13 ] ]) ifTrue: [ ^ true ].
	^ aByte = 10 and: [ previous ~= 13 and: [ lineEnd ~= #[ 10 ] ] ]
]

{ #category : 'writing' }
EmailEncodingFinder >> nextPut: aByte [

	super nextPut: aByte.
	lineSize := aByte = lineEnd last
		            ifTrue: [ 0 ]
		            ifFalse: [ lineSize + 1 ].
	(aByte = 0 or: [ (self isWrongAfterPrevious: aByte) or: [ lineSize > 998 and: [ aByte ~= 13 ] ] ]) ifTrue: [ isBinary := true ].
	previous := aByte.
	^ aByte
]

{ #category : 'writing' }
EmailEncodingFinder >> nextPutAll: aByteArray [

	aByteArray do: [ :each | self nextPut: each ].
	^ aByteArray
]

{ #category : 'initialization' }
EmailEncodingFinder >> setLineEnd: aByteArray [

	lineEnd := aByteArray
]
