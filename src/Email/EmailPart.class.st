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

{ #category : 'instance creation' }
EmailPart class >> content: aByteArray type: aString [
	"The type can have parameters, such as 'text/csv; charset=utf-8'."

	^ self new
		  content: aByteArray type: aString;
		  yourself
]

{ #category : 'instance creation' }
EmailPart class >> file: aFileReference [
	"An attachment with the name of the file. The file is read when the message is written, so it must stay until then."

	^ self new
		  file: aFileReference;
		  yourself
]

{ #category : 'instance creation' }
EmailPart class >> html: aString [

	^ self new
		  text: aString type: 'text/html';
		  yourself
]

{ #category : 'instance creation' }
EmailPart class >> message: aMessage [
	"A part that has aMessage as an attachment."

	^ self new
		  attachedMessage: aMessage;
		  yourself
]

{ #category : 'instance creation' }
EmailPart class >> multipart: aSubtype parts: aCollection [
	"The subtype is 'mixed' for a text with attachments, 'alternative' for the same text in several forms, and 'related' for a page with its pictures."

	^ self new
		  multipart: aSubtype parts: aCollection;
		  yourself
]

{ #category : 'instance creation' }
EmailPart class >> text: aString [

	^ self new
		  text: aString;
		  yourself
]

{ #category : 'reading' }
EmailPart >> addFault: aSymbol at: anOffset [

	faults ifNil: [ faults := OrderedCollection new: 1 ].
	faults add: (EmailFault
			 kind: aSymbol
			 part: self
			 offset: anOffset
			 detail: nil)
]

{ #category : 'changing' }
EmailPart >> addPart: aPart [
	"Add a part after the last one. When I am not a multipart, my content becomes the first part of one."

	| parts |
	self isMultipart ifTrue: [
			self putParts: (self parts copyWith: aPart).
			^ self protectBoundariesFrom: aPart ].
	parts := OrderedCollection new.
	body isEmpty ifFalse: [
			parts add: EmailPart new.
			self moveContentTo: parts first ].
	parts add: aPart.
	self multipart: 'mixed' parts: parts
]

{ #category : 'enumerating' }
EmailPart >> allParts [

	^ Array streamContents: [ :stream | self allPartsDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
EmailPart >> allPartsDo: aBlock [
	"Give me and all parts under me to aBlock, in the order of the source, and also those of attached messages. This decodes attached messages that are encoded."

	self allPartsDo: aBlock childrenOf: [ :each | each children ]
]

{ #category : 'enumerating' }
EmailPart >> allPartsDo: aBlock childrenOf: anotherBlock [

	| waiting |
	waiting := OrderedCollection with: self.
	[ waiting isEmpty ] whileFalse: [
			| next |
			next := waiting removeLast.
			aBlock value: next.
			(anotherBlock value: next) reverseDo: [ :each | waiting addLast: each ] ]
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

{ #category : 'changing' }
EmailPart >> attachedMessage: aMessage [
	"Put a message in me. It must not be encoded: RFC 2046, 5.2.1. One with a header in UTF-8 has a type of its own: RFC 6532, 3.7."

	| finder |
	header at: 'Content-Type' put: (aMessage hasHeaderInUtf8
			 ifTrue: [ 'message/global' ]
			 ifFalse: [ 'message/rfc822' ]).
	self readBody: (EmailMessageBody on: aMessage).
	finder := EmailEncodingFinder lineEnd: self lineEnd.
	body writeWith: (self writerOn: finder).
	self putBody: body encoding: finder encoding.
	self protectBoundariesFrom: self
]

{ #category : 'accessing' }
EmailPart >> body [

	^ body
]

{ #category : 'changing' }
EmailPart >> changed [
	"Something in me changed, so I and all parts that I am in cannot be copied from the source."

	| each |
	each := self.
	[ each isNil ] whileFalse: [
			each markChanged.
			each := each parent ]
]

{ #category : 'private' }
EmailPart >> charsetFor: aByteArray [
	"A page can name its charset itself."

	| value |
	value := self contentTypeValue.
	(value at: 'charset') ifNotNil: [ :name | ^ EmailCharset named: name ].
	value value = 'text/html' ifTrue: [
			(TextEncodingSniffer bytes: aByteArray contentType: 'text/html') encoding ifNotNil: [ :encoding |
				^ EmailCharset named: encoding name ] ].
	^ EmailCharset named: ''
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

{ #category : 'changing' }
EmailPart >> content: aByteArray type: aString [
	"Put bytes in me instead of my content. A text keeps the line ends that it has."

	header at: 'Content-Type' put: aString.
	self putBody: (EmailPlainBody on: (EmailSegment on: aByteArray)) encoding: ((self contentType beginsWith: 'text/')
			 ifTrue: [ EmailContentEncoder bestEncodingFor: aByteArray ]
			 ifFalse: [ 'base64' ]).
	self protectBoundariesFrom: self
]

{ #category : 'accessing' }
EmailPart >> contentDisposition [
	"'attachment', 'inline', or nil when the header does not say it."

	^ (header fieldNamed: 'Content-Disposition') ifNotNil: [ :field | field parameterizedValue value ]
]

{ #category : 'faults' }
EmailPart >> contentFaultsDo: aBlock [
	"A fault that comes several times in a content is told once."

	| kinds add |
	body isEncodedContent ifFalse: [ ^ self ].
	kinds := OrderedCollection new.
	add := [ :kind | (kinds includes: kind) ifFalse: [ kinds add: kind ] ].
	(self contentType beginsWith: 'text/')
		ifTrue: [ self textOnFault: add ]
		ifFalse: [ body writeContentOn: EmailNullStream new onFault: add ].
	kinds do: [ :kind |
			aBlock value: (EmailFault
					 kind: kind
					 part: self
					 offset: body encodedSegment start
					 detail: nil) ]
]

{ #category : 'accessing' }
EmailPart >> contentId [
	"The identifier that a page uses for me, without angle brackets, or nil."

	^ (header identifiersOf: 'Content-ID') ifEmpty: [ nil ] ifNotEmpty: [ :all | all first ]
]

{ #category : 'changing' }
EmailPart >> contentId: aString [
	"The identifier that a page uses for me, without angle brackets. It has the form of an address: 'plan@example.org'."

	header replace: (EmailField name: 'Content-ID' identifiers: { (EmailIdentifierParser checkedIdentifier: aString) })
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
EmailPart >> copyWith: aWriter [
	"Nothing in me changed. When I come from another message, my lines can get other line ends, and a content in `binary` has no lines: RFC 2045, 2.9."

	| offset |
	offset := segment start.
	(aWriter isOwnSource: segment source) ifFalse: [
			self
				allPartsDo: [ :each |
						each hasBinaryContent ifTrue: [
								| binary |
								binary := each body encodedSegment.
								aWriter
									copy: segment source from: offset to: binary start;
									copyBinary: binary.
								offset := binary stop ] ]
				childrenOf: [ :each | each body childrenWithoutDecoding ] ].
	aWriter copy: segment source from: offset to: segment stop
]

{ #category : 'private' }
EmailPart >> defaultContentType [
	"What I am when my header does not say it."

	^ self defaultContentTypeIn: (parent ifNil: [ '' ] ifNotNil: [ parent contentType ])
]

{ #category : 'private' }
EmailPart >> defaultContentTypeIn: aString [
	"A part of a digest is a message: RFC 2046, 5.1.5. aString is the type of what I am in."

	^ (self isMessage not and: [ aString = 'multipart/digest' ])
		  ifTrue: [ 'message/rfc822' ]
		  ifFalse: [ 'text/plain' ]
]

{ #category : 'private' }
EmailPart >> dispositionParameters [
	"The parameters that a new field Content-Disposition keeps."

	^ (header fieldNamed: 'Content-Disposition') ifNil: [ OrderedDictionary new ] ifNotNil: [ :field | field parameterizedValue writableParameters ]
]

{ #category : 'private' }
EmailPart >> enclosingMultiparts [
	"The multiparts whose lines are around mine, from the inside to the outside. An encoded message hides my lines from those around it."

	^ Array streamContents: [ :stream |
			  | each |
			  each := parent.
			  [ each isNil or: [ each body isEncodedContent ] ] whileFalse: [
					  each isMultipart ifTrue: [ stream nextPut: each ].
					  each := each parent ] ]
]

{ #category : 'private' }
EmailPart >> fault: aSymbol in: aField [

	^ EmailFault
		  kind: aSymbol
		  part: self
		  offset: aField sourceOffset
		  detail: aField name
]

{ #category : 'faults' }
EmailPart >> faults [
	"All that is wrong in me and in the parts under me. This decodes all contents, and I do not keep the answer."

	^ Array streamContents: [ :stream | self allPartsDo: [ :each | each ownFaultsDo: [ :fault | stream nextPut: fault ] ] ]
]

{ #category : 'changing' }
EmailPart >> file: aFileReference [
	"Put the contents of a file in me. They are read when I am written."

	header at: 'Content-Type' put: ((ZnMimeType forFilenameExtension: aFileReference extension)
			 ifNil: [ 'application/octet-stream' ]
			 ifNotNil: [ :type | String streamContents: [ :stream | stream << type main << '/' << type sub ] ]).
	self fileName: aFileReference basename.
	self putBody: (EmailPlainBody on: (EmailSource file: aFileReference) segment) encoding: 'base64'
]

{ #category : 'accessing' }
EmailPart >> fileName [
	"The name that the sender gave to me, or nil. It can have any character: use #safeFileName for a file."

	#( 'Content-Disposition' 'filename' 'Content-Type' 'name' ) pairsDo: [ :fieldName :parameter |
			((header fieldNamed: fieldName) ifNotNil: [ :field | field parameterizedValue at: parameter ]) ifNotNil: [ :name |
				name ifNotEmpty: [ ^ name ] ] ].
	^ nil
]

{ #category : 'changing' }
EmailPart >> fileName: aString [
	"I am then an attachment, if I was not a picture inside a page."

	| parameters |
	parameters := self dispositionParameters.
	parameters at: 'filename' put: aString.
	header
		at: 'Content-Disposition'
		putValue: (self contentDisposition = 'inline'
				 ifTrue: [ 'inline' ]
				 ifFalse: [ 'attachment' ])
		parameters: parameters
]

{ #category : 'testing' }
EmailPart >> hasBinaryContent [
	"Whether my content was read, and is not made of lines."

	^ body isEncodedContent and: [ self contentTransferEncoding = 'binary' ]
]

{ #category : 'testing' }
EmailPart >> hasHeaderInUtf8 [
	"Whether my header, or the one of a part in me, has characters in UTF-8. An attached message says it itself."

	self allPartsDo: [ :each | each header isInUtf8 ifTrue: [ ^ true ] ] childrenOf: [ :each | each parts ].
	^ false
]

{ #category : 'accessing' }
EmailPart >> header [

	^ header
]

{ #category : 'changing' }
EmailPart >> headerIsInUtf8 [
	"A new field of mine has characters in UTF-8, so the attached message that I am in has another type: RFC 6532, 3.7."

	| carrier |
	carrier := self message parent.
	(carrier isNotNil and: [ carrier contentType = 'message/rfc822' ]) ifTrue: [
		carrier header at: 'Content-Type' put: 'message/global' ].
	self putEncodingAround: '8bit'
]

{ #category : 'initialization' }
EmailPart >> initialize [

	super initialize.
	isChanged := true.
	header := EmailHeader on: self.
	body := EmailPlainBody on: (EmailSegment on: #[  ])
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

{ #category : 'private' }
EmailPart >> keepContentTypeIn: aString [
	"I go to a part with the type aString. When my header does not say my type, and I would be something else there, it must say it."

	| type |
	type := self defaultContentType.
	((header includes: 'Content-Type') or: [ (self defaultContentTypeIn: aString) = type ]) ifFalse: [
		header at: 'Content-Type' put: type ]
]

{ #category : 'accessing' }
EmailPart >> lineEnd [
	"The line end of the message that I am in."

	^ parent ifNil: [ String crlf ] ifNotNil: [ parent lineEnd ]
]

{ #category : 'accessing' }
EmailPart >> lineEndSource [
	"The source of the message that I am in, whose bytes have its line ends already. It is nil for a new message."

	^ parent ifNotNil: [ parent lineEndSource ]
]

{ #category : 'changing' }
EmailPart >> makeInline [
	"I am shown in the message, as a picture in a page is."

	header at: 'Content-Disposition' putValue: 'inline' parameters: self dispositionParameters
]

{ #category : 'changing' }
EmailPart >> markChanged [

	isChanged := true
]

{ #category : 'accessing' }
EmailPart >> message [
	"The message that I am in. For an attached message, it is the attached one."

	| each |
	each := self.
	[ each isMessage or: [ each parent isNil ] ] whileFalse: [ each := each parent ].
	^ each
]

{ #category : 'faults' }
EmailPart >> missingAndDuplicateFieldsDo: aBlock [

	self singleFields do: [ :name |
			(header fieldsNamed: name) ifNotEmpty: [ :fields |
				fields allButFirstDo: [ :each | aBlock value: (self fault: #duplicateField in: each) ] ] ].
	(header fieldNamed: 'Content-Type') ifNotNil: [ :field |
		(self isContentType: field parameterizedValue value) ifFalse: [ aBlock value: (self fault: #invalidContentType in: field) ] ]
]

{ #category : 'private' }
EmailPart >> moveContentTo: aPart [
	"Give my content, and the fields that tell about it, to aPart, which is in no digest."

	self keepContentTypeIn: ''.
	header fields select: [ :each | each name asLowercase beginsWith: 'content-' ] thenDo: [ :each |
			aPart header add: each.
			header remove: each name ].
	aPart readBody: body.
	aPart changed
]

{ #category : 'changing' }
EmailPart >> multipart: aSubtype parts: aCollection [
	"Put parts in me instead of my content."

	self
		putMultipart: 'multipart/' , aSubtype
		parameters: OrderedDictionary new
		body: (EmailMultipartBody boundary: self newBoundary parts: aCollection).
	self protectBoundariesFrom: self
]

{ #category : 'private' }
EmailPart >> needsBlankLine [
	"A header can stop at a boundary or at the end of the message. Then nothing follows it."

	^ segment isNil or: [ body encodedSegment isNil or: [ segment stop > header segment stop ] ]
]

{ #category : 'private' }
EmailPart >> newBoundary [
	"The two first characters are never together in base64 and quoted-printable."

	^ '=_' , UUID new asString
]

{ #category : 'private' }
EmailPart >> newFileIn: aDirectory [

	| name extension stem file number |
	name := self safeFileName.
	extension := name copyAfterLast: $..
	extension := extension isEmpty
		             ifTrue: [ '' ]
		             ifFalse: [ '.' , extension ].
	stem := name allButLast: extension size.
	file := aDirectory / name.
	number := 1.
	[ file exists ] whileTrue: [
			number := number + 1.
			file := aDirectory / (String streamContents: [ :stream | stream << stem << '-' << number printString << extension ]) ].
	^ file
]

{ #category : 'faults' }
EmailPart >> ownFaultsDo: aBlock [
	"What is wrong in me, without the parts under me."

	self ownStructureFaults do: aBlock.
	header fields do: [ :each | each faultsDo: [ :kind | aBlock value: (self fault: kind in: each) ] ].
	self missingAndDuplicateFieldsDo: aBlock.
	self contentFaultsDo: aBlock
]

{ #category : 'faults' }
EmailPart >> ownStructureFaults [

	^ faults ifNil: [ #(  ) ]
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

{ #category : 'accessing' }
EmailPart >> path [
	"Where I am in the message: '1.2' is the second part of the first part. The message has an empty path."

	| numbers each |
	numbers := OrderedCollection new.
	each := self.
	[ each parent isNil ] whileFalse: [
			numbers addFirst: (each parent children indexOf: each).
			each := each parent ].
	^ '.' join: (numbers collect: [ :number | number printString ])
]

{ #category : 'private' }
EmailPart >> plainEncodings [
	"The words for a content that is not encoded. Each one allows more bytes than those before it: RFC 2045, 2.7 to 2.9."

	^ #( '7bit' '8bit' 'binary' )
]

{ #category : 'printing' }
EmailPart >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << self contentType << ')'
]

{ #category : 'changing' }
EmailPart >> protectBoundariesFrom: aPart [
	"The bytes of aPart, which is me or a part in me, are new. When one of its lines is a delimiter of a multipart that I am in, a reader would cut the part there: such a multipart gets a new boundary."

	| outer finder found |
	outer := self enclosingMultiparts.
	outer ifEmpty: [ ^ self ].
	finder := EmailBoundaryFinder on: (outer collect: [ :each | each body ]).
	aPart writeOn: finder.
	found := finder boundaries.
	outer do: [ :each | (found includes: each body boundary) ifTrue: [ each putParts: each parts ] ]
]

{ #category : 'private' }
EmailPart >> putBody: aBody encoding: aString [
	"All ways to give me a content end here."

	header at: 'Content-Transfer-Encoding' put: aString.
	self readBody: aBody.
	self changed.
	self putEncodingAround: aString
]

{ #category : 'private' }
EmailPart >> putEncodingAround: aString [
	"The parts that I am in must allow all bytes that aString allows: RFC 2045, 6.4. An encoded message hides mine."

	| each |
	each := parent.
	[ each isNil or: [ (self plainEncodings includes: each contentTransferEncoding) not ] ] whileFalse: [
			(self plainEncodings indexOf: each contentTransferEncoding) < (self plainEncodings indexOf: aString) ifTrue: [
				each header at: 'Content-Transfer-Encoding' put: aString ].
			each := each parent ]
]

{ #category : 'private' }
EmailPart >> putMultipart: aString parameters: aDictionary body: aMultipartBody [

	| encodings |
	encodings := aMultipartBody parts collect: [ :each |
			             each keepContentTypeIn: aString.
			             self plainEncodings indexOf: each contentTransferEncoding ].
	aDictionary at: 'boundary' put: aMultipartBody boundary.
	header at: 'Content-Type' putValue: aString parameters: aDictionary.
	self putBody: aMultipartBody encoding: (self plainEncodings at: (encodings inject: 1 into: [ :max :each | max max: each ]))
]

{ #category : 'private' }
EmailPart >> putParts: aCollection [
	"The multipart gets a new boundary, because a new part can have the old one in it."

	| value new |
	value := self contentTypeValue.
	new := EmailMultipartBody boundary: self newBoundary parts: aCollection.
	new keepTextsOf: body.
	self
		putMultipart: ((EmailFieldWriter isValue: value value)
				 ifTrue: [ value value ]
				 ifFalse: [ 'multipart/mixed' ])
		parameters: value writableParameters
		body: new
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

{ #category : 'changing' }
EmailPart >> removePart: aPart [
	"Remove a part that is right under me."

	aPart keepContentTypeIn: ''.
	self putParts: (self parts copyWithout: aPart).
	aPart parent: nil
]

{ #category : 'accessing' }
EmailPart >> safeFileName [
	"A name that can be given to a file in any folder: no path, no hidden file, and no character that a system refuses. A part without a name gets one."

	| name |
	name := self fileName ifNil: [ '' ].
	name := (name splitOn: [ :each | each = $/ or: [ each = $\ ] ]) last.
	name := name collect: [ :each |
			        (each asInteger < 32 or: [ each asInteger = 127 or: [ '<>:"|?*' includes: each ] ])
				        ifTrue: [ $_ ]
				        ifFalse: [ each ] ].
	name := (name trimLeft: [ :each | each = $. or: [ each isSeparator ] ]) trimRight: [ :each | each = $. or: [ each isSeparator ] ].
	^ name isEmpty
		  ifTrue: [ 'attachment' ]
		  ifFalse: [ self shortened: name ]
]

{ #category : 'files' }
EmailPart >> saveIn: aDirectory [
	"Save my content in a new file in aDirectory, and answer the file. Its name is my #safeFileName, with a number when the name is taken."

	| file |
	file := self newFileIn: aDirectory.
	self saveTo: file.
	^ file
]

{ #category : 'files' }
EmailPart >> saveTo: aFileReference [
	"Write my content decoded in a file, block by block. A file that is there is replaced."

	aFileReference ensureDelete.
	aFileReference binaryWriteStreamDo: [ :stream | self writeContentOn: stream ]
]

{ #category : 'accessing' }
EmailPart >> segment [
	"What I was read from, or nil for a new part."

	^ segment
]

{ #category : 'private' }
EmailPart >> shortened: aString [
	"Most systems take names of at most 255 bytes. Keep the extension."

	| extension stem |
	aString utf8Encoded size <= 200 ifTrue: [ ^ aString ].
	extension := aString copyAfterLast: $..
	extension := (extension isEmpty or: [ extension size > 10 ])
		             ifTrue: [ '' ]
		             ifFalse: [ '.' , extension ].
	stem := aString first: (aString size - extension size min: 200).
	[ stem utf8Encoded size > 200 ] whileTrue: [ stem := stem allButLast ].
	^ stem , extension
]

{ #category : 'faults' }
EmailPart >> singleFields [
	"The fields that can be there only once: RFC 2045, 3."

	^ #( 'Content-Type' 'Content-Transfer-Encoding' 'Content-Disposition' 'Content-ID' )
]

{ #category : 'reading' }
EmailPart >> stop: anOffset [
	"Answer where I stop. An empty body starts after the empty line, which can be after anOffset."

	body stop: anOffset.
	segment stop: (anOffset max: body encodedSegment stop).
	^ segment stop
]

{ #category : 'faults' }
EmailPart >> structureFaults [
	"What the reader found when it looked for the parts. This decodes nothing, so an attached message that is encoded has its own answer: ask #attachedMessage."

	^ Array streamContents: [ :stream |
			  self
				  allPartsDo: [ :each | each ownStructureFaults do: [ :fault | stream nextPut: fault ] ]
				  childrenOf: [ :each | each body childrenWithoutDecoding ] ]
]

{ #category : 'contents' }
EmailPart >> text [
	"My content as a text. The lines end as they do in the message, so mostly with CRLF. A charset that is absent or unknown is guessed."

	^ self textOnFault: [ :kind |  ]
]

{ #category : 'changing' }
EmailPart >> text: aString [
	"Put a text in me instead of my content. A part that is HTML stays HTML."

	| type |
	type := self contentType.
	self text: aString type: (((type beginsWith: 'text/') and: [ EmailFieldWriter isValue: type ])
			 ifTrue: [ type ]
			 ifFalse: [ 'text/plain' ])
]

{ #category : 'changing' }
EmailPart >> text: aString type: aType [
	"The lines can end with CR, LF or CRLF. In the message, they end with CRLF."

	| bytes parameters |
	bytes := (aString withLineEndings: String crlf) utf8Encoded.
	parameters := self contentTypeValue writableParameters.
	parameters removeKey: 'boundary' ifAbsent: [ ].
	parameters at: 'charset' put: ((bytes allSatisfy: [ :each | each < 128 ])
			 ifTrue: [ 'us-ascii' ]
			 ifFalse: [ 'utf-8' ]).
	header at: 'Content-Type' putValue: aType parameters: parameters.
	self putBody: (EmailPlainBody on: (EmailSegment on: bytes)) encoding: (EmailContentEncoder bestEncodingFor: bytes).
	self protectBoundariesFrom: self
]

{ #category : 'private' }
EmailPart >> textOnFault: aBlock [

	| bytes charset |
	bytes := ByteArray streamContents: [ :stream | body writeContentOn: stream onFault: aBlock ].
	charset := self charsetFor: bytes.
	charset isKnown ifFalse: [ aBlock value: #unknownCharset ].
	^ charset decode: bytes ifInvalid: [ aBlock value: #undecodableText ]
]

{ #category : 'contents' }
EmailPart >> writeContentOn: aBinaryStream [
	"Write my content decoded, block by block."

	body writeContentOn: aBinaryStream onFault: [ :kind |  ]
]

{ #category : 'writing' }
EmailPart >> writeOn: aBinaryStream [
	"Write me with my header. The bytes are those that I was read from, except for what changed, and for the line ends of what comes from another message."

	self writeWith: (self writerOn: aBinaryStream)
]

{ #category : 'writing' }
EmailPart >> writeWith: aWriter [

	isChanged ifFalse: [ ^ self copyWith: aWriter ].
	header writeWith: aWriter.
	self needsBlankLine ifTrue: [ aWriter newLine ].
	body writeWith: aWriter
]

{ #category : 'writing' }
EmailPart >> writerOn: aBinaryStream [
	"A writer with the line ends of the message that I am in."

	^ (EmailWriter on: aBinaryStream lineEnd: self lineEnd)
		  ownSource: self lineEndSource;
		  yourself
]
