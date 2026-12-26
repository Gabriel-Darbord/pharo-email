"
I am the charset of a text whose charset is US-ASCII, absent or unknown. ASCII is read as it is. When there are other bytes, the text is wrong, but it can still be read: it is UTF-8 if the bytes are right for it, else windows-1252.

```smalltalk
(EmailCharset named: 'us-ascii') decode: #[ 67 97 102 195 169 ]. ""'Café'""
(EmailCharset named: 'us-ascii') decode: #[ 67 97 102 233 ]. ""'Café'""
```
"
Class {
	#name : 'EmailGuessedCharset',
	#superclass : 'EmailCharset',
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'accessing' }
EmailGuessedCharset class >> names [

	^ #( 'us-ascii' 'ascii' 'us_ascii' 'ansi_x3.4-1968' '646' '' )
]

{ #category : 'converting' }
EmailGuessedCharset >> decode: aByteArray ifInvalid: aBlock [

	(aByteArray allSatisfy: [ :byte | byte < 128 ]) ifTrue: [ ^ aByteArray asString ].
	aBlock value.
	^ [ TextEncoding utf8 decodeStrictly: aByteArray ]
		  on: TextMalformedBytes
		  do: [ :error | error return: ((TextEncoding named: 'windows-1252') decode: aByteArray) ]
]

{ #category : 'testing' }
EmailGuessedCharset >> isKnown [

	^ self class names includes: name
]
