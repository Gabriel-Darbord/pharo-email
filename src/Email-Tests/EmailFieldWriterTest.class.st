Class {
	#name : 'EmailFieldWriterTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailFieldWriterTest >> assert: aName with: aString isWrittenAs: anArrayOfLines [

	self assert: (EmailField name: aName text: aString) bytes utf8Decoded equals: (String streamContents: [ :stream |
				 anArrayOfLines do: [ :each |
						 stream
							 nextPutAll: each;
							 crlf ] ])
]

{ #category : 'tests' }
EmailFieldWriterTest >> contentOfWord: aString [

	| pieces |
	pieces := aString splitOn: $?.
	^ EmailContentDecoder decode: (pieces at: 4) asByteArray encoding: (pieces third = 'B'
			   ifTrue: [ 'base64' ]
			   ifFalse: [ 'quoted-printable' ])
]

{ #category : 'tests' }
EmailFieldWriterTest >> testAddresses [

	self
		assert: 'To'
		with: 'Ana <ana@example.org>, "Roe, Bob" <bob@example.org>, J. Doe <j@example.org>, René <rene@example.org>'
		isWrittenAs: #( 'To: Ana <ana@example.org>, "Roe, Bob" <bob@example.org>, "J. Doe"'
			   ' <j@example.org>, =?utf-8?B?UmVuw6k=?= <rene@example.org>' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testEncodedWordHasWholeCharacters [

	{
		(String new: 200 withAll: $é).
		(String new: 100 withAll: (Character value: 16r1F600)).
		(String new: 300 withAll: (Character value: 16r4E2D)).
		((String new: 60 withAll: $a) , (String new: 100 withAll: $é)) } do: [ :text |
			| lines |
			lines := (EmailField name: 'Subject' text: text) bytes asString lines.
			lines do: [ :each | self assert: each size <= 76 ].
			lines do: [ :line |
					(line substrings: ' ') do: [ :word |
							(word beginsWith: '=?') ifTrue: [
								self denyEmpty: (EmailCharset utf8 decode: (self contentOfWord: word) ifInvalid: [ self fail: word ]) ] ] ].
			self assert: (EmailField name: 'Subject' text: text) text equals: text ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testGroups [

	self
		assert: 'To'
		with: 'Friends: ana@example.org, bob@example.org;, undisclosed:;'
		isWrittenAs: #( 'To: Friends: ana@example.org, bob@example.org ;, undisclosed: ;' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testInvalidDatesAndIdentifiers [

	{
		('Date' -> 'soon').
		('Date' -> 'Fri, 21 Nov 1997 09:55:06 +0060').
		('Message-ID' -> 'missing').
		('Message-ID' -> '<missing>') } do: [ :each |
		self should: [ EmailField name: each key text: each value ] raise: EmailInvalidValue ].
	#( 'missing' '@example.org' 'a@' 'a b@example.org' 'a@b@example.org' 'a@example..org' '' ) do: [ :each |
		self should: [ EmailIdentifierParser checkedIdentifier: each ] raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testInvalidDomains [
	"RFC 5322, 3.4.1: there is a word on each side of a dot."

	#( 'dept..example.com' '.example.com' 'example.com.' '[' 'a b' '' ) do: [ :each |
			| address |
			address := EmailAddress displayName: nil localPart: 'zoe' domain: each.
			self deny: address isValid.
			self should: [ EmailField name: 'To' addresses: { address } ] raise: EmailInvalidValue ].
	#( 'example.com' 'localhost' '[192.0.2.1]' '[IPv6:2001:db8::1]' 'bücher.example' ) do: [ :each |
		self assert: (EmailAddress displayName: nil localPart: 'zoe' domain: each) isValid ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testInvalidNamesAndAddresses [

	{
		[ EmailField name: 'Bad Name' text: 'x' ].
		[ EmailField name: 'X:Y' text: 'x' ].
		[ EmailField name: '' text: 'x' ].
		[ EmailField name: 'To' text: 'nobody' ].
		[ EmailField name: 'To' text: 'a@example.org b@example.org' ].
		[ EmailField name: 'To' addresses: { (EmailAddress displayName: nil localPart: 'a' domain: 'example.org>, <b@example.org') } ].
		[ EmailField name: 'To' addresses: { (EmailAddress displayName: nil localPart: (self crlf: 'a|') domain: 'example.org') } ].
		[ EmailField name: 'Content-Type' value: 'text/plain' parameters: { ('a b' -> 'x') } asDictionary ].
		[ EmailField name: 'Content-Type' value: (self crlf: 'text/plain|X: y') parameters: Dictionary new ].
		[ EmailIdentifierParser textOf: #( 'a> <b' ) ] } do: [ :each | self should: each raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testLineBreakCannotAddAField [

	| attack |
	attack := String streamContents: [ :stream |
			          stream
				          << 'x';
				          crlf;
				          << 'Bcc: evil@example.org';
				          crlf;
				          crlf;
				          << 'body' ].
	self assert: 'Subject' with: attack isWrittenAs: #( 'Subject: x Bcc: evil@example.org body' ).
	{
		(EmailField name: 'To' addresses: { (EmailAddress displayName: attack localPart: 'a' domain: 'example.org') }).
		(EmailField name: 'Content-Type' value: 'text/plain' parameters: { ('name' -> attack) } asDictionary).
		(EmailField name: 'X-Note' text: attack).
		(EmailField name: 'Received' text: attack) } do: [ :field |
			| message |
			message := EmailMessage fromBytes: field bytes.
			self assert: message header fields size equals: 1.
			self assertEmpty: message content ].
	self should: [ EmailField name: 'References' text: attack ] raise: EmailInvalidValue
]

{ #category : 'tests' }
EmailFieldWriterTest >> testLongTextIsFolded [

	self
		assert: 'Subject'
		with: 'one two three four five six seven eight nine ten eleven twelve thirteen fourteen'
		isWrittenAs: #( 'Subject: one two three four five six seven eight nine ten eleven twelve'
			   ' thirteen fourteen' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testLongWords [
	"A line has at most 998 bytes: RFC 5322, 2.1.1."

	| identifier field |
	identifier := (String new: 983 withAll: $m) , '@example.org'.
	field := EmailField name: 'Message-ID' identifiers: { identifier }.
	self assert: (field bytes asString lines collect: [ :each | each size ] as: Array) equals: #( 11 998 ).
	self assert: field identifiers asArray equals: { identifier }.
	{
		[ EmailField name: 'Message-ID' identifiers: { ('m' , identifier) } ].
		[ EmailField name: 'Received' text: (String new: 998 withAll: $x) ].
		[ EmailField name: 'To' text: (String new: 1000 withAll: $x) , '@example.org' ].
		[ EmailField name: (String new: 998 withAll: $X) text: 'x' ].
		[ EmailField name: 'Content-Type' value: 'text/' , (String new: 1000 withAll: $x) parameters: Dictionary new ] } do: [ :each |
		self should: each raise: EmailInvalidValue ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testNamesOfAddressesAreReadBack [

	#( 'a "b" \c' 'x@y.z' 'Équipe, one' '=?x?=' 'a(b)' ':;<>' ) do: [ :each |
			| address |
			address := EmailAddress displayName: each localPart: 'a b' domain: 'example.org'.
			self assert: (EmailField name: 'To' addresses: { address }) addresses equals: { address } ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testNamesOfFilesAreReadBack [

	{
		'a b;c.txt'.
		'a"b\c'.
		''.
		'café =?x?= %41.txt'.
		'=?utf-8?Q?x?='.
		(String new: 300 withAll: $x).
		(String new: 300 withAll: (Character value: 16r4E2D)) } do: [ :name |
			| field |
			field := EmailField name: 'Content-Disposition' value: 'attachment' parameters: { ('filename' -> name) } asDictionary.
			self assert: (field parameterizedValue at: 'filename') equals: name.
			field bytes asString lines do: [ :each | self assert: each size <= 78 ] ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testOnlyWordsThatNeedItAreEncoded [

	self assert: 'Subject' with: 'Un café noir' isWrittenAs: #( 'Subject: Un =?utf-8?B?Y2Fmw6k=?= noir' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testParameters [

	self
		assert: 'Content-Type'
		with: 'text/plain; charset=utf-8; name="a b.txt"'
		isWrittenAs: #( 'Content-Type: text/plain; charset=utf-8; name="a b.txt"' ).
	self
		assert: 'Content-Disposition'
		with: 'attachment; filename="café.txt"'
		isWrittenAs: #( 'Content-Disposition: attachment; filename*=utf-8''''caf%C3%A9.txt' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testPlainText [

	self assert: 'Subject' with: 'Hello  ' trimBoth isWrittenAs: #( 'Subject: Hello' ).
	self assert: 'Subject' with: '' isWrittenAs: #( 'Subject:' )
]

{ #category : 'tests' }
EmailFieldWriterTest >> testQuotedTextsMakeShortLines [
	"A backslash goes before each of these characters."

	'"\' do: [ :character |
			| text field address |
			#( 30 35 60 ) do: [ :size |
					text := String new: size withAll: character.
					field := EmailField name: 'Content-Disposition' value: 'attachment' parameters: { ('filename' -> text) } asDictionary.
					self assert: (field parameterizedValue at: 'filename') equals: text.
					field bytes asString lines do: [ :each | self assert: each size <= 76 ].
					address := EmailAddress displayName: text localPart: 'ana' domain: 'example.org'.
					field := EmailField name: 'To' addresses: { address }.
					self assert: field addresses equals: { address }.
					field bytes asString lines do: [ :each | self assert: each size <= 76 ] ] ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testSpacesAreKept [

	#( ' a' 'a ' 'a  b' 'aé  b' ) do: [ :each | self assert: (EmailField name: 'Subject' text: each) text equals: each ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testTextThatLooksEncoded [

	self assert: (EmailField name: 'Subject' text: '=?utf-8?Q?x?= y') text equals: '=?utf-8?Q?x?= y'
]
