"
I write random messages: in many scripts, with nested parts and attached messages. The same seed gives the same contents; the boundaries are new each time.

```smalltalk
| writer pair |
writer := EmailRandomWriter seed: 112.
pair := writer next.
pair key isMessage. ""true""
pair value includesKey: 'type'. ""true""
```

Each message comes with what it must have, in the form of EmailDescriber. I make this from the random choices and not by reading, so that it can find an error of the writer.
"
Class {
	#name : 'EmailRandomWriter',
	#superclass : 'Object',
	#instVars : [
		'random'
	],
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'accessing' }
EmailRandomWriter class >> scripts [
	"Words of a script, with charsets that can write them."

	^ {
		  ('plan letter meeting tomorrow yes no' -> #( 'us-ascii' 'utf-8' 'iso-8859-1' )).
		  ('été garçon naïve Straße mañana œuvre' -> #( 'windows-1252' 'iso-8859-15' 'utf-8' )).
		  ('zażółć gęślą jaźń příliš žluťoučký' -> #( 'iso-8859-2' 'windows-1250' 'utf-8' )).
		  ('Καλημέρα κόσμε γράμμα αύριο' -> #( 'iso-8859-7' 'windows-1253' 'utf-8' )).
		  ('Привет мир письмо завтра' -> #( 'koi8-r' 'windows-1251' 'iso-8859-5' 'utf-8' )).
		  ('שלום עולם מכתב' -> #( 'windows-1255' 'utf-8' )).
		  ('مرحبا بالعالم رسالة' -> #( 'windows-1256' 'iso-8859-6' 'utf-8' )).
		  ('สวัสดี จดหมาย' -> #( 'windows-874' 'utf-8' )).
		  ('こんにちは 世界 手紙 カタカナ' -> #( 'iso-2022-jp' 'shift_jis' 'euc-jp' 'utf-8' )).
		  ('你好 世界 信件 明天' -> #( 'gbk' 'gb18030' 'big5' 'utf-8' )).
		  ('안녕하세요 세계 편지' -> #( 'euc-kr' 'utf-8' )).
		  ('नमस्ते दुनिया पत्र' -> #( 'utf-8' )).
		  ('😀 👩‍👩‍👧 𝄞 🇫🇷 ✉️' -> #( 'utf-8' )) }
]

{ #category : 'instance creation' }
EmailRandomWriter class >> seed: anInteger [

	^ self new setSeed: anInteger
]

{ #category : 'private' }
EmailRandomWriter >> address [
	"An address, and what it must have."

	| name local domain |
	name := self oneOf: {
			        ''.
			        (self wordsFrom: 1 to: 3).
			        'Ana "the first" Li'.
			        'Li, Ana'.
			        'Ana (home)'.
			        'A\B' }.
	local := self oneOf: #( 'ana' 'bo.li' 'c+list' 'd_e-f' ).
	domain := self oneOf: #( 'example.org' 'example.com' 'mail.example.org' ).
	^ (EmailAddress
		   displayName: (name ifEmpty: [ nil ])
		   localPart: local
		   domain: domain) -> {
		  name.
		  ('@' join: {
				   local.
				   domain }) }
]

{ #category : 'private' }
EmailRandomWriter >> addressesFrom: aNumber to: anotherNumber [

	^ (1 to: (self from: aNumber to: anotherNumber)) collect: [ :each | self address ]
]

{ #category : 'private' }
EmailRandomWriter >> addressesNamed: aName in: aDictionary [
	"One list in eight has a group."

	| pairs |
	pairs := self addressesFrom: 1 to: 5.
	(self from: 1 to: 8) = 1 ifTrue: [
		| members name |
		members := self addressesFrom: 0 to: 3.
		name := self wordsFrom: 1 to: 2.
		pairs := pairs copyWith: (EmailAddressGroup name: name addresses: (members collect: [ :each | each key ])) -> {
				         name.
				         (members collect: [ :each | each value ]) } ].
	aDictionary at: aName asLowercase put: (pairs collect: [ :each | each value ]).
	^ pairs collect: [ :each | each key ]
]

{ #category : 'private' }
EmailRandomWriter >> anyScript [

	^ self oneOf: self class scripts
]

{ #category : 'private' }
EmailRandomWriter >> binaryLeaf [

	| bytes type |
	bytes := self someBytes.
	type := self oneOf: #( 'application/octet-stream' 'image/png' 'audio/ogg' ).
	^ (EmailPart content: bytes type: type) -> (self found: type at: 'content' put: bytes base64Encoded)
]

{ #category : 'writing' }
EmailRandomWriter >> composedMessage [
	"A message made by EmailComposer: a text and a page, with attachments around them."

	| fields text page pairs body message |
	fields := OrderedDictionary new.
	text := self textIn: self anyScript.
	page := self textIn: self anyScript.
	pairs := (1 to: (self from: 0 to: 3)) collect: [ :index |
		         {
			         self someBytes.
			         self fileName } ].
	message := EmailMessage compose: [ :mail |
		           mail
			           subject: (fields at: 'subject' put: (self wordsFrom: 1 to: 25));
			           from: (self addressesNamed: 'From' in: fields);
			           to: (self addressesNamed: 'To' in: fields);
			           date: (self dateIn: fields);
			           text: text;
			           html: page.
		           pairs do: [ :each | mail attach: each first name: each second type: 'application/octet-stream' ] ].
	body := self found: 'multipart/alternative' at: 'parts' put: {
			        (self found: 'text/plain' at: 'text' put: text withUnixLineEndings).
			        (self found: 'text/html' at: 'text' put: page withUnixLineEndings) }.
	pairs ifNotEmpty: [
		body := self found: 'multipart/mixed' at: 'parts' put: { body } , (pairs collect: [ :each |
				         (self found: 'application/octet-stream' at: 'content' put: each first base64Encoded)
					         at: 'name' put: each second;
					         yourself ]) ].
	^ message -> (body
		   at: 'fields' put: fields;
		   yourself)
]

{ #category : 'private' }
EmailRandomWriter >> dateIn: aDictionary [

	| seconds |
	seconds := self from: 0 to: 4000000000.
	aDictionary at: 'date' put: seconds.
	^ (DateAndTime fromUnixTime: seconds) offset: ((self from: -48 to: 56) * 15) minutes
]

{ #category : 'private' }
EmailRandomWriter >> fileName [

	^ (self wordsFrom: 1 to: 8) , (self oneOf: #( '.txt' '.tar.gz' '' '; x=1.txt' '"q".txt' '%41.txt' '\.txt' ))
]

{ #category : 'private' }
EmailRandomWriter >> found: aType at: aName put: anObject [

	^ OrderedDictionary new
		  at: 'type' put: aType;
		  at: aName put: anObject;
		  yourself
]

{ #category : 'private' }
EmailRandomWriter >> from: aNumber to: anotherNumber [

	^ (random nextInteger: anotherNumber - aNumber + 1) + aNumber - 1
]

{ #category : 'private' }
EmailRandomWriter >> leafInMessage: aBoolean [
	"A part without parts. The text of a message has no name."

	| pair |
	pair := (self from: 1 to: 3) = 1
		        ifTrue: [ self binaryLeaf ]
		        ifFalse: [ self textLeaf ].
	(aBoolean or: [ (self from: 1 to: 3) = 1 ]) ifFalse: [ pair key fileName: (pair value at: 'name' put: self fileName) ].
	^ pair
]

{ #category : 'writing' }
EmailRandomWriter >> messageOfDepth: anInteger [
	"A message made part by part. Several authors need a sender: RFC 5322, 3.6.2."

	| message pair fields |
	message := EmailMessage new.
	fields := OrderedDictionary new.
	(self from: 1 to: 20) = 1 ifFalse: [ message header at: 'Subject' put: (fields at: 'subject' put: (self wordsFrom: 1 to: 25)) ].
	#( 'From' 'To' 'Cc' ) do: [ :name |
			(name = 'From' or: [ (self from: 1 to: 2) = 1 ]) ifTrue: [
				message header at: name putAddresses: (self addressesNamed: name in: fields) ] ].
	(message header fieldNamed: 'From') addressEntries size > 1 ifTrue: [
		message header at: 'Sender' putAddresses: { message from first } ].
	message header at: 'Date' put: (EmailDateParser textOf: (self dateIn: fields)).
	message header at: 'MIME-Version' put: '1.0'.
	pair := self partOfDepth: anInteger inMessage: true.
	pair key moveContentTo: message.
	^ message -> (pair value
		   at: 'fields' put: fields;
		   yourself)
]

{ #category : 'writing' }
EmailRandomWriter >> next [
	"A message, and what it must have."

	^ (self from: 1 to: 4) = 1
		  ifTrue: [ self composedMessage ]
		  ifFalse: [ self messageOfDepth: (self from: 0 to: 4) ]
]

{ #category : 'private' }
EmailRandomWriter >> oneOf: aCollection [

	^ aCollection at: (self from: 1 to: aCollection size)
]

{ #category : 'private' }
EmailRandomWriter >> partOfDepth: anInteger inMessage: aBoolean [

	| kind pairs subtype |
	kind := self from: 1 to: 10.
	(anInteger = 0 or: [ kind < 6 ]) ifTrue: [ ^ self leafInMessage: aBoolean ].
	(kind = 6 and: [ aBoolean not ]) ifTrue: [
		| pair |
		pair := self messageOfDepth: anInteger - 1.
		^ (EmailPart message: pair key) -> (self found: 'message/rfc822' at: 'parts' put: { pair value }) ].
	subtype := self oneOf: #( 'mixed' 'alternative' 'related' 'parallel' ).
	pairs := (1 to: (self from: 1 to: 4)) collect: [ :each | self partOfDepth: anInteger - 1 inMessage: false ].
	^ (EmailPart multipart: subtype parts: (pairs collect: [ :each | each key ]))
	  -> (self found: 'multipart/' , subtype at: 'parts' put: (pairs collect: [ :each | each value ]))
]

{ #category : 'initialization' }
EmailRandomWriter >> setSeed: anInteger [

	random := Random seed: anInteger
]

{ #category : 'private' }
EmailRandomWriter >> someBytes [

	^ (1 to: (self oneOf: #( 0 1 2 3 56 57 58 500 3000 ))) collect: [ :each | self from: 0 to: 255 ] as: ByteArray
]

{ #category : 'private' }
EmailRandomWriter >> textIn: aScript [
	"Lines that are long, empty, or look like something that a message is made of."

	^ String streamContents: [ :stream |
			  (self from: 0 to: 8) timesRepeat: [
					  | kind |
					  kind := self from: 1 to: 8.
					  kind = 1 ifTrue: [ stream << (self oneOf: #( '--' '-- ' 'From ' '.' '=' ' ' '--==' ': ' )) ].
					  kind = 2 ifFalse: [
						  stream << (self wordsOf: aScript from: 1 to: (kind = 3
									   ifTrue: [ 60 ]
									   ifFalse: [ 12 ])) ].
					  kind = 4 ifTrue: [ stream << (self oneOf: #( ' ' '=' '=20' ' .' '	' )) ].
					  stream << (self oneOf: {
								   String lf.
								   String crlf.
								   String cr }) ].
			  (self from: 1 to: 3) = 1 ifTrue: [ stream << (self wordsOf: aScript from: 1 to: 3) ] ]
]

{ #category : 'private' }
EmailRandomWriter >> textLeaf [
	"A text in UTF-8, as the project writes it, or in another charset, as the program gives it."

	| script text type charset |
	script := self anyScript.
	text := self textIn: script.
	type := self oneOf: #( 'text/plain' 'text/html' 'text/csv' ).
	charset := self oneOf: script value.
	^ ((self from: 1 to: 2) = 1
		   ifTrue: [ EmailPart new text: text type: type; yourself ]
		   ifFalse: [
				   EmailPart
					   content: ((TextEncoding named: charset) encode: text)
					   type: ('{1}; charset={2}' format: {
								    type.
								    charset }) ])
	  -> (self found: type at: 'text' put: text withUnixLineEndings)
]

{ #category : 'private' }
EmailRandomWriter >> wordsFrom: aNumber to: anotherNumber [

	^ self wordsOf: self anyScript from: aNumber to: anotherNumber
]

{ #category : 'private' }
EmailRandomWriter >> wordsOf: aScript from: aNumber to: anotherNumber [

	| words |
	words := aScript key substrings: ' '.
	^ String space join: ((1 to: (self from: aNumber to: anotherNumber)) collect: [ :each | self oneOf: words ])
]
