"
I turn bytes into text, for a charset that a message names. Most of the work is done by the project Encoding. My subclasses add what mail needs and browsers do not: UTF-7, HZ and ISO-2022-KR, and a guess when the name is absent or unknown.

```smalltalk
(EmailCharset named: 'koi8-r') decode: #[ 240 210 201 ]. ""'При'""
(EmailCharset named: 'no-such-charset') isKnown. ""false""
```

I never fail. #decode:ifInvalid: tells when bytes do not fit the charset.
"
Class {
	#name : 'EmailCharset',
	#superclass : 'Object',
	#instVars : [
		'name'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'private' }
EmailCharset class >> encodingNamed: aString [

	{
		aString.
		(self otherNames at: aString ifAbsent: [ aString ]).
		(aString copyReplaceAll: '_' with: '-').
		(aString withoutPrefix: 'x-') } do: [ :label |
		(TextEncoding named: label ifAbsent: [ nil ]) ifNotNil: [ :encoding | encoding name = 'replacement' ifFalse: [ ^ encoding ] ] ].
	^ nil
]

{ #category : 'instance creation' }
EmailCharset class >> named: aString [
	"The charset with this name, in upper or lower case, or with one of the usual misspellings. For a name that nobody knows, answer a charset that guesses."

	| key |
	key := aString trimBoth asLowercase.
	self allSubclassesDo: [ :each | (each names includes: key) ifTrue: [ ^ each newNamed: key ] ].
	^ (self encodingNamed: key)
		  ifNil: [ EmailGuessedCharset newNamed: key ]
		  ifNotNil: [ :encoding | (EmailEncodingCharset newNamed: key) encoding: encoding ]
]

{ #category : 'accessing' }
EmailCharset class >> names [
	"The names of the charsets that I read, in lower case."

	^ #(  )
]

{ #category : 'private' }
EmailCharset class >> newNamed: aString [

	^ self new setName: aString
]

{ #category : 'private' }
EmailCharset class >> otherNames [
	"Names in messages that are not in the Encoding Standard, with one that is."

	^ {
		  ('latin-1' -> 'iso-8859-1').
		  ('8859_1' -> 'iso-8859-1').
		  ('cp932' -> 'shift_jis').
		  ('ms932' -> 'shift_jis').
		  ('cp936' -> 'gbk').
		  ('cp949' -> 'euc-kr').
		  ('ms949' -> 'euc-kr').
		  ('cp950' -> 'big5').
		  ('cp874' -> 'windows-874').
		  ('iso-2022-jp-1' -> 'iso-2022-jp').
		  ('iso-2022-jp-2' -> 'iso-2022-jp').
		  ('iso-2022-jp-ms' -> 'iso-2022-jp').
		  ('cp50220' -> 'iso-2022-jp') } asDictionary
]

{ #category : 'instance creation' }
EmailCharset class >> utf8 [

	^ self named: 'utf-8'
]

{ #category : 'converting' }
EmailCharset >> decode: aByteArray [
	"The text of the bytes. The character U+FFFD stands for bytes that cannot be read."

	^ self decode: aByteArray ifInvalid: [ ]
]

{ #category : 'converting' }
EmailCharset >> decode: aByteArray ifInvalid: aBlock [
	"Like #decode:, and evaluate aBlock when bytes do not fit me."

	^ self subclassResponsibility
]

{ #category : 'private' }
EmailCharset >> decode: aByteArray with: aTextEncoding ifInvalid: aBlock [

	^ [ aTextEncoding decodeStrictly: aByteArray ]
		  on: TextMalformedBytes
		  do: [ :error |
				  aBlock value.
				  error return: (aTextEncoding decode: aByteArray) ]
]

{ #category : 'testing' }
EmailCharset >> isKnown [

	^ true
]

{ #category : 'accessing' }
EmailCharset >> name [

	^ name
]

{ #category : 'printing' }
EmailCharset >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << name << ')'
]

{ #category : 'initialization' }
EmailCharset >> setName: aString [

	name := aString
]
