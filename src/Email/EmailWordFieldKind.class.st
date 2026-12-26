"
I am the kind of a field whose value is words for programs, such as MIME-Version or Received. I write the words as they are, because an encoded word has no meaning there.

```smalltalk
(EmailField name: 'MIME-Version' text: '1.0') text. ""'1.0'""
```
"
Class {
	#name : 'EmailWordFieldKind',
	#superclass : 'EmailFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailWordFieldKind class >> names [

	^ #( 'mime-version' 'content-transfer-encoding' 'received' 'return-path' 'dkim-signature' 'authentication-results'
	     'auto-submitted' 'precedence' )
]

{ #category : 'reading' }
EmailWordFieldKind >> check: aString onFault: aBlock [
	"Nobody shows these words, and programs find their own faults in them."

	
]

{ #category : 'writing' }
EmailWordFieldKind >> write: aString with: aFieldWriter [
	"A date or an identifier that a reader could not read is refused."

	self
		check: aString
		onFault: [ :kind | EmailInvalidValue signal: 'This value cannot be read: ' , (aString printString truncateWithElipsisTo: 60) ].
	aFieldWriter writeWords: aString
]
