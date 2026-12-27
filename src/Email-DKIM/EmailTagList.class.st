"
I am a list of names with values, as a DKIM signature and the record of its key are written (RFC 6376, 3.2).

```smalltalk
| tags |
tags := EmailTagList from: 'v=1; h=from : to'.
tags at: 'v'. ""'1'""
tags wordsAt: 'h'. ""#('from' 'to')""
tags at: 'x'. ""nil""
```

I signal an EmailInvalidValue when the text is not such a list, or has a name twice: then nobody knows which value counts.
"
Class {
	#name : 'EmailTagList',
	#superclass : 'Object',
	#instVars : [
		'tags'
	],
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'instance creation' }
EmailTagList class >> from: aString [

	^ self new readFrom: aString
]

{ #category : 'accessing' }
EmailTagList >> at: aName [
	"The value, or nil. Upper and lower case are different."

	^ tags at: aName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
EmailTagList >> at: aName ifAbsent: aBlock [

	^ tags at: aName ifAbsent: aBlock
]

{ #category : 'accessing' }
EmailTagList >> bytesAt: aName [
	"The bytes of a value in base64. It can be folded over several lines."

	| faults bytes |
	faults := 0.
	bytes := EmailContentDecoder decode: (self at: aName) asByteArray encoding: 'base64' onFault: [ :kind | faults := faults + 1 ].
	faults > 0 ifTrue: [ EmailInvalidValue signal: ('The tag {1} is not base64' format: { aName }) ].
	^ bytes
]

{ #category : 'initialization' }
EmailTagList >> initialize [

	super initialize.
	tags := OrderedDictionary new
]

{ #category : 'accessing' }
EmailTagList >> names [

	^ tags keys asArray
]

{ #category : 'initialization' }
EmailTagList >> readFrom: aString [

	(aString splitOn: $;) do: [ :each | each trimBoth ifNotEmpty: [ :text | self readTag: text ] ]
]

{ #category : 'initialization' }
EmailTagList >> readTag: aString [

	| index name |
	index := aString indexOf: $=.
	name := (aString first: (index - 1 max: 0)) trimBoth.
	(name isNotEmpty and: [ name allSatisfy: [ :each | each isAlphaNumeric or: [ each = $_ ] ] ]) ifFalse: [
		EmailInvalidValue signal: 'This is not a name with a value: ' , aString printString ].
	(tags includesKey: name) ifTrue: [ EmailInvalidValue signal: ('The tag {1} is there twice' format: { name }) ].
	tags at: name put: (aString allButFirst: index) trimBoth
]

{ #category : 'accessing' }
EmailTagList >> wordsAt: aName [
	"The words of a value that is a list, or an empty array."

	^ (self at: aName) ifNil: [ #(  ) ] ifNotNil: [ :text | (text splitOn: $:) collect: [ :each | each trimBoth ] as: Array ]
]
