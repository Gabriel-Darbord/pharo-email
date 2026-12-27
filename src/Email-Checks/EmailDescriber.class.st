"
I tell what a message has as dictionaries, arrays and strings, so that another program can compare: `scripts/compare.py` does the same with the package `email` of Python.

```smalltalk
| message found |
message := EmailMessage fromString: 'From: Ana <ana@example.org>
Subject: Lunch

Today?'.
found := EmailDescriber new describe: message.
found at: 'type'. ""'text/plain'""
found at: 'text'. ""'Today?'""
(found at: 'fields') at: 'from'. ""#(#('Ana' 'ana@example.org'))""
```

The bytes of a content are in base64. The lines of a text end with LF.
"
Class {
	#name : 'EmailDescriber',
	#superclass : 'Object',
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'describing' }
EmailDescriber >> describe: aMessage [

	^ (self describePart: aMessage)
		  at: 'fields' put: (self describeFieldsOf: aMessage);
		  yourself
]

{ #category : 'describing' }
EmailDescriber >> describeFieldsOf: aMessage [

	| found |
	found := OrderedDictionary new.
	aMessage subject ifNotNil: [ :subject | found at: 'subject' put: subject ].
	#( 'from' 'to' 'cc' ) do: [ :name |
		(aMessage header fieldsNamed: name) ifNotEmpty: [ :fields |
			found at: name put: (fields flatCollect: [ :field | field addressEntries collect: [ :each | each description ] ] as: Array) ] ].
	(aMessage header fieldNamed: 'Date') ifNotNil: [ :field | found at: 'date' put: (field date ifNotNil: [ :date | date asUnixTime ]) ].
	^ found
]

{ #category : 'describing' }
EmailDescriber >> describePart: aPart [

	| found |
	found := OrderedDictionary new.
	found at: 'type' put: aPart contentType.
	aPart fileName ifNotNil: [ :name | found at: 'name' put: name ].
	aPart isMultipart ifTrue: [ ^ self put: (aPart parts collect: [ :each | self describePart: each ]) in: found ].
	aPart attachedMessage ifNotNil: [ :message | ^ self put: { (self describe: message) } in: found ].
	found at: 'content' put: aPart content base64Encoded.
	(aPart contentType beginsWith: 'text/') ifTrue: [ found at: 'text' put: aPart text withUnixLineEndings ].
	^ found
]

{ #category : 'describing' }
EmailDescriber >> put: aCollection in: aDictionary [

	^ aDictionary
		  at: 'parts' put: aCollection asArray;
		  yourself
]
