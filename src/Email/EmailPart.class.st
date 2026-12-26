"
I am a part of a message: a header and a body. The body is a content, such as a text or a picture, or other parts. My subclass EmailMessage is a whole message, which is also the root of the tree.

```smalltalk
| message part |
message := EmailMessage multipart: 'mixed' parts: {
	(EmailPart text: 'Hello').
	(EmailPart content: #[ 1 2 3 ] type: 'image/png') }.
message parts size. ""2""
part := message parts second.
part contentType. ""'image/png'""
part content. ""#[1 2 3]""
```

The content of a part that was read is decoded when it is asked for, and not kept. #writeContentOn: and #saveTo: decode it block by block.

A part that nobody changed writes the bytes it was read from.
"
Class {
	#name : 'EmailPart',
	#superclass : 'Object',
	#instVars : [
		'parent',
		'header',
		'body',
		'segment',
		'isChanged',
		'faults'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'reading' }
EmailPart >> addFault: aSymbol at: anOffset [

	faults ifNil: [ faults := OrderedCollection new: 1 ].
	faults add: (EmailFault
			 kind: aSymbol
			 part: self
			 offset: anOffset
			 detail: nil)
]

{ #category : 'enumerating' }
EmailPart >> allParts [

	^ Array streamContents: [ :stream | self allPartsDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
EmailPart >> allPartsDo: aBlock [
	"Give me and all parts under me to aBlock, in the order of the source, and also those of attached messages."

	| waiting |
	waiting := OrderedCollection with: self.
	[ waiting isEmpty ] whileFalse: [
			| next |
			next := waiting removeLast.
			aBlock value: next.
			next children reverseDo: [ :each | waiting addLast: each ] ]
]

{ #category : 'converting' }
EmailPart >> asByteArray [

	^ ByteArray streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
EmailPart >> attachedMessage [
	"The message that is my content, or nil."

	^ body message
]

{ #category : 'accessing' }
EmailPart >> body [

	^ body
]

{ #category : 'accessing' }
EmailPart >> children [
	"The parts right under me, or the attached message."

	^ body children
]

{ #category : 'contents' }
EmailPart >> content [
	"The bytes of my content, decoded. I do not keep them."

	^ ByteArray streamContents: [ :stream | self writeContentOn: stream ]
]

{ #category : 'accessing' }
EmailPart >> contentTransferEncoding [
	"How the content is encoded, in lower case, such as 'base64'."

	^ (header fieldNamed: 'Content-Transfer-Encoding') ifNil: [ '7bit' ] ifNotNil: [ :field | field parameterizedValue value ]
]

{ #category : 'accessing' }
EmailPart >> contentType [
	"The type and the subtype, in lower case, such as 'text/plain'."

	^ self contentTypeValue value
]

{ #category : 'accessing' }
EmailPart >> contentTypeValue [
	"The type with its parameters. The type is the default one when the header has none, or one that cannot be read: RFC 2045, 5.2."

	| value |
	value := (header fieldNamed: 'Content-Type')
		         ifNil: [ ^ EmailParameterizedValue value: self defaultContentType parameters: OrderedDictionary new ]
		         ifNotNil: [ :field | field parameterizedValue ].
	^ (self isContentType: value value)
		  ifTrue: [ value ]
		  ifFalse: [ EmailParameterizedValue value: 'text/plain' parameters: value parameters ]
]

{ #category : 'private' }
EmailPart >> defaultContentType [
	"A part of a digest is a message: RFC 2046, 5.1.5."

	^ (parent isNotNil and: [ self isMessage not and: [ parent contentType = 'multipart/digest' ] ])
		  ifTrue: [ 'message/rfc822' ]
		  ifFalse: [ 'text/plain' ]
]

{ #category : 'accessing' }
EmailPart >> header [

	^ header
]

{ #category : 'initialization' }
EmailPart >> initialize [

	super initialize.
	isChanged := true.
	header := EmailHeader on: self
]

{ #category : 'testing' }
EmailPart >> isChanged [
	"Whether I am new, or something in me changed since I was read."

	^ isChanged
]

{ #category : 'private' }
EmailPart >> isContentType: aString [
	"Whether aString has a type and a subtype."

	| words |
	words := aString splitOn: $/.
	^ words size = 2 and: [ words noneSatisfy: [ :each | each isEmpty ] ]
]

{ #category : 'testing' }
EmailPart >> isMessage [

	^ false
]

{ #category : 'testing' }
EmailPart >> isMultipart [

	^ body isMultipart
]

{ #category : 'accessing' }
EmailPart >> lineEnd [
	"The line end of the message that I am in."

	^ parent ifNil: [ String crlf ] ifNotNil: [ parent lineEnd ]
]

{ #category : 'private' }
EmailPart >> needsBlankLine [
	"A header can stop at a boundary or at the end of the message. Then nothing follows it."

	^ segment isNil or: [ body encodedSegment isNil or: [ segment stop > header segment stop ] ]
]

{ #category : 'accessing' }
EmailPart >> parent [
	"The part that I am in, or nil. The parent of an attached message is the part that has it."

	^ parent
]

{ #category : 'accessing' }
EmailPart >> parent: aPart [

	parent := aPart
]

{ #category : 'accessing' }
EmailPart >> parts [
	"The parts right under me. It is empty when I am not a multipart."

	^ body parts
]

{ #category : 'reading' }
EmailPart >> readBody: aBody [

	body := aBody.
	body part: self
]

{ #category : 'reading' }
EmailPart >> readFrom: aSource at: anOffset [
	"The reader starts to read me."

	isChanged := false.
	segment := EmailSegment source: aSource start: anOffset stop: anOffset.
	header readFrom: aSource at: anOffset
]

{ #category : 'accessing' }
EmailPart >> segment [
	"What I was read from, or nil for a new part."

	^ segment
]

{ #category : 'reading' }
EmailPart >> stop: anOffset [
	"Answer where I stop. An empty body starts after the empty line, which can be after anOffset."

	body stop: anOffset.
	segment stop: (anOffset max: body encodedSegment stop).
	^ segment stop
]

{ #category : 'contents' }
EmailPart >> writeContentOn: aBinaryStream [
	"Write my content decoded, block by block."

	body writeContentOn: aBinaryStream onFault: [ :kind |  ]
]

{ #category : 'writing' }
EmailPart >> writeOn: aBinaryStream [
	"Write me with my header. The bytes are those that I was read from, except for what changed."

	self writeWith: (EmailWriter on: aBinaryStream lineEnd: self lineEnd)
]

{ #category : 'writing' }
EmailPart >> writeWith: aWriter [

	isChanged ifFalse: [ ^ aWriter copy: segment ].
	header writeWith: aWriter.
	self needsBlankLine ifTrue: [ aWriter newLine ].
	body writeWith: aWriter
]
