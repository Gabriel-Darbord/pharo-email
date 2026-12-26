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

{ #category : 'reading' }
EmailHeader >> addLine: aHeaderLine [

	lines add: aHeaderLine
]

{ #category : 'accessing' }
EmailHeader >> at: aName [
	"The text of the first field with this name, or nil."

	^ (self fieldNamed: aName) ifNotNil: [ :field | field text ]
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

{ #category : 'testing' }
EmailHeader >> includes: aName [

	^ (self fieldNamed: aName) isNotNil
]

{ #category : 'testing' }
EmailHeader >> isEmpty [

	^ lines isEmpty
]

{ #category : 'accessing' }
EmailHeader >> lines [
	"The fields, and the lines that are not fields."

	^ lines
]

{ #category : 'printing' }
EmailHeader >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << lines size printString << ' lines)'
]

{ #category : 'reading' }
EmailHeader >> readFrom: aSource at: anOffset [

	segment := EmailSegment source: aSource start: anOffset stop: anOffset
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
