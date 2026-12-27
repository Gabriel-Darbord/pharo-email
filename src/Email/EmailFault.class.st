"
I am something wrong in a message that was read, with its place: the part, and the offset in the source of this part.

```smalltalk
| fault |
fault := (EmailMessage fromString: 'From: ana@example.org
Date: yesterday

Hello') faults first.
fault kind. ""#invalidDate""
fault offset. ""22""
fault line. ""2""
fault description. ""'The date is against the rules: Date'""
```

EmailFault class>>#descriptions lists the kinds. For a fault in a field, the offset is the one of the field.
"
Class {
	#name : 'EmailFault',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'part',
		'offset',
		'detail'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'accessing' }
EmailFault class >> descriptions [
	"What each kind of fault means."

	^ {
		  (#malformedHeaderLine -> 'A line of the header is not a field').
		  (#missingBlankLine -> 'The empty line between the header and the body is missing').
		  (#missingBoundaryParameter -> 'The multipart does not give its boundary').
		  (#boundaryNotFound -> 'The boundary of the multipart is not in the message').
		  (#unclosedMultipart -> 'The last boundary of the multipart is missing').
		  (#encodedStructure -> 'A multipart or a message is encoded, which is forbidden').
		  (#tooManyEncodedMessages -> 'There are too many encoded messages inside each other').
		  (#mixedLineEnds -> 'Some lines end with CRLF, others with LF').
		  (#longLine -> 'A line is longer than 998 bytes').
		  (#missingField -> 'A field that a message must have is missing').
		  (#duplicateField -> 'A field that can be there once is there again').
		  (#invalidContentType -> 'The type of the content cannot be read').
		  (#invalidParameter -> 'The parameters of the field are malformed').
		  (#invalidAddress -> 'The addresses are malformed').
		  (#invalidDate -> 'The date is against the rules').
		  (#invalidIdentifier -> 'The identifiers are malformed').
		  (#invalidEncodedWord -> 'An encoded word is malformed').
		  (#undecodableHeader -> 'The field has bytes that do not fit its charset').
		  (#unknownCharset -> 'The charset is not known').
		  (#unknownEncoding -> 'The encoding of the content is not known').
		  (#invalidBase64 -> 'The base64 has characters that do not belong to it').
		  (#truncatedBase64 -> 'The end of the base64 is missing').
		  (#dataAfterBase64 -> 'There is something after the end of the base64').
		  (#invalidQuotedPrintable -> 'The quoted-printable has an = that encodes nothing').
		  (#truncatedQuotedPrintable -> 'The quoted-printable ends with an = that joins two lines, and there is no second line').
		  (#invalidUuencode -> 'The uuencode is malformed').
		  (#undecodableText -> 'The text has bytes that do not fit its charset') } asOrderedDictionary
]

{ #category : 'instance creation' }
EmailFault class >> kind: aSymbol part: aPart offset: aNumber detail: aStringOrNil [

	^ self new
		  setKind: aSymbol
		  part: aPart
		  offset: aNumber
		  detail: aStringOrNil
]

{ #category : 'accessing' }
EmailFault >> description [

	| text |
	text := self class descriptions at: kind.
	^ detail ifNil: [ text ] ifNotNil: [ String streamContents: [ :stream | stream << text << ': ' << detail ] ]
]

{ #category : 'accessing' }
EmailFault >> detail [
	"The name of the field, or nil."

	^ detail
]

{ #category : 'accessing' }
EmailFault >> kind [
	"A symbol. #descriptions of my class has them all."

	^ kind
]

{ #category : 'accessing' }
EmailFault >> line [
	"The number of the line in the source of the part, from 1. For a message inside an encoded part, the source is the decoded content. Nil when the fault is in something new."

	^ offset ifNotNil: [ part segment source lineAt: offset ]
]

{ #category : 'accessing' }
EmailFault >> offset [
	"How many bytes are before the fault, in the source of the part. Nil when the fault is in something new."

	^ offset
]

{ #category : 'accessing' }
EmailFault >> part [

	^ part
]

{ #category : 'printing' }
EmailFault >> printOn: aStream [

	super printOn: aStream.
	(aStream << ' (' << kind << ' at ') print: offset; << ')'
]

{ #category : 'initialization' }
EmailFault >> setKind: aSymbol part: aPart offset: aNumber detail: aStringOrNil [

	kind := aSymbol.
	part := aPart.
	offset := aNumber.
	detail := aStringOrNil
]
