"
I sign messages for a domain (DKIM, RFC 6376), with `rsa-sha256`.

```smalltalk
| message signer |
message := EmailMessage fromFile: 'letter.eml' asFileReference.
signer := EmailSigner
	domain: 'example.org'
	selector: 'mail'
	key: (EmailPrivateKey fromPem: 'private.pem' asFileReference contents).
signer sign: message
```

I put a field DKIM-Signature in front of the header. Sign a message when it is complete: a later change makes the signature wrong.

I sign the usual fields that the message has. From is in the list once more than it is there, so that nobody can add a second one. I never sign Bcc, because the message is sent without it.
"
Class {
	#name : 'EmailSigner',
	#superclass : 'Object',
	#instVars : [
		'domain',
		'selector',
		'key',
		'headerForm',
		'bodyForm',
		'names',
		'lifetime',
		'time'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailSigner class >> domain: aString selector: anotherString key: aPrivateKey [

	^ self new setDomain: aString selector: anotherString key: aPrivateKey
]

{ #category : 'accessing' }
EmailSigner >> bodyForm: aString [
	"The canonical form of the body, 'simple' or 'relaxed'. It is relaxed unless it is set."

	bodyForm := aString
]

{ #category : 'private' }
EmailSigner >> canonicalizerNamed: aString [

	^ (EmailCanonicalizer named: aString) ifNil: [ EmailInvalidValue signal: ('The canonical form {1} is not known' format: { aString }) ]
]

{ #category : 'private' }
EmailSigner >> fieldFor: aMessage [
	"The bytes of the field, up to the signature, which is empty and the last tag."

	| form seconds |
	form := self canonicalizerNamed: bodyForm.
	self canonicalizerNamed: headerForm.
	seconds := (time ifNil: [ DateAndTime now ]) asUnixTime.
	^ ByteArray streamContents: [ :bytes |
			  | stream |
			  stream := ZnCharacterWriteStream on: bytes encoding: 'utf8'.
			  stream << 'DKIM-Signature: v=1; a=rsa-sha256; c=' << headerForm << '/' << bodyForm << ';'.
			  self newLineOn: stream.
			  stream << 'd=' << domain << ';'.
			  self newLineOn: stream.
			  stream << 's=' << selector << '; t=' << seconds asString << ';'.
			  lifetime ifNotNil: [ stream << ' x=' << (seconds + lifetime asSeconds) asString << ';' ].
			  self newLineOn: stream.
			  self writeNames: (self namesIn: aMessage) on: stream.
			  self newLineOn: stream.
			  stream << 'bh=' << (SHA256 hashMessage: (form canonicalBody: aMessage bodyBytes)) base64Encoded << ';'.
			  self newLineOn: stream.
			  stream << 'b=' ]
]

{ #category : 'private' }
EmailSigner >> fill: aByteArray with: aSignature [
	"The field with the signature, in lines of 72 characters."

	| text |
	text := aSignature base64Encoded.
	^ ByteArray streamContents: [ :stream |
			  stream nextPutAll: aByteArray.
			  1 to: text size by: 72 do: [ :start |
				  start = 1 ifFalse: [ stream nextPutAll: #[ 13 10 32 ] ].
				  stream nextPutAll: (text copyFrom: start to: (start + 71 min: text size)) asByteArray ].
			  stream nextPutAll: #[ 13 10 ] ]
]

{ #category : 'accessing' }
EmailSigner >> headerForm: aString [
	"The canonical form of the header, 'simple' or 'relaxed'. It is relaxed unless it is set."

	headerForm := aString
]

{ #category : 'initialization' }
EmailSigner >> initialize [

	super initialize.
	headerForm := bodyForm := 'relaxed'.
	names := #( 'From' 'Sender' 'Reply-To' 'To' 'Cc' 'Subject' 'Date' 'Message-ID' 'In-Reply-To' 'References' 'MIME-Version' 'Content-Type'
	            'Content-Transfer-Encoding' )
]

{ #category : 'accessing' }
EmailSigner >> lifetime: aDuration [
	"How long the signature is valid. Without it, there is no end."

	lifetime := aDuration
]

{ #category : 'accessing' }
EmailSigner >> names: anArray [
	"The names of the fields to sign. From must be one of them. Without Bcc, because the message is sent without it."

	names := anArray
]

{ #category : 'private' }
EmailSigner >> namesIn: aMessage [
	"Each name as many times as the message has it. From is there once more: a second From, added later, makes the signature wrong (RFC 6376, 8.15)."

	^ Array streamContents: [ :stream |
			  names do: [ :name |
					  (aMessage header fieldsNamed: name) do: [ :each | stream nextPut: name ].
					  (name sameAs: 'From') ifTrue: [ stream nextPut: name ] ] ]
]

{ #category : 'private' }
EmailSigner >> newLineOn: aStream [

	aStream << String crlf << ' '
]

{ #category : 'initialization' }
EmailSigner >> setDomain: aString selector: anotherString key: aPrivateKey [

	domain := aString.
	selector := anotherString.
	key := aPrivateKey
]

{ #category : 'signing' }
EmailSigner >> sign: aMessage [
	"Add a signature to the message, and answer it."

	| bytes unsigned signature |
	(aMessage header includes: 'From') ifFalse: [ EmailInvalidValue signal: 'A message without From cannot be signed' ].
	bytes := self fieldFor: aMessage.
	unsigned := EmailSignature message: aMessage field: (EmailField name: 'DKIM-Signature' line: bytes).
	signature := EmailSignature
		             message: aMessage
		             field: (EmailField name: 'DKIM-Signature' line: (self fill: bytes with: (key signatureOf: unsigned signedFields))).
	(signature problemAt: signature time) ifNotNil: [ :problem | EmailInvalidValue signal: problem ].
	aMessage header addFirst: signature field.
	^ signature
]

{ #category : 'accessing' }
EmailSigner >> time: aDateAndTime [
	"When the message is signed. Without it, now."

	time := aDateAndTime
]

{ #category : 'private' }
EmailSigner >> writeNames: anArray on: aStream [
	"With a new line before a name that makes a line longer than 72 characters."

	| column |
	aStream << 'h='.
	column := 3.
	anArray
		do: [ :each |
			column + each size > 72 ifTrue: [
				self newLineOn: aStream.
				column := 1 ].
			aStream << each.
			column := column + each size + 1 ]
		separatedBy: [ aStream << ':' ].
	aStream << ';'
]
