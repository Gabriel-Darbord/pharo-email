"
I am the header of a message or of a part: its fields, in their order. The names of fields are the same in upper and lower case. A name can be there several times.

```smalltalk
| header |
header := (EmailMessage fromString: 'Subject: Hello' , String crlf , 'X-Tag: a' , String crlf , 'X-Tag: b') header.
header at: 'subject'. ""'Hello'""
(header fieldsNamed: 'x-tag') collect: [ :each | each text ] as: Array. ""#('a' 'b')""
header at: 'Subject' put: 'Bye'.
header at: 'subject'. ""'Bye'""
```

#at: answers nil when the field is absent. The value given to #at:put: is encoded as the field needs, and a line break in it becomes a space, so it cannot add a field.
"
Class {
	#name : 'EmailHeader',
	#superclass : 'Object',
	#instVars : [
		'part',
		'lines',
		'segment'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'instance creation' }
EmailHeader class >> on: aPart [

	^ self new setPart: aPart
]

{ #category : 'changing' }
EmailHeader >> add: aField [
	"Add a field after the last one, also when the header has one with the same name."

	lines add: aField.
	self changedBy: aField.
	^ aField
]

{ #category : 'changing' }
EmailHeader >> addFirst: aField [
	"Add a field before the others, as each server on the way does. A line `From ` of a mailbox stays the first line."

	| index |
	index := lines findFirst: [ :each | each isField ].
	lines add: aField beforeIndex: (index = 0
			 ifTrue: [ lines size + 1 ]
			 ifFalse: [ index ]).
	self changedBy: aField.
	^ aField
]

{ #category : 'reading' }
EmailHeader >> addLine: aHeaderLine [

	lines add: aHeaderLine
]

{ #category : 'accessing' }
EmailHeader >> addressesOf: aName [
	"The addresses in all fields with this name."

	^ (self fieldsNamed: aName) flatCollect: [ :each | each addresses ] as: Array
]

{ #category : 'accessing' }
EmailHeader >> at: aName [
	"The text of the first field with this name, or nil."

	^ (self fieldNamed: aName) ifNotNil: [ :field | field text ]
]

{ #category : 'changing' }
EmailHeader >> at: aName put: aString [
	"Give the first field with this name another text, and remove the others with this name. A new field goes after the last one."

	self replace: (EmailField name: aName text: aString)
]

{ #category : 'changing' }
EmailHeader >> at: aName putAddresses: aCollection [
	"The collection has addresses, groups, and strings such as 'Ana <ana@example.org>'."

	self replace: (EmailField name: aName addresses: aCollection)
]

{ #category : 'changing' }
EmailHeader >> at: aName putValue: aString parameters: aDictionary [
	"For a field such as Content-Type."

	self replace: (EmailField name: aName value: aString parameters: aDictionary)
]

{ #category : 'private' }
EmailHeader >> changedBy: aField [
	"A name such as `--b` is allowed, and is the delimiter of a multipart with the boundary `b:`."

	part changed.
	aField isInUtf8 ifTrue: [ part headerIsInUtf8 ].
	(aField name beginsWith: '--') ifTrue: [ part protectBoundariesFrom: part ]
]

{ #category : 'reading' }
EmailHeader >> continueLineTo: anOffset [

	lines last stop: anOffset
]

{ #category : 'accessing' }
EmailHeader >> fieldNamed: aName [
	"The first field with this name, or nil."

	^ lines detect: [ :each | each isField and: [ each isNamed: aName ] ] ifNone: [ nil ]
]

{ #category : 'accessing' }
EmailHeader >> fields [

	^ lines select: [ :each | each isField ]
]

{ #category : 'accessing' }
EmailHeader >> fieldsNamed: aName [

	^ lines select: [ :each | each isField and: [ each isNamed: aName ] ]
]

{ #category : 'accessing' }
EmailHeader >> identifiersOf: aName [
	"The identifiers in all fields with this name."

	^ (self fieldsNamed: aName) flatCollect: [ :each | each identifiers ] as: Array
]

{ #category : 'testing' }
EmailHeader >> includes: aName [

	^ (self fieldNamed: aName) isNotNil
]

{ #category : 'testing' }
EmailHeader >> isEmpty [

	^ lines isEmpty
]

{ #category : 'testing' }
EmailHeader >> isInUtf8 [
	"Whether a line has characters that are not ASCII, in UTF-8."

	^ lines anySatisfy: [ :each | each isInUtf8 ]
]

{ #category : 'testing' }
EmailHeader >> isNotEmpty [

	^ lines isNotEmpty
]

{ #category : 'accessing' }
EmailHeader >> lines [
	"The fields, and the lines that are not fields."

	^ lines
]

{ #category : 'printing' }
EmailHeader >> printOn: aStream [

	super printOn: aStream.
	aStream << ' ('; print: lines size; << ' lines)'
]

{ #category : 'reading' }
EmailHeader >> readFrom: aSource at: anOffset [

	segment := EmailSegment source: aSource start: anOffset stop: anOffset
]

{ #category : 'changing' }
EmailHeader >> remove: aName [
	"Remove all fields with this name."

	| old |
	old := self fieldsNamed: aName.
	old ifEmpty: [ ^ self ].
	lines removeAll: old.
	part changed
]

{ #category : 'changing' }
EmailHeader >> replace: aField [
	"Put aField where the first field with its name is, and remove the others."

	| old |
	old := self fieldNamed: aField name.
	old ifNil: [ ^ self add: aField ].
	lines := lines
		         select: [ :each | each == old or: [ each isField not or: [ (each isNamed: aField name) not ] ] ]
		         thenCollect: [ :each |
				         each == old
					         ifTrue: [ aField ]
					         ifFalse: [ each ] ].
	self changedBy: aField.
	^ aField
]

{ #category : 'accessing' }
EmailHeader >> segment [
	"What I was read from, without the empty line after me. It is nil for a new header."

	^ segment
]

{ #category : 'initialization' }
EmailHeader >> setPart: aPart [

	part := aPart.
	lines := OrderedCollection new: 4
]

{ #category : 'reading' }
EmailHeader >> stop: anOffset [
	"The line end before a boundary is not mine."

	segment stop: anOffset.
	(lines isNotEmpty and: [ lines last stop > segment stop ]) ifTrue: [ lines last stop: segment stop ]
]

{ #category : 'writing' }
EmailHeader >> writeWith: aWriter [

	lines do: [ :each | each writeWith: aWriter ]
]
