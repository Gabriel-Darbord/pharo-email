"
I am the body of a multipart: parts with a delimiter line before each, and one after the last.

The preamble is the text before the first delimiter, and the epilogue the text after the last one. A reader of mail does not show them. Both are segments, or nil when they are absent.

My segment is what I was read from. It is nil when I am new, or when a part was added or removed: I then write all delimiters again.

```smalltalk
| message |
message := EmailMessage fromString: (String crlf join: #( 'Content-Type: multipart/mixed; boundary=b' '' 'A note' '--b' '' 'One' '--b--' )).
message body preamble bytes asString. ""'A note'""
message body parts size. ""1""
```
"
Class {
	#name : 'EmailMultipartBody',
	#superclass : 'EmailBody',
	#instVars : [
		'parts',
		'boundary',
		'preamble',
		'epilogue',
		'segment'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailMultipartBody class >> boundary: aString parts: aCollection [
	"A new body. The boundary must not be in the parts."

	| new |
	new := self new setBoundary: aString segment: nil.
	aCollection do: [ :each | new parts add: each ].
	^ new
]

{ #category : 'instance creation' }
EmailMultipartBody class >> boundary: aString segment: aSegment [
	"A body that is read. The segment starts where I start."

	^ self new setBoundary: aString segment: aSegment
]

{ #category : 'reading' }
EmailMultipartBody >> addPart: aPart [

	parts add: aPart.
	aPart parent: part
]

{ #category : 'accessing' }
EmailMultipartBody >> boundary [

	^ boundary
]

{ #category : 'accessing' }
EmailMultipartBody >> boundaryBytes [

	^ boundary utf8Encoded
]

{ #category : 'accessing' }
EmailMultipartBody >> encodedSegment [

	^ segment
]

{ #category : 'accessing' }
EmailMultipartBody >> epilogue [
	"The text after the last part, as a segment, or nil."

	^ (epilogue isNil or: [ epilogue isEmpty ]) ifFalse: [ epilogue ]
]

{ #category : 'testing' }
EmailMultipartBody >> isClosed [
	"Whether the delimiter after the last part was read."

	^ epilogue isNotNil
]

{ #category : 'private' }
EmailMultipartBody >> isLineEndAt: anOffset [

	^ anOffset >= segment stop or: [ #[ 10 13 ] includes: (segment source copyFrom: anOffset to: anOffset + 1) first ]
]

{ #category : 'testing' }
EmailMultipartBody >> isMultipart [

	^ true
]

{ #category : 'private' }
EmailMultipartBody >> keepTextsOf: aBody [
	"I stand for aBody, which had other parts."

	preamble := aBody preamble.
	epilogue := aBody epilogue
]

{ #category : 'initialization' }
EmailMultipartBody >> part: aPart [

	super part: aPart.
	parts do: [ :each | each parent: aPart ]
]

{ #category : 'accessing' }
EmailMultipartBody >> parts [

	^ parts
]

{ #category : 'accessing' }
EmailMultipartBody >> preamble [
	"The text before the first part, as a segment, or nil."

	^ preamble
]

{ #category : 'reading' }
EmailMultipartBody >> readDelimiterFrom: aLineReader [
	"What is before the first delimiter is the preamble. The line end before a delimiter belongs to the delimiter."

	(parts isEmpty and: [ aLineReader start > segment start ]) ifFalse: [ ^ self ].
	preamble := EmailSegment source: segment source start: segment start stop: segment start.
	preamble stop: aLineReader previousStop
]

{ #category : 'reading' }
EmailMultipartBody >> readLastDelimiterFrom: aLineReader [

	self readDelimiterFrom: aLineReader.
	epilogue := EmailSegment source: segment source start: aLineReader next stop: aLineReader next
]

{ #category : 'reading' }
EmailMultipartBody >> readWith: aReader [

	aReader openMultipart: self
]

{ #category : 'initialization' }
EmailMultipartBody >> setBoundary: aString segment: aSegment [

	boundary := aString.
	segment := aSegment.
	parts := OrderedCollection new: 2
]

{ #category : 'reading' }
EmailMultipartBody >> stop: anOffset [
	"When no delimiter came, all of me is before the first part."

	segment stop: anOffset.
	self isClosed ifTrue: [ ^ epilogue stop: anOffset ].
	(parts isEmpty and: [ segment isNotEmpty ]) ifTrue: [
		preamble := EmailSegment source: segment source start: segment start stop: segment stop ]
]

{ #category : 'contents' }
EmailMultipartBody >> writeContentOn: aBinaryStream onFault: aBlock [
	"A multipart has no content of its own."

	self writeWith: (EmailWriter on: aBinaryStream lineEnd: part lineEnd)
]

{ #category : 'writing' }
EmailMultipartBody >> writeNewWith: aWriter [

	preamble ifNotNil: [
			aWriter
				copy: preamble;
				newLine ].
	parts
		do: [ :each |
				aWriter
					nextPutAll: '--';
					nextPutAll: boundary utf8Encoded;
					newLine.
				each writeWith: aWriter ]
		separatedBy: [ aWriter newLine ].
	aWriter
		newLine;
		nextPutAll: '--';
		nextPutAll: boundary utf8Encoded;
		nextPutAll: '--';
		newLine.
	epilogue ifNotNil: [ aWriter copy: epilogue ]
]

{ #category : 'writing' }
EmailMultipartBody >> writeReadWith: aWriter [
	"Copy what is between the parts."

	| offset |
	offset := segment start.
	parts do: [ :each |
			aWriter copy: segment source from: offset to: each segment start.
			each writeWith: aWriter.
			offset := each segment stop.
			(each isChanged and: [ (self isLineEndAt: offset) not ]) ifTrue: [ aWriter newLine ] ].
	aWriter copy: segment source from: offset to: segment stop
]

{ #category : 'writing' }
EmailMultipartBody >> writeWith: aWriter [

	segment ifNil: [ self writeNewWith: aWriter ] ifNotNil: [ self writeReadWith: aWriter ]
]
