"
I know the boundaries of the multiparts that are open while a message is read, and find the one that a line has.

A line is a delimiter when it starts with `--` and a boundary, and then has its end, a white space, or `--`. RFC 2046, 5.1.1 says that the rest of the line does not count. When two boundaries fit, the longest one is right: `--a b` is for `a b`, not for `a`.

I read a line only once, whatever the number of open boundaries: I compute a hash of its start, one byte after the other, and look it up at each length that a boundary has.

```smalltalk
| message |
message := EmailMessage fromString: (String crlf join: #( 'Content-Type: multipart/mixed; boundary=""a b""' '' '--a b' '' 'One' '--a c' '--a b--' )).
message parts size. ""1""
message parts first text lines last. ""'--a c'""
```
"
Class {
	#name : 'EmailBoundaryTable',
	#superclass : 'Object',
	#instVars : [
		'longest',
		'isClosing',
		'bodiesByLength'
	],
	#category : 'Email-Reading',
	#package : 'Email',
	#tag : 'Reading'
}

{ #category : 'adding' }
EmailBoundaryTable >> add: aMultipartBody [
	"When a multipart inside another one has the same boundary, the lines belong to the outer one: RFC 2046, 5.1.2. So I keep the first."

	| boundary bodies |
	boundary := aMultipartBody boundaryBytes.
	bodies := bodiesByLength at: boundary size ifAbsentPut: [ Dictionary new ].
	bodies at: (self hashOf: boundary) ifAbsentPut: [ aMultipartBody ].
	longest := longest max: boundary size
]

{ #category : 'accessing' }
EmailBoundaryTable >> bodiesDelimitedBy: aLineReader do: aBlock [
	"Give each multipart whose delimiter the line can be to aBlock, the one with the longest boundary last. When a program changes one of these boundaries, the line is still a delimiter of the others."

	| hash |
	longest = 0 ifTrue: [ ^ self ].
	((aLineReader byteAt: 0) = 45 and: [ (aLineReader byteAt: 1) = 45 ]) ifFalse: [ ^ self ].
	hash := 0.
	1 to: longest do: [ :length |
			| byte |
			(byte := aLineReader byteAt: length + 1) < 0 ifTrue: [ ^ self ].
			hash := self hash: hash with: byte.
			(self bodyWithHash: hash length: length) ifNotNil: [ :body |
				(self isDelimiter: aLineReader of: body) ifTrue: [ aBlock value: body ] ] ]
]

{ #category : 'accessing' }
EmailBoundaryTable >> bodyDelimitedBy: aLineReader [
	"The multipart whose delimiter the line is, or nil. #isClosing then tells which of the two delimiters it is."

	| found |
	self bodiesDelimitedBy: aLineReader do: [ :body | found := body ].
	^ found
]

{ #category : 'private' }
EmailBoundaryTable >> bodyWithHash: aHash length: aLength [

	^ bodiesByLength at: aLength ifPresent: [ :bodies | bodies at: aHash ifAbsent: [ nil ] ] ifAbsent: [ nil ]
]

{ #category : 'private' }
EmailBoundaryTable >> hash: aHash with: aByte [
	"The product stays a small integer."

	^ aHash * 257 + aByte \\ 1125899906842597
]

{ #category : 'private' }
EmailBoundaryTable >> hashOf: aByteArray [

	^ aByteArray inject: 0 into: [ :hash :byte | self hash: hash with: byte ]
]

{ #category : 'initialization' }
EmailBoundaryTable >> initialize [

	super initialize.
	bodiesByLength := Dictionary new.
	longest := 0.
	isClosing := false
]

{ #category : 'accessing' }
EmailBoundaryTable >> isClosing [
	"Whether the line that was found last is the one after the last part."

	^ isClosing
]

{ #category : 'private' }
EmailBoundaryTable >> isDelimiter: aLineReader of: aMultipartBody [
	"The boundary is there. Look at what follows it."

	| boundary byte |
	boundary := aMultipartBody boundaryBytes.
	1 to: boundary size do: [ :index | (aLineReader byteAt: index + 1) = (boundary at: index) ifFalse: [ ^ false ] ].
	byte := aLineReader byteAt: boundary size + 2.
	(byte = -1 or: [ byte = 32 or: [ byte = 9 ] ]) ifTrue: [
			isClosing := false.
			^ true ].
	(byte = 45 and: [ (aLineReader byteAt: boundary size + 3) = 45 ]) ifTrue: [
			isClosing := true.
			^ true ].
	^ false
]

{ #category : 'removing' }
EmailBoundaryTable >> remove: aMultipartBody [

	| length bodies hash |
	length := aMultipartBody boundaryBytes size.
	bodies := bodiesByLength at: length ifAbsent: [ ^ self ].
	hash := self hashOf: aMultipartBody boundaryBytes.
	(bodies at: hash ifAbsent: [ ^ self ]) == aMultipartBody ifFalse: [ ^ self ].
	bodies removeKey: hash.
	bodies isEmpty ifFalse: [ ^ self ].
	bodiesByLength removeKey: length.
	length = longest ifTrue: [ longest := bodiesByLength keys inject: 0 into: [ :max :each | max max: each ] ]
]
