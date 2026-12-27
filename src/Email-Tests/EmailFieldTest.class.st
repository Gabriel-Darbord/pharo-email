Class {
	#name : 'EmailFieldTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailFieldTest >> testAddressGroups [

	| field |
	field := self field: 'To' value: 'Friends (all): ana@example.org, Bob <bob@example.org>;, undisclosed:;, cleo@example.com'.
	self assert: (field addressEntries collect: [ :each | each addresses size ]) equals: #( 2 0 1 ).
	self assert: field addressEntries first name equals: 'Friends'.
	self assert: field addresses size equals: 3
]

{ #category : 'tests' }
EmailFieldTest >> testAddressParts [

	| address |
	address := EmailAddress fromString: '"a \"b\"@c"@example.org'.
	self assert: address localPart equals: 'a "b"@c'.
	self assert: address domain equals: 'example.org'.
	self assert: address address equals: '"a \"b\"@c"@example.org'.
	self assert: (EmailAddress fromString: 'x . y @ example . org') address equals: 'x.y@example.org'.
	self assert: (EmailAddress fromString: 'x@[192.0.2.1]') domain equals: '[192.0.2.1]'
]

{ #category : 'tests' }
EmailFieldTest >> testAddresses [

	| addresses |
	addresses := (self
		              field: 'To'
		              value:
		              'Ana <ana@example.org>, "Roe, Bob" <bob@example.org>, cleo@example.com (Cleo), <@route.example.org:dan@example.org>')
		             addresses.
	self assert: (addresses collect: [ :each | each displayName ]) equals: #( 'Ana' 'Roe, Bob' 'Cleo' nil ).
	self
		assert: (addresses collect: [ :each | each address ])
		equals: #( 'ana@example.org' 'bob@example.org' 'cleo@example.com' 'dan@example.org' )
]

{ #category : 'tests' }
EmailFieldTest >> testAddressesAreEqualWhenDomainsDifferInCase [

	self assert: (EmailAddress fromString: 'Ana <ana@Example.org>') equals: (EmailAddress fromString: '"Ana" <ana@example.ORG>').
	self deny: (EmailAddress fromString: 'ana@example.org') equals: (EmailAddress fromString: 'Ana@example.org')
]

{ #category : 'tests' }
EmailFieldTest >> testBrokenAddresses [

	{
		('Ana <ana@example.org' -> 'ana@example.org').
		('Ana ana@example.org' -> 'ana@example.org').
		('ana@example.org; bob@example.org' -> 'ana@example.org').
		('Ana Roe <ana@example.org> (at work' -> 'ana@example.org').
		('"Ana <ana@example.org>' -> 'ana@example.org').
		('MAILER-DAEMON' -> 'MAILER-DAEMON').
		('MAILER-DAEMON <>' -> '').
		('' -> nil) } do: [ :each |
			| addresses |
			addresses := (self field: 'From' value: each key) addresses.
			self assert: (addresses ifEmpty: [ nil ] ifNotEmpty: [ addresses first address ]) equals: each value ]
]

{ #category : 'tests' }
EmailFieldTest >> testDateIsWrittenAsItIsRead [

	#( 'Fri, 21 Nov 1997 09:55:06 -0600' 'Mon, 05 Jan 2026 07:08:09 +0530' 'Thu, 29 Feb 2024 23:00:00 -0330' ) do: [ :each |
		self assert: (EmailDateParser textOf: (EmailDateParser parse: each)) equals: each ]
]

{ #category : 'tests' }
EmailFieldTest >> testDates [

	{
		('Fri, 21 Nov 1997 09:55:06 -0600' -> '1997-11-21T09:55:06-06:00').
		('21 Nov 97 09:55 GMT' -> '1997-11-21T09:55:00+00:00').
		('Fri, 21 Nov 1997 09(comment):   55  :  06 -0600' -> '1997-11-21T09:55:06-06:00').
		('1 Jan 2000 23:59:60 +0000' -> '2000-01-02T00:00:00+00:00').
		('Thu, 1 Jan 26 00:00:00 EST (New York)' -> '2026-01-01T00:00:00-05:00').
		('31 Feb 2020 00:00:00 +0000' -> nil).
		('Mon, 21 Aug 95 13:30:57 -600' -> '1995-08-21T13:30:57-06:00').
		('yesterday' -> nil) } do: [ :each |
			| date |
			date := (self field: 'Date' value: each key) date.
			self assert: (date ifNotNil: [ date asString ]) equals: each value ]
]

{ #category : 'tests' }
EmailFieldTest >> testEncodedWords [

	{
		('=?iso-8859-1?q?Andr=E9?=' -> 'André').
		('=?utf-8?B?w6k=?= =?utf-8?B?w6k=?=' -> 'éé').
		('a =?utf-8?Q?b?= c' -> 'a b c').
		('=?utf-8*en?Q?b_c?=' -> 'b c').
		('=?iso-2022-jp?B?GyRCRnxLXBsoQg==?=' -> '日本').
		('=?utf-8?X?b?=' -> '=?utf-8?X?b?=').
		('=?utf-8?Q?b' -> '=?utf-8?Q?b') } do: [ :each | self assert: (self field: 'Subject' value: each key) text equals: each value ]
]

{ #category : 'tests' }
EmailFieldTest >> testFieldsWithTheSameName [

	| header |
	header := (self read: 'To: a@example.org
Subject: x
TO: b@example.org') header.
	self assert: (header fieldsNamed: 'to') size equals: 2.
	self assert: (header addressesOf: 'to') size equals: 2.
	self assert: (header at: 'absent') isNil
]

{ #category : 'tests' }
EmailFieldTest >> testFileNames [
	"All forms that RFC 2231 has, and those that programs write against it."

	{
		('filename=plain.txt' -> 'plain.txt').
		('filename="a;b \"c\".txt"' -> 'a;b "c".txt').
		('filename=two words.txt' -> 'two words.txt').
		('filename*=utf-8''''caf%C3%A9.txt' -> 'café.txt').
		('filename*=iso-8859-1''fr''caf%E9.txt' -> 'café.txt').
		('filename*0=one; filename*1=two.txt' -> 'onetwo.txt').
		('filename*1=two.txt; filename*0=one' -> 'onetwo.txt').
		('filename*0*=utf-8''''caf%C3; filename*1*=%A9; filename*2="%41.txt"' -> 'café%41.txt').
		('filename="=?utf-8?Q?caf=C3=A9.txt?="' -> 'café.txt').
		('filename="café.txt"' -> 'café.txt').
		('filename="C:\new\x.txt"' -> 'C:\new\x.txt').
		('filename="old.txt"; filename*=utf-8''''new.txt' -> 'new.txt').
		('FILENAME=x.txt' -> 'x.txt').
		('filename="open.txt' -> 'open.txt').
		('filename*=no-quotes.txt' -> 'no-quotes.txt').
		('filename*=utf-8''''bad%ZZ.txt' -> 'bad%ZZ.txt') } do: [ :each |
			self
				assert: ((self field: 'Content-Disposition' value: 'attachment; ' , each key) parameterizedValue at: 'filename')
				equals: each value ]
]

{ #category : 'tests' }
EmailFieldTest >> testIdentifiers [

	self
		assert:
		(self field: 'References' value: (self crlf: '<1@example.org> (first)| <2@example.org><3 @example.org>')) identifiers
		equals: #( '1@example.org' '2@example.org' '3@example.org' ).
	self assert: (self field: 'In-Reply-To' value: 'Your message of Friday') identifiers equals: #(  )
]

{ #category : 'tests' }
EmailFieldTest >> testLetterCutBetweenTwoEncodedWords [
	"The two bytes of é are in two words."

	self assert: (self field: 'Subject' value: '=?utf-8?Q?caf=C3?= =?utf-8?Q?=A9?=') text equals: 'café'
]

{ #category : 'tests' }
EmailFieldTest >> testTextIsUtf8 [
	"RFC 6532."

	self assert: (self field: 'Subject' value: 'Café 😀') text equals: 'Café 😀'
]

{ #category : 'tests' }
EmailFieldTest >> testTextThatIsNotUtf8 [

	| message |
	message := EmailMessage fromBytes: #[ 83 117 98 106 101 99 116 58 32 233 13 10 13 10 ].
	self assert: message subject equals: 'é'.
	self assert: (message faults first: 1) first kind equals: #undecodableHeader
]

{ #category : 'tests' }
EmailFieldTest >> testTextUnfolds [

	self
		assert: (self field: 'Subject' value: 'one' , String crlf , ' two' , String crlf , String tab , 'three') text
		equals: 'one two' , String tab , 'three'
]
