"
I describe a message as the tests of Apache James Mime4J do, so that my result can be compared with the files they have beside each test message:

- `name.xml` has the structure, and all bodies as they are in the message;
- `name_decoded.xml` has the structure, and only the numbers of the contents. Each content is in a file of its own.

I print the first form. #printContentsWith: prints the second one, and gives each part and its number to a block.
"
Class {
	#name : 'EmailMime4JPrinter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'contentBlock'
	],
	#category : 'Email-Tests-Support',
	#package : 'Email-Tests',
	#tag : 'Support'
}

{ #category : 'printing' }
EmailMime4JPrinter >> element: aString do: aBlock [

	(stream << '<' << aString)
		<< '>';
		crlf.
	aBlock value.
	(stream << '</' << aString)
		<< '>';
		crlf
]

{ #category : 'initialization' }
EmailMime4JPrinter >> initialize [

	super initialize.
	stream := WriteStream on: String new
]

{ #category : 'printing' }
EmailMime4JPrinter >> print: aMessage [

	self printMessage: aMessage number: '1'.
	^ stream contents
]

{ #category : 'printing' }
EmailMime4JPrinter >> printBytes: aByteArray [

	aByteArray asString do: [ :each |
			each
				caseOf: {
						([ $& ] -> [ stream nextPutAll: '&amp;' ]).
						([ $< ] -> [ stream nextPutAll: '&lt;' ]).
						([ $> ] -> [ stream nextPutAll: '&gt;' ]) }
				otherwise: [ stream nextPut: each ] ]
]

{ #category : 'configuring' }
EmailMime4JPrinter >> printContentsWith: aBlock [
	"aBlock gets a part and its number, such as '1_2', and answers what to print for its content."

	contentBlock := aBlock
]

{ #category : 'printing' }
EmailMime4JPrinter >> printField: aField [
	"Without the line end."

	| bytes |
	bytes := aField bytes.
	(bytes endsWith: #[ 10 ]) ifTrue: [ bytes := bytes allButLast ].
	(bytes endsWith: #[ 13 ]) ifTrue: [ bytes := bytes allButLast ].
	self printBytes: bytes
]

{ #category : 'printing' }
EmailMime4JPrinter >> printMessage: aMessage number: aString [

	self element: 'message' do: [ self printPart: aMessage number: aString ]
]

{ #category : 'printing' }
EmailMime4JPrinter >> printMultipart: aBody number: aString [

	aBody preamble ifNotNil: [ :segment | self element: 'preamble' do: [ self printBytes: segment bytes ] ].
	aBody parts withIndexDo: [ :each :index |
		self element: 'body-part' do: [ self printPart: each number: aString , '_' , index printString ] ].
	aBody epilogue ifNotNil: [ :segment | self element: 'epilogue' do: [ self printBytes: segment bytes ] ]
]

{ #category : 'printing' }
EmailMime4JPrinter >> printPart: aPart number: aString [

	self element: 'header' do: [ aPart header fields do: [ :each | self element: 'field' do: [ self printField: each ] ] ].
	aPart attachedMessage ifNotNil: [ :message | ^ self printMessage: message number: aString , '_1' ].
	aPart isMultipart ifTrue: [ ^ self element: 'multipart' do: [ self printMultipart: aPart body number: aString ] ].
	contentBlock ifNil: [ self element: 'body' do: [ self printBytes: aPart body encodedSegment bytes ] ] ifNotNil: [
			stream
				nextPutAll: (contentBlock value: aPart value: aString);
				crlf ]
]
