"
I am a DKIM signature of a message: one of its fields DKIM-Signature (RFC 6376). I say which domain signed, and check with its public key that the signed parts did not change.

```smalltalk
| message signature |
message := EmailMessage fromString: 'DKIM-Signature: v=1; a=rsa-sha256; d=example.org; s=mail; h=from; bh=; b=
From: ana@example.org

Hello'.
signature := message signatures first.
signature domain. ""'example.org'""
signature keyName. ""'mail._domainkey.example.org'""
signature problem. ""'The tag bh is missing'""
```

The program looks up the key and gives it to #problemWith: or #isValidWith:.

A valid signature says only that my domain signed the fields in #signedNames and the body. It does not say that this domain is the one in the field From: compare them. When #signedBodySize is not nil, somebody can have added text after the part that is signed.

I know `rsa-sha256`. RFC 8301 forbids `rsa-sha1`, and Pharo has nothing for `ed25519-sha256`: a signature with them is a problem, not an error.
"
Class {
	#name : 'EmailSignature',
	#superclass : 'Object',
	#instVars : [
		'message',
		'field',
		'tags'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailSignature class >> message: aMessage field: aField [

	^ self new setMessage: aMessage field: aField
]

{ #category : 'private' }
EmailSignature >> bodyProblem [

	| body size hash |
	body := (self canonicalizerAt: 2) canonicalBody: message bodyBytes.
	size := self signedBodySize ifNil: [ body size ].
	size > body size ifTrue: [ ^ 'The body is shorter than the part that is signed' ].
	hash := SHA256 hashMessage: (body first: size).
	^ hash = (self bytesAt: 'bh') ifTrue: [ nil ] ifFalse: [ 'The body was changed' ]
]

{ #category : 'private' }
EmailSignature >> bytesAt: aName [
	"Empty bytes when the text is not base64: they fit nothing."

	^ [ tags bytesAt: aName ] on: EmailInvalidValue do: [ :error | error return: #[  ] ]
]

{ #category : 'private' }
EmailSignature >> canonicalizerAt: anIndex [
	"1 is for the header, and 2 for the body. Nothing means the simple form."

	^ EmailCanonicalizer named: (((tags at: 'c' ifAbsent: [ 'simple/simple' ]) splitOn: $/) at: anIndex ifAbsent: [ 'simple' ])
]

{ #category : 'accessing' }
EmailSignature >> domain [
	"The domain that signed, or nil."

	^ tags at: 'd'
]

{ #category : 'accessing' }
EmailSignature >> expiration [
	"When the signature stops being valid, or nil."

	^ self timeAt: 'x'
]

{ #category : 'accessing' }
EmailSignature >> field [

	^ field
]

{ #category : 'private' }
EmailSignature >> fieldWithoutValue [
	"My field with an empty tag b."

	| bytes start |
	bytes := field bytes.
	start := (bytes indexOf: 58) + 1.
	[ start <= bytes size ] whileTrue: [
			| end equal |
			end := bytes indexOf: 59 startingAt: start.
			end = 0 ifTrue: [ end := bytes size + 1 ].
			equal := bytes indexOf: 61 startingAt: start.
			(equal between: start and: end) ifTrue: [
				(bytes copyFrom: start to: equal - 1) asString trimBoth = 'b' ifTrue: [
					^ (bytes first: equal) , (bytes allButFirst: end - 1) ] ].
			start := end + 1 ].
	^ bytes
]

{ #category : 'private' }
EmailSignature >> fieldsProblemWith: aPublicKey [

	^ (aPublicKey isSignature: (self bytesAt: 'b') of: self signedFields)
		  ifTrue: [ nil ]
		  ifFalse: [ 'The signed fields were changed, or the key is another one' ]
]

{ #category : 'accessing' }
EmailSignature >> identity [
	"For whom the domain signed. Without the tag, it is anybody at the domain."

	^ tags at: 'i' ifAbsent: [ '@' , self domain ]
]

{ #category : 'private' }
EmailSignature >> isDomainName: aString [
	"Letters outside ASCII are allowed by RFC 8616."

	^ (aString splitOn: $.) allSatisfy: [ :label |
			  label isNotEmpty and: [
				  label allSatisfy: [ :each | each asInteger > 127 or: [ each isAlphaNumeric or: [ each = $- or: [ each = $_ ] ] ] ] ] ]
]

{ #category : 'private' }
EmailSignature >> isIdentityIn: aDomain [

	| domain |
	domain := (self identity copyAfterLast: $@) asLowercase.
	^ domain = aDomain asLowercase or: [ domain endsWith: '.' , aDomain asLowercase ]
]

{ #category : 'checking' }
EmailSignature >> isValidWith: aPublicKey [

	^ (self problemWith: aPublicKey) isNil
]

{ #category : 'accessing' }
EmailSignature >> keyName [
	"Where the DNS has the key: the name of a TXT record. It comes from the message, so give it to a DNS client only when #problem is nil."

	^ '{1}._domainkey.{2}' format: {
			  self selector.
			  self domain }
]

{ #category : 'accessing' }
EmailSignature >> message [

	^ message
]

{ #category : 'private' }
EmailSignature >> numberAt: aName [

	| text |
	text := tags at: aName ifAbsent: [ ^ nil ].
	^ (text isNotEmpty and: [ text size <= 76 and: [ text allSatisfy: [ :each | each between: $0 and: $9 ] ] ])
		  ifTrue: [ text asInteger ]
		  ifFalse: [ nil ]
]

{ #category : 'printing' }
EmailSignature >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << (self domain ifNil: [ 'no domain' ]) << ')'
]

{ #category : 'checking' }
EmailSignature >> problem [
	"What is wrong in the signature itself, whatever the key is, or nil. The message is not looked at."

	^ self problemAt: DateAndTime now
]

{ #category : 'checking' }
EmailSignature >> problemAt: aDateAndTime [
	"The same as #problem, at another time."

	#( 'v' 'a' 'd' 's' 'h' 'bh' 'b' ) do: [ :name |
		(tags at: name ifAbsent: [ '' ]) ifEmpty: [ ^ 'The tag {1} is missing' format: { name } ] ].
	(tags at: 'v') = '1' ifFalse: [ ^ 'The version is not 1' ].
	(tags at: 'a') = 'rsa-sha256' ifFalse: [ ^ 'The algorithm {1} is not supported' format: { (tags at: 'a') } ].
	(self canonicalizerAt: 1) isNil | (self canonicalizerAt: 2) isNil ifTrue: [ ^ 'The canonical form is not known' ].
	({
		 self domain.
		 self selector } allSatisfy: [ :each | self isDomainName: each ]) ifFalse: [ ^ 'The domain or the selector is malformed' ].
	(self signedNames anySatisfy: [ :each | each sameAs: 'from' ]) ifFalse: [ ^ 'The field From is not signed' ].
	(self isIdentityIn: self domain) ifFalse: [ ^ 'The identity is not in the domain' ].
	^ self timeProblemAt: aDateAndTime
]

{ #category : 'private' }
EmailSignature >> problemOfKey: aPublicKey [

	aPublicKey isRevoked ifTrue: [ ^ 'The key was withdrawn' ].
	(aPublicKey isForSubdomains or: [ (self identity copyAfterLast: $@) sameAs: self domain ]) ifFalse: [ ^ 'The key is not for subdomains' ].
	^ nil
]

{ #category : 'checking' }
EmailSignature >> problemWith: aPublicKey [
	"Why the signature is not valid, as a text, or nil when it is valid."

	^ self problem ifNil: [ (self problemOfKey: aPublicKey) ifNil: [ self bodyProblem ifNil: [ self fieldsProblemWith: aPublicKey ] ] ]
]

{ #category : 'accessing' }
EmailSignature >> selector [
	"Which key of the domain signed, or nil."

	^ tags at: 's'
]

{ #category : 'initialization' }
EmailSignature >> setMessage: aMessage field: aField [
	"A malformed field has no tags, and is a #problem."

	message := aMessage.
	field := aField.
	tags := [ EmailTagList from: aField rawText ]
		        on: EmailInvalidValue
		        do: [ :error | error return: (EmailTagList from: '') ]
]

{ #category : 'accessing' }
EmailSignature >> signedBodySize [
	"How many bytes of the body are signed, or nil when all are. The body can then have other text after them."

	^ self numberAt: 'l'
]

{ #category : 'private' }
EmailSignature >> signedFields [
	"The fields in the order of the signature, then the signature itself without its value: RFC 6376, 3.7. When a name is there twice, the last field is taken first (5.4.2). A field that is not there counts as nothing."

	| fields form |
	form := self canonicalizerAt: 1.
	fields := Dictionary new.
	message header fields
		reject: [ :each | each == field ]
		thenDo: [ :each | (fields at: each name asLowercase ifAbsentPut: [ OrderedCollection new ]) add: each ].
	^ ByteArray streamContents: [ :stream |
			  self signedNames do: [ :name |
					  (fields at: name asLowercase ifAbsent: [ #(  ) ]) ifNotEmpty: [ :same |
							  stream
								  nextPutAll: (form canonicalField: same removeLast bytes);
								  nextPutAll: #[ 13 10 ] ] ].
			  stream nextPutAll: (form canonicalField: self fieldWithoutValue) ]
]

{ #category : 'accessing' }
EmailSignature >> signedNames [
	"The names of the fields that are signed."

	^ tags wordsAt: 'h'
]

{ #category : 'accessing' }
EmailSignature >> time [
	"When the message was signed, or nil."

	^ self timeAt: 't'
]

{ #category : 'private' }
EmailSignature >> timeAt: aName [
	"RFC 6376, 3.5 has numbers up to 10^12, which is after the year 200000."

	^ (self numberAt: aName) ifNotNil: [ :seconds | DateAndTime fromUnixTime: (seconds min: 1e12 asInteger) ]
]

{ #category : 'private' }
EmailSignature >> timeProblemAt: aDateAndTime [

	(#( 't' 'x' 'l' ) allSatisfy: [ :each | (tags at: each) isNil or: [ (self numberAt: each) isNotNil ] ]) ifFalse: [ ^ 'A number is malformed' ].
	self expiration ifNil: [ ^ nil ].
	(self time isNotNil and: [ self time > self expiration ]) ifTrue: [ ^ 'The signature expires before its time' ].
	^ aDateAndTime > self expiration ifTrue: [ 'The signature has expired' ] ifFalse: [ nil ]
]
