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
								self assert: (EmailCharset utf8 decode: (self contentOfWord: word) ifInvalid: [ self fail: word ]) isNotEmpty ] ] ].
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
		(EmailField name: 'References' text: attack) } do: [ :field |
			| message |
			message := EmailMessage fromBytes: field bytes.
			self assert: message header fields size equals: 1.
			self assertEmpty: message content ]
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
EmailFieldWriterTest >> testSpacesAreKept [

	#( ' a' 'a ' 'a  b' 'aé  b' ) do: [ :each | self assert: (EmailField name: 'Subject' text: each) text equals: each ]
]

{ #category : 'tests' }
EmailFieldWriterTest >> testTextThatLooksEncoded [

	self assert: (EmailField name: 'Subject' text: '=?utf-8?Q?x?= y') text equals: '=?utf-8?Q?x?= y'
]
