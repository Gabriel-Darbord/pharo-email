"
I check signatures that dkimpy made, and those that this project makes. The files are in `data/dkimpy`.
"
Class {
	#name : 'EmailSignatureTest',
	#superclass : 'EmailTestCase',
	#instVars : [
		'privateKey',
		'publicKey'
	],
	#category : 'Email-Tests-Signatures',
	#package : 'Email-Tests',
	#tag : 'Signatures'
}

{ #category : 'support' }
EmailSignatureTest >> message [

	^ self read: (self crlf: 'From: Ana <ana@example.org>|To: bo@example.com|Subject:  Two   words|| Hello  you |||')
]

{ #category : 'support' }
EmailSignatureTest >> problemWithTags: aString [
	"The problem of a signature with these tags in place of the usual ones."

	| tags |
	tags := OrderedDictionary newFromPairs: #( 'v' '1' 'a' 'rsa-sha256' 'd' 'example.org' 's' 'mail' 'h' 'from' 'bh' 'AAAA' 'b' 'AAAA' ).
	(aString splitOn: $;) do: [ :each | tags at: (each copyUpTo: $=) trimBoth put: (each copyAfter: $=) ].
	^ (self read: (String streamContents: [ :stream |
			   stream << 'DKIM-Signature: '.
			   tags associations do: [ :each | stream << each key << '=' << each value ] separatedBy: [ stream << '; ' ].
			   stream << String crlf << String crlf ])) signatures first problem
]

{ #category : 'support' }
EmailSignatureTest >> problemsIn: aString [
	"The problem of each signature of a message."

	^ (self read: aString) signatures collect: [ :each | each problemWith: publicKey ]
]

{ #category : 'running' }
EmailSignatureTest >> setUp [

	super setUp.
	privateKey := EmailPrivateKey fromPem: (EmailTestFiles textOf: 'test.private').
	publicKey := EmailPublicKey fromRecord: (EmailTestFiles textOf: 'test.txt')
]

{ #category : 'support' }
EmailSignatureTest >> signedText [
	"The text of a message with a signature."

	| message |
	message := self message.
	self signer sign: message.
	^ message asByteArray utf8Decoded
]

{ #category : 'support' }
EmailSignatureTest >> signer [

	^ EmailSigner domain: 'example.org' selector: 'mail' key: privateKey
]

{ #category : 'tests' }
EmailSignatureTest >> testADomainThatIsNone [
	"The attack of the file: a DNS name that ends early."

	self
		assert: (self problemsIn: (EmailTestFiles textOf: 'test.message.baddomain'))
		equals: #( 'The domain or the selector is malformed' )
]

{ #category : 'tests' }
EmailSignatureTest >> testAnotherKey [

	| other |
	other := EmailPublicKey fromRecord: (EmailTestFiles textOf: '2048_testkey_PKCS8.key.pub.txt').
	self
		assert: ((self read: self signedText) signatures first problemWith: other)
		equals: 'The signed fields were changed, or the key is another one'
]

{ #category : 'tests' }
EmailSignatureTest >> testBccIsNotSigned [

	| message |
	message := self read: (self crlf: 'From: ana@example.org|Bcc: bo@example.org||Hello').
	self signer sign: message.
	self assert: message signatures first signedNames equals: #( 'From' 'From' ).
	self assert: ((EmailMessage fromBytes: message bytesToSend) signatures first isValidWith: publicKey)
]

{ #category : 'tests' }
EmailSignatureTest >> testCanonicalForms [
	"The example of RFC 6376, 3.4.5."

	| simple relaxed body |
	simple := EmailCanonicalizer named: 'simple'.
	relaxed := EmailCanonicalizer named: 'relaxed'.
	body := (self crlf: ' C |D \ E|||' ) copyReplaceAll: '\' with: String tab.
	self assert: (simple canonicalBody: body asByteArray) asString equals: ((self crlf: ' C |D \ E|') copyReplaceAll: '\' with: String tab).
	self assert: (relaxed canonicalBody: body asByteArray) asString equals: (self crlf: ' C|D E|').
	body := (self crlf: 'B : Y\|\Z  ') copyReplaceAll: '\' with: String tab.
	self assert: (simple canonicalField: body asByteArray) asString equals: body.
	self assert: (relaxed canonicalField: body asByteArray) asString equals: 'b:Y Z'
]

{ #category : 'tests' }
EmailSignatureTest >> testChanges [

	| text |
	text := self signedText.
	self assert: (self problemsIn: (text copyReplaceAll: 'Hello' with: 'Hallo')) equals: #( 'The body was changed' ).
	{
		(text copyReplaceAll: 'Two' with: 'Ten').
		(text copyReplaceAll: 'To: bo' with: 'From: eve@example.com' , String crlf , 'To: bo').
		('From: eve@example.com' , String crlf , text) } do: [ :each |
		self assert: (self problemsIn: each) equals: #( 'The signed fields were changed, or the key is another one' ) ]
]

{ #category : 'tests' }
EmailSignatureTest >> testEachChangedByteIsFound [
	"In a signed field or in the body, of a message that dkimpy signed."

	| text start |
	text := EmailTestFiles textOf: 'rfc6376.signed.rsa.msg'.
	start := text findString: 'From: Joe'.
	start to: text size do: [ :index |
		| changed |
		(text at: index) isSeparator ifFalse: [
			changed := text copy.
			changed at: index put: ((text at: index) = $x ifTrue: [ $y ] ifFalse: [ $x ]).
			self deny: (self problemsIn: changed) equals: #( nil ) ] ]
]

{ #category : 'tests' }
EmailSignatureTest >> testEmptyBody [
	"RFC 6376, 3.4.3 and 3.4.4: the simple form of nothing is one line end, and the relaxed form is nothing."

	{
		('simple' -> (self crlf: '|')).
		('relaxed' -> '') } do: [ :each |
		self assert: ((EmailCanonicalizer named: each key) canonicalBody: #[  ]) asString equals: each value.
		self assert: ((EmailCanonicalizer named: each key) canonicalBody: #[ 13 10 13 10 ]) asString equals: each value ]
]

{ #category : 'tests' }
EmailSignatureTest >> testKeysThatAreNotForTheSignature [

	| signature |
	signature := (self read: self signedText) signatures first.
	self assert: (signature problemWith: (EmailPublicKey fromRecord: 'v=DKIM1; p=')) equals: 'The key was withdrawn'.
	self assert: (signature problemWith: (EmailPublicKey fromRecord: 't=s; ' , (EmailTestFiles textOf: 'test.txt'))) isNil.
	signature := (self read: (self signedText copyReplaceAll: 'd=example.org' with: 'd=example.org; i=a@b.example.org')) signatures first.
	self
		assert: (signature problemWith: (EmailPublicKey fromRecord: 't=s; ' , (EmailTestFiles textOf: 'test.txt')))
		equals: 'The key is not for subdomains'
]

{ #category : 'tests' }
EmailSignatureTest >> testLifetime [

	| message signature |
	message := self message.
	signature := (self signer
		              time: DateAndTime now - 2 hours;
		              lifetime: 1 hour;
		              yourself) sign: message.
	self assert: signature expiration equals: signature time + 1 hour.
	self assert: (signature problemWith: publicKey) equals: 'The signature has expired'.
	self assert: (signature problemAt: signature time) isNil
]

{ #category : 'tests' }
EmailSignatureTest >> testMalformedBase64 [

	self assert: (self problemsIn: (self crlf: 'DKIM-Signature: v=1; a=rsa-sha256; d=a.example; s=b; h=from; bh=***; b=***||')) equals: #( 'The body was changed' )
]

{ #category : 'tests' }
EmailSignatureTest >> testMalformedField [

	self assert: (self problemsIn: (self crlf: 'DKIM-Signature: nothing|DKIM-Signature:|DKIM-Signature: v=1; v=1||')) equals: (Array new: 3 withAll: 'The tag v is missing')
]

{ #category : 'tests' }
EmailSignatureTest >> testPartOfTheBodyIsSigned [
	"The tag l: what follows the signed part is not checked, and the signature says so."

	| message unsigned signature text bytes |
	message := self message.
	bytes := 'DKIM-Signature: v=1; a=rsa-sha256; c=simple; d=example.org; s=mail; h=from; l=6; bh={1}; b=' format: {
		         (SHA256 hashMessage: ' Hello' asByteArray) base64Encoded }.
	unsigned := EmailSignature message: message field: (EmailField name: 'DKIM-Signature' line: bytes asByteArray).
	text := bytes , (privateKey signatureOf: unsigned signedFields) base64Encoded , String crlf , message asByteArray utf8Decoded.
	signature := (self read: text , 'More') signatures first.
	self assert: signature signedBodySize equals: 6.
	self assert: (signature problemWith: publicKey) isNil.
	text := text first: (text findString: 'Hello' startingAt: bytes size) + 1.
	self assert: (self problemsIn: text) equals: #( 'The body is shorter than the part that is signed' )
]

{ #category : 'tests' }
EmailSignatureTest >> testRelaxedFormAllowsNewSpaces [

	| text |
	text := self signedText.
	self assert: (self problemsIn: (text copyReplaceAll: '  Two   words' with: ' Two' , String crlf , ' words')) equals: #( nil ).
	self assert: (self problemsIn: (text copyReplaceAll: 'Hello  you ' with: 'Hello you')) equals: #( nil )
]

{ #category : 'tests' }
EmailSignatureTest >> testSignAndCheck [

	#( 'simple' 'relaxed' ) do: [ :header |
		#( 'simple' 'relaxed' ) do: [ :body |
			| message signature |
			message := self message.
			signature := (self signer
				              headerForm: header;
				              bodyForm: body;
				              yourself) sign: message.
			self assert: (signature problemWith: publicKey) isNil.
			self assert: (self problemsIn: message asByteArray utf8Decoded) equals: #( nil ) ] ]
]

{ #category : 'tests' }
EmailSignatureTest >> testSignatureIsTheFirstField [

	| message |
	message := self message.
	self signer sign: message.
	self assert: message header fields first name equals: 'DKIM-Signature'.
	message asByteArray utf8Decoded lines do: [ :each | self assert: (each size between: 0 and: 78) ]
]

{ #category : 'tests' }
EmailSignatureTest >> testSignaturesOfDkimpy [

	| message signatures |
	message := self read: (EmailTestFiles textOf: 'rfc6376.signed.msg').
	signatures := message signatures.
	self assert: (signatures collect: [ :each | each selector ]) equals: #( 'brisbane' 'test' ).
	self assert: signatures first problem equals: 'The algorithm ed25519-sha256 is not supported'.
	self assert: (signatures second problemWith: publicKey) isNil.
	self assert: (signatures second isValidWith: publicKey).
	self assert: (self problemsIn: (EmailTestFiles textOf: 'rfc6376.signed.rsa.msg')) equals: #( nil )
]

{ #category : 'tests' }
EmailSignatureTest >> testTagsThatAreWrong [

	self assert: (self problemWithTags: 'v=1') isNil.
	{
		('v=2' -> 'The version is not 1').
		('a=rsa-sha1' -> 'The algorithm rsa-sha1 is not supported').
		('h=' -> 'The tag h is missing').
		('h=to' -> 'The field From is not signed').
		('c=other' -> 'The canonical form is not known').
		('d=a..b' -> 'The domain or the selector is malformed').
		('s=a/b' -> 'The domain or the selector is malformed').
		('i=ana@example.com' -> 'The identity is not in the domain').
		('i=ana@badexample.org' -> 'The identity is not in the domain').
		('l=-1' -> 'A number is malformed').
		('x=soon' -> 'A number is malformed').
		('t=20;x=10' -> 'The signature expires before its time').
		('x=10' -> 'The signature has expired') } do: [ :each | self assert: (self problemWithTags: each key) equals: each value ]
]

{ #category : 'tests' }
EmailSignatureTest >> testTwoSignatures [

	| message |
	message := self message.
	self signer sign: message.
	(EmailSigner domain: 'example.com' selector: 'list' key: privateKey) sign: message.
	self assert: (self problemsIn: message asByteArray utf8Decoded) equals: #( nil nil ).
	self assert: (message signatures collect: [ :each | each domain ]) equals: #( 'example.com' 'example.org' )
]

{ #category : 'tests' }
EmailSignatureTest >> testWhatASignatureSays [

	| signature |
	signature := (self read: (EmailTestFiles textOf: 'rfc6376.signed.rsa.msg')) signatures first.
	self assert: signature domain equals: 'football.example.com'.
	self assert: signature keyName equals: 'test._domainkey.football.example.com'.
	self assert: signature identity equals: '@football.example.com'.
	self assert: signature signedNames equals: #( 'from' 'to' 'subject' 'date' 'message-id' 'from' 'subject' 'date' ).
	self assert: signature time equals: (DateAndTime fromUnixTime: 1527915362).
	self assert: signature expiration isNil.
	self assert: signature signedBodySize isNil
]

{ #category : 'tests' }
EmailSignatureTest >> testWhatCannotBeSigned [

	self should: [ self signer sign: (self read: (self crlf: 'To: ana@example.org||Hello')) ] raise: EmailInvalidValue.
	{
		(EmailSigner domain: 'a.example' , String crlf , 'Bcc: eve@example.com' selector: 'mail' key: privateKey).
		(EmailSigner domain: 'example.org' selector: 'a; b=c' key: privateKey).
		(EmailSigner domain: '' selector: 'mail' key: privateKey).
		(self signer headerForm: 'other').
		(self signer bodyForm: 'relaxed; l=0').
		(self signer names: #( 'To' )) } do: [ :each |
		| message |
		message := self message.
		self should: [ each sign: message ] raise: EmailInvalidValue.
		self assert: message asByteArray equals: self message asByteArray ]
]
