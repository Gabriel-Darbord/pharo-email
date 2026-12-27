"
I find the structure of a message: the headers, and where each part starts and stops. I go through the source once and never go back. I do not decode anything, and I never fail.

```smalltalk
(EmailReader new readSource: (EmailSource bytes: 'Subject: Hello' asByteArray)) subject. ""'Hello'""
```

There is one choice. When a line of a header is not a field, the empty line after the header may be missing, or the line may be damaged. I take the first case, and the line starts the body. With #skipMalformedHeaderLines, I go on with the header:

```smalltalk
| source |
source := EmailSource bytes: 'Subject: one
this is not a field
To: ana@example.org

Hello' asByteArray.
(EmailReader new readSource: source) to. ""#()""
(EmailReader new skipMalformedHeaderLines; readSource: source) to size. ""1""
```
"
Class {
	#name : 'EmailReader',
	#superclass : 'Object',
	#instVars : [
		'lines',
		'source',
		'boundaries',
		'part',
		'isInHeader',
		'malformedLineStartsBody',
		'openBodies',
		'position',
		'message',
		'lineFaults',
		'encodedDepth'
	],
	#category : 'Email-Reading',
	#package : 'Email',
	#tag : 'Reading'
}

{ #category : 'accessing' }
EmailReader class >> encodedDepthLimit [
	"How many encoded messages can be inside each other. Each one keeps its decoded bytes, which can be nearly as many as those around it: without a limit, a short message could fill the memory."

	^ 5
]

{ #category : 'private' }
EmailReader >> abandonMultipart: aMultipartBody [
	"The last delimiter was not there."

	part
		addFault: (aMultipartBody parts isEmpty
				 ifTrue: [ #boundaryNotFound ]
				 ifFalse: [ #unclosedMultipart ])
		at: aMultipartBody encodedSegment stop.
	self closeMultipart: aMultipartBody
]

{ #category : 'private' }
EmailReader >> addLineFault: aSymbol [
	"Such a fault is often on many lines. Tell the first one."

	(lineFaults includes: aSymbol) ifTrue: [ ^ self ].
	lineFaults add: aSymbol.
	message addFault: aSymbol at: lines start
]

{ #category : 'private' }
EmailReader >> addTypeFault: aSymbol [

	part addFault: aSymbol at: (part header fieldNamed: 'Content-Type') start
]

{ #category : 'private' }
EmailReader >> checkLine [
	"The first line gives the line end of the message."

	| lineEndSize |
	lineEndSize := lines next - lines stop.
	(lines start = 0 and: [ lineEndSize > 0 ]) ifTrue: [
			message lineEnd: (lineEndSize = 2
					 ifTrue: [ String crlf ]
					 ifFalse: [ String with: lines lineEnd asCharacter ]) ].
	(lineEndSize > 0 and: [ lineEndSize ~= message lineEnd size ]) ifTrue: [ self addLineFault: #mixedLineEnds ].
	lines stop - lines start > 998 ifTrue: [ self addLineFault: #longLine ]
]

{ #category : 'private' }
EmailReader >> closeMultipart: aMultipartBody [

	openBodies removeLast.
	boundaries remove: aMultipartBody
]

{ #category : 'reading' }
EmailReader >> closePartsUpTo: aPart at: anOffset [
	"The parts inside aPart stop at anOffset. aPart is nil at the end of the message."

	| stop |
	[ isInHeader ] whileTrue: [ self startBodyAt: anOffset headerStop: anOffset ].
	stop := anOffset.
	[ part == aPart ] whileFalse: [
			stop := part stop: stop.
			(openBodies isNotEmpty and: [ openBodies last == part body ]) ifTrue: [ self abandonMultipart: part body ].
			part := part parent ]
]

{ #category : 'configuring' }
EmailReader >> encodedDepth: anInteger [
	"The source is the content of a message that is encoded, in so many encoded messages with it."

	encodedDepth := anInteger
]

{ #category : 'initialization' }
EmailReader >> initialize [

	super initialize.
	malformedLineStartsBody := true.
	encodedDepth := 0
]

{ #category : 'testing' }
EmailReader >> isBodyStart [
	"The line is not a field. A white space or a colon at its start says that it belongs to the header all the same."

	^ malformedLineStartsBody and: [ lines startsWithSpace not and: [ (lines byteAt: 0) ~= 58 ] ]
]

{ #category : 'testing' }
EmailReader >> isEncoded [

	^ #( 'base64' 'quoted-printable' ) includes: part contentTransferEncoding
]

{ #category : 'testing' }
EmailReader >> isEnvelopeLine [
	"A mailbox file has a line `From ` before each message."

	^ part isMessage and: [
		  lines start = part segment start and: [
			  (lines startsWith: 'From ' asByteArray) or: [ lines startsWith: '>From ' asByteArray ] ] ]
]

{ #category : 'private' }
EmailReader >> keepHeaderLine [

	part header addLine: (EmailHeaderLine source: source start: lines start stop: lines next)
]

{ #category : 'private' }
EmailReader >> newBodyAt: anOffset [

	| value segment |
	value := part contentTypeValue.
	segment := EmailSegment source: source start: anOffset stop: anOffset.
	(value value beginsWith: 'multipart/') ifTrue: [ ^ self newMultipartBody: value at: segment ].
	(#( 'message/rfc822' 'message/global' ) includes: value value) ifFalse: [ ^ EmailEncodedBody on: segment ].
	^ self isEncoded
		  ifTrue: [ self newEncodedMessageBody: value at: segment ]
		  ifFalse: [ EmailMessageBody on: EmailMessage new ]
]

{ #category : 'private' }
EmailReader >> newEncodedMessageBody: aValue at: aSegment [
	"Only message/global can be encoded: RFC 6532, 3.7, and RFC 2046, 5.2.1."

	aValue value = 'message/global' ifFalse: [ part addFault: #encodedStructure at: part segment start ].
	encodedDepth < self class encodedDepthLimit ifTrue: [ ^ EmailEncodedMessageBody on: aSegment depth: encodedDepth + 1 ].
	part addFault: #tooManyEncodedMessages at: part segment start.
	^ EmailEncodedBody on: aSegment
]

{ #category : 'private' }
EmailReader >> newMultipartBody: aValue at: aSegment [
	"Without a boundary, there is no way to find the parts."

	| boundary |
	boundary := (aValue at: 'boundary') ifNil: [ '' ] ifNotNil: [ :text | text trimRight ].
	boundary isEmpty ifTrue: [
			self addTypeFault: #missingBoundaryParameter.
			^ EmailEncodedBody on: aSegment ].
	self isEncoded ifTrue: [ self addTypeFault: #encodedStructure ].
	^ EmailMultipartBody boundary: boundary segment: aSegment
]

{ #category : 'reading' }
EmailReader >> openMultipart: aMultipartBody [

	openBodies addLast: aMultipartBody.
	boundaries add: aMultipartBody
]

{ #category : 'reading' }
EmailReader >> openPart: aPart [
	"The header of aPart starts at the position."

	aPart readFrom: source at: position.
	part := aPart.
	isInHeader := true
]

{ #category : 'reading' }
EmailReader >> readDelimiterOf: aMultipartBody [

	self closePartsUpTo: aMultipartBody part at: lines previousStop.
	position := lines next.
	boundaries isClosing ifTrue: [
			aMultipartBody readLastDelimiterFrom: lines.
			^ self closeMultipart: aMultipartBody ].
	aMultipartBody readDelimiterFrom: lines.
	aMultipartBody addPart: EmailPart new.
	self openPart: aMultipartBody parts last
]

{ #category : 'reading' }
EmailReader >> readHeaderLine [
	"When the line starts the body, it is read again: it can be the first delimiter of a multipart, or a field of an attached message."

	| header |
	header := part header.
	lines isBlank ifTrue: [ ^ self startBodyAt: lines next headerStop: lines start ].
	(lines startsWithSpace and: [ header isNotEmpty ]) ifTrue: [ ^ header continueLineTo: lines next ].
	lines fieldName ifNotNil: [ :name |
			^ header addLine: (EmailField
					   name: name
					   source: source
					   start: lines start
					   stop: lines next) ].
	self isEnvelopeLine ifTrue: [ ^ self keepHeaderLine ].
	self isBodyStart
		ifTrue: [
				part addFault: #missingBlankLine at: lines start.
				self startBodyAt: lines start headerStop: lines start.
				self readLine ]
		ifFalse: [
				part addFault: #malformedHeaderLine at: lines start.
				self keepHeaderLine ]
]

{ #category : 'reading' }
EmailReader >> readLine [

	(boundaries bodyDelimitedBy: lines) ifNotNil: [ :body | ^ self readDelimiterOf: body ].
	isInHeader ifTrue: [ self readHeaderLine ]
]

{ #category : 'reading' }
EmailReader >> readSource: aSource [
	"Answer the message."

	source := aSource.
	position := 0.
	lines := EmailLineReader on: aSource.
	boundaries := EmailBoundaryTable new.
	openBodies := OrderedCollection new.
	lineFaults := Set new.
	message := EmailMessage new.
	self openPart: message.
	[ lines nextLine ] whileTrue: [
			self checkLine.
			self readLine ].
	self closePartsUpTo: nil at: source size.
	^ message
]

{ #category : 'configuring' }
EmailReader >> skipMalformedHeaderLines [
	"Go on with the header after a line that is not a field."

	malformedLineStartsBody := false
]

{ #category : 'reading' }
EmailReader >> startBodyAt: anOffset headerStop: headerStop [

	part header stop: headerStop.
	isInHeader := false.
	position := anOffset.
	part readBody: (self newBodyAt: anOffset).
	part body readWith: self
]
