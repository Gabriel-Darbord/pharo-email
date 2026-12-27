"
I am a stream that finds the boundaries of some multiparts in what is written on me. When a new part has such a line, a reader would cut the part there. I keep only the start of one line, so a part of any size takes no memory.

```smalltalk
| message finder |
message := EmailMessage fromString: (String crlf join: #( 'Content-Type: multipart/mixed; boundary=b' '' '--b' '' 'One' '--b--' )).
finder := EmailBoundaryFinder on: { message body }.
finder nextPutAll: 'x --b' asByteArray.
finder boundaries size. ""0""
finder nextPutAll: (String crlf , '--b') asByteArray.
finder boundaries asArray. ""#('b')""
```

I answer `byteAt:` as EmailLineReader does, for EmailBoundaryTable.
"
Class {
	#name : 'EmailBoundaryFinder',
	#superclass : 'EmailNullStream',
	#instVars : [
		'table',
		'line',
		'lineSize',
		'boundaries'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
EmailBoundaryFinder class >> on: aCollection [
	"The collection has bodies of multiparts."

	^ self new setBodies: aCollection
]

{ #category : 'accessing' }
EmailBoundaryFinder >> boundaries [
	"Those that were found. What is written next starts a new line."

	self endLine.
	^ boundaries
]

{ #category : 'accessing' }
EmailBoundaryFinder >> byteAt: anIndex [
	"The byte of the line at anIndex, where the first one is at 0. Answer -1 after the end of the line."

	^ anIndex < lineSize
		  ifTrue: [ line at: anIndex + 1 ]
		  ifFalse: [ -1 ]
]

{ #category : 'private' }
EmailBoundaryFinder >> endLine [
	"A line can be a delimiter of several multiparts: `--b--x--` is one for `b--x` and for `b`."

	table bodiesDelimitedBy: self do: [ :body | boundaries add: body boundary ].
	lineSize := 0
]

{ #category : 'writing' }
EmailBoundaryFinder >> nextPut: aByte [
	"The table looks at no more bytes than those that fit in `line`."

	(aByte = 10 or: [ aByte = 13 ]) ifTrue: [
			self endLine.
			^ aByte ].
	lineSize < line size ifTrue: [
			lineSize := lineSize + 1.
			line at: lineSize put: aByte ].
	^ aByte
]

{ #category : 'writing' }
EmailBoundaryFinder >> nextPutAll: aByteArray [

	aByteArray do: [ :each | self nextPut: each ].
	^ aByteArray
]

{ #category : 'initialization' }
EmailBoundaryFinder >> setBodies: aCollection [
	"A delimiter has two hyphens before the boundary, and can have two after it."

	table := EmailBoundaryTable new.
	aCollection do: [ :each | table add: each ].
	line := ByteArray new: 4 + (aCollection inject: 0 into: [ :max :each | max max: each boundaryBytes size ]).
	lineSize := 0.
	boundaries := Set new
]
