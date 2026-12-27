Class {
	#name : 'EmailCodingTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailCodingTest >> assert: aByteArray in: aName isRead: aString [

	self assert: ((EmailCharset named: aName) decode: aByteArray ifInvalid: [ self fail: aName ]) equals: aString
]

{ #category : 'tests' }
EmailCodingTest >> decode: aString encoding: aName [

	^ (EmailContentDecoder decode: aString asByteArray encoding: aName) asString
]

{ #category : 'tests' }
EmailCodingTest >> faultsIn: aString encoding: aName [

	| kinds |
	kinds := OrderedCollection new.
	EmailContentDecoder decode: aString asByteArray encoding: aName onFault: [ :kind | kinds add: kind ].
	^ kinds asArray
]

{ #category : 'tests' }
EmailCodingTest >> testBase64 [

	{
		('' -> '').
		('SGk=' -> 'Hi').
		('SGk' -> 'Hi').
		((self crlf: 'S G|k=') -> 'Hi').
		('SGk=SGk=' -> 'Hi').
		('S*G#k=' -> 'Hi') } do: [ :each | self assert: (self decode: each key encoding: 'base64') equals: each value ]
]

{ #category : 'tests' }
EmailCodingTest >> testBase64Faults [
	"RFC 4648, 4: a group of four characters has at most two `=`, and only as many as it needs. After whole groups, one is a wrong character."

	{
		('SGk=' -> #(  )).
		('SGk' -> #( #truncatedBase64 )).
		('S*Gk=' -> #( #invalidBase64 )).
		('SGk=SGk=' -> #( #dataAfterBase64 )).
		('QQ==' -> #(  )).
		('QQ=' -> #( #truncatedBase64 )).
		('QQ===' -> #( #dataAfterBase64 )).
		('QQ======' -> #( #dataAfterBase64 )).
		('QUI==' -> #( #dataAfterBase64 )).
		('QUJD' -> #(  )).
		('QUJD=' -> #( #invalidBase64 )) } do: [ :each |
		self assert: each key -> (self faultsIn: each key encoding: 'base64') asArray equals: each ]
]

{ #category : 'tests' }
EmailCodingTest >> testBase64InBlocks [
	"A block can end anywhere in a group of 4 characters."

	| bytes encoded |
	bytes := (1 to: 100) collect: [ :each | each * 7 \\ 256 ] as: ByteArray.
	encoded := EmailContentEncoder encode: bytes encoding: 'base64'.
	1 to: 9 do: [ :size |
			| output |
			output := ByteArray streamContents: [ :stream |
					          | decoder |
					          decoder := EmailContentDecoder encoding: 'base64' on: stream onFault: [ :kind | self fail: kind ].
					          encoded groupsOf: size atATimeDo: [ :block | decoder decodeBlock: block ].
					          decoder decodeBlock: (encoded last: encoded size \\ size).
					          decoder finish ].
			self assert: output equals: bytes ]
]

{ #category : 'tests' }
EmailCodingTest >> testBestEncoding [

	{
		('Hello' -> '7bit').
		((self crlf: 'one|two|') -> '7bit').
		('one' , String lf , 'two' -> 'quoted-printable').
		((self crlf: 'one|From two') -> 'quoted-printable').
		((String new: 79 withAll: $a) -> 'quoted-printable').
		((String new: 78 withAll: $a) -> '7bit').
		('Café noir pour tout le monde' -> 'quoted-printable').
		('日本語' -> 'base64').
		((String with: Character null) -> 'base64') } do: [ :each |
		self assert: (EmailContentEncoder bestEncodingFor: each key utf8Encoded) equals: each value ]
]

{ #category : 'tests' }
EmailCodingTest >> testCharsets [

	self assert: #[ 195 169 ] in: 'utf-8' isRead: 'é'.
	self assert: #[ 233 ] in: 'ISO-8859-1' isRead: 'é'.
	self assert: #[ 240 210 201 ] in: 'koi8-r' isRead: 'При'.
	self assert: #[ 214 208 ] in: 'gb2312' isRead: '中'.
	self assert: #[ 147 250 ] in: 'x-sjis' isRead: '日'.
	self assert: #[ 27 36 66 70 124 27 40 66 ] in: 'iso-2022-jp' isRead: '日'.
	self assert: 'Hi +ZeVnLIqe-!' asByteArray in: 'utf-7' isRead: 'Hi 日本語!'.
	self assert: 'a~{VP~}b~~' asByteArray in: 'hz-gb-2312' isRead: 'a中b~'.
	self assert: #[ 27 36 41 67 14 48 33 15 97 ] in: 'iso-2022-kr' isRead: '가a'
]

{ #category : 'tests' }
EmailCodingTest >> testEncodersAndDecoders [
	"What is encoded is decoded to the same bytes, in lines of at most 76 characters."

	| random |
	random := Random seed: 42.
	#( 'base64' 'quoted-printable' ) do: [ :encoding |
			#( 0 1 2 3 56 57 58 75 76 77 1000 ) do: [ :size |
					| bytes encoded |
					bytes := (1 to: size) collect: [ :each | (random nextInteger: 256) - 1 ] as: ByteArray.
					encoded := EmailContentEncoder encode: bytes encoding: encoding.
					encoded asString lines do: [ :each | self assert: each size <= 76 ].
					self assert: (EmailContentDecoder decode: encoded encoding: encoding) equals: bytes ] ]
]

{ #category : 'tests' }
EmailCodingTest >> testQuotedPrintable [

	{
		('a=3Db' -> 'a=b').
		('a=3db' -> 'a=b').
		((self crlf: 'one =|two') -> 'one two').
		((self crlf: 'one   |two') -> (self crlf: 'one|two')).
		((self crlf: 'one=  |two') -> 'onetwo').
		('a=zz' -> 'a=zz').
		('a=' -> 'a') } do: [ :each | self assert: (self decode: each key encoding: 'quoted-printable') equals: each value ]
]

{ #category : 'tests' }
EmailCodingTest >> testQuotedPrintableProtectsTheStartOfALine [

	| text encoded |
	text := (self crlf: 'From here|.|--x|end ').
	encoded := (EmailContentEncoder encode: text asByteArray encoding: 'quoted-printable') asString.
	self assert: encoded equals: (self crlf: '=46rom here|=2E|=2D-x|end=20').
	self assert: (self decode: encoded encoding: 'quoted-printable') equals: text
]

{ #category : 'tests' }
EmailCodingTest >> testUnknownCharsetIsGuessed [

	| charset |
	charset := EmailCharset named: 'x-none'.
	self deny: charset isKnown.
	self assert: (charset decode: #[ 195 169 ]) equals: 'é'.
	self assert: (charset decode: #[ 233 ]) equals: 'é'
]

{ #category : 'tests' }
EmailCodingTest >> testUnknownEncoding [

	self assert: (self decode: 'SGk=' encoding: 'x-none') equals: 'SGk='.
	self assert: (self faultsIn: 'SGk=' encoding: 'x-none') equals: #( #unknownEncoding )
]

{ #category : 'tests' }
EmailCodingTest >> testUuencode [

	| lines |
	lines := #( 'begin 644 x.txt' '%2&5L;&\' '`' 'end' '' ) joinUsing: String crlf.
	self assert: (self decode: lines encoding: 'x-uuencode') equals: 'Hello'
]
