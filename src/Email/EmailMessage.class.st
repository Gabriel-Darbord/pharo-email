"
I am an email message. Read one from bytes or from a file:

```smalltalk
| message |
message := EmailMessage fromString: 'From: Ana <ana@example.org>
Subject: =?utf-8?Q?Caf=C3=A9?=
Date: Fri, 21 Nov 1997 09:55:06 -0600

See you there.'.
message subject. ""'Café'""
message from first displayName. ""'Ana'""
message textToShow. ""'See you there.'""
message faults. ""an Array()""
```

Write a new one with #compose:. EmailComposer has the messages that its block can use:

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'Ana <ana@example.org>';
		to: 'bob@example.com';
		subject: 'Café';
		text: 'See you there.' ].
message asByteArray
```

Reading never fails. What is wrong in a message is in its #faults.
"
Class {
	#name : 'EmailMessage',
	#superclass : 'EmailPart',
	#instVars : [
		'lineEnd'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailMessage class >> fromBytes: aByteArray [

	^ EmailReader new readSource: (EmailSource bytes: aByteArray)
]

{ #category : 'instance creation' }
EmailMessage class >> fromFile: aFileReference [
	"Read the structure, and leave the contents in the file. The file must stay as it is as long as the message is used."

	^ EmailReader new readSource: (EmailSource file: aFileReference)
]

{ #category : 'instance creation' }
EmailMessage class >> fromString: aString [
	"Characters that are not ASCII become UTF-8. When the string has the bytes of a message, use #fromBytes:."

	^ self fromBytes: aString utf8Encoded
]

{ #category : 'testing' }
EmailMessage >> isMessage [

	^ true
]

{ #category : 'accessing' }
EmailMessage >> lineEnd [

	^ lineEnd ifNil: [ super lineEnd ]
]

{ #category : 'reading' }
EmailMessage >> lineEnd: aString [

	lineEnd := aString
]
