"
I write a message as one page. An address `cid:` in the page names a part of the message by its Content-ID (RFC 2392). I put the picture itself there, as an address `data:`. An EmailPictureScanner finds these addresses, so I change none in a text or in a link.

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		html: '<img src=cid:dot@example.org>';
		picture: #[ 1 2 3 ] type: 'image/png' id: 'dot@example.org' ].
EmailPageWriter pageOf: message. ""'<img src=data:image/png;base64,AQID>'""
```

Only pictures of the message itself are put in the page, and not those of an attached message. A short message can name the same large picture many times: when the pictures in the page have #sizeLimit characters, I leave the other addresses as they are.
"
Class {
	#name : 'EmailPageWriter',
	#superclass : 'Object',
	#instVars : [
		'output',
		'pictures',
		'addresses',
		'room'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'accessing' }
EmailPageWriter class >> identifiersIn: aString [
	"The Content-IDs of the pictures that a page shows."

	| identifiers |
	identifiers := Set new.
	EmailPictureScanner scan: aString do: [ :identifier :start :end | identifiers add: identifier ].
	^ identifiers
]

{ #category : 'testing' }
EmailPageWriter class >> isPicture: aPart [
	"Whether aPart can be in a page. The type comes from the message, so it could have a character that ends the address."

	| type |
	type := aPart contentType.
	^ (type beginsWith: 'image/') and: [
		  (type allButFirst: 6) allSatisfy: [ :each | each asInteger < 127 and: [ each isAlphaNumeric or: [ '.+-' includes: each ] ] ] ]
]

{ #category : 'converting' }
EmailPageWriter class >> pageOf: aMessage [

	^ self new pageOf: aMessage
]

{ #category : 'accessing' }
EmailPageWriter class >> sizeLimit [

	^ 64 * 1024 * 1024
]

{ #category : 'private' }
EmailPageWriter >> addressNamed: anIdentifier [
	"The address with the picture inside, or nil."

	^ pictures at: anIdentifier ifPresent: [ :part |
			  | address |
			  address := addresses at: anIdentifier ifAbsentPut: [ self addressOf: part ].
			  address size <= room ifTrue: [ address ] ]
]

{ #category : 'private' }
EmailPageWriter >> addressOf: aPicture [

	^ String streamContents: [ :stream | stream << 'data:' << aPicture contentType << ';base64,' << aPicture content base64Encoded ]
]

{ #category : 'testing' }
EmailPageWriter >> isInPage: aPart [
	"Whether a page shows aPart by its Content-ID. It is then not shown again at its own place."

	^ (pictures at: aPart contentId ifAbsent: [ nil ]) == aPart
]

{ #category : 'converting' }
EmailPageWriter >> pageOf: aMessage [

	pictures := aMessage pictures collect: [ :each | each contentId -> each ] as: Dictionary.
	addresses := Dictionary new.
	room := self class sizeLimit.
	^ String streamContents: [ :stream |
			  output := stream.
			  aMessage htmlParts do: [ :each | (self isInPage: each) ifFalse: [ self writePart: each ] ] ]
]

{ #category : 'private' }
EmailPageWriter >> writeAddress: aString [

	room := room - aString size.
	output << aString
]

{ #category : 'private' }
EmailPageWriter >> writePage: aString [

	| position |
	position := 1.
	EmailPictureScanner scan: aString do: [ :identifier :start :end |
			(self addressNamed: identifier) ifNotNil: [ :address |
					output next: start - position putAll: aString startingAt: position.
					self writeAddress: address.
					position := end + 1 ] ].
	output next: aString size - position + 1 putAll: aString startingAt: position
]

{ #category : 'private' }
EmailPageWriter >> writePart: aPart [

	aPart contentType = 'text/html' ifTrue: [ ^ self writePage: aPart text ].
	aPart contentType = 'text/plain' ifTrue: [ ^ self writeText: aPart text ].
	(self class isPicture: aPart) ifFalse: [ ^ self ].
	output << '<img src="'.
	self writeAddress: (self addressOf: aPart).
	output << '">'
]

{ #category : 'private' }
EmailPageWriter >> writeText: aString [

	output << '<div style="white-space: pre-wrap">'.
	EmailHtmlToText escape: aString on: output.
	output << '</div>'
]
