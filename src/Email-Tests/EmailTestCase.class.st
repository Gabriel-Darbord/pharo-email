"
I am the superclass of the tests that read small messages written in the test.

```smalltalk
(EmailTestCase new read: 'Subject: Hello') subject. ""'Hello'""
```
"
Class {
	#name : 'EmailTestCase',
	#superclass : 'TestCase',
	#category : 'Email-Tests-Support',
	#package : 'Email-Tests',
	#tag : 'Support'
}

{ #category : 'testing' }
EmailTestCase class >> isAbstract [

	^ self == EmailTestCase
]

{ #category : 'support' }
EmailTestCase >> crlf: aString [
	"The string with a line end of mail for each |."

	^ aString copyReplaceAll: '|' with: String crlf
]

{ #category : 'support' }
EmailTestCase >> faultKindsOf: aString [

	^ (self read: aString) faults collect: [ :each | each kind ]
]

{ #category : 'support' }
EmailTestCase >> field: aName value: aString [
	"The field as it is read."

	^ (EmailMessage fromBytes: (String streamContents: [ :stream |
				    (stream << aName << ': ')
					    << aString;
					    crlf;
					    crlf ]) utf8Encoded) header fieldNamed: aName
]

{ #category : 'support' }
EmailTestCase >> read: aString [
	"The lines of a string in a method end with CR. Those of a message end with CRLF."

	^ EmailMessage fromString: (aString withLineEndings: String crlf)
]
