"
I am the value of a field such as Content-Type or Content-Disposition: a word, and parameters with names.

```smalltalk
| value |
value := (EmailField name: 'Content-Disposition' text: 'attachment; filename*=utf-8''''caf%C3%A9.txt') parameterizedValue.
value value. ""'attachment'""
value at: 'filename'. ""'café.txt'""
```

The value and the names are in lower case. The texts of the parameters are decoded, in all forms that names of files have in real mail: RFC 2231 with a charset, pieces of a long name, and encoded words, which the standard forbids there.
"
Class {
	#name : 'EmailParameterizedValue',
	#superclass : 'Object',
	#instVars : [
		'value',
		'parameters'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'instance creation' }
EmailParameterizedValue class >> value: aString parameters: aDictionary [

	^ self new setValue: aString parameters: aDictionary
]

{ #category : 'accessing' }
EmailParameterizedValue >> at: aName [
	"The parameter with this name, or nil."

	^ parameters at: aName asLowercase ifAbsent: [ nil ]
]

{ #category : 'accessing' }
EmailParameterizedValue >> parameters [
	"The texts by name, in the order of the field."

	^ parameters
]

{ #category : 'printing' }
EmailParameterizedValue >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << value.
	parameters keysAndValuesDo: [ :name :text | (aStream << '; ' << name << '=') print: text ].
	aStream << ')'
]

{ #category : 'initialization' }
EmailParameterizedValue >> setValue: aString parameters: aDictionary [

	value := aString.
	parameters := aDictionary
]

{ #category : 'accessing' }
EmailParameterizedValue >> value [

	^ value
]

{ #category : 'accessing' }
EmailParameterizedValue >> writableParameters [
	"A copy of my parameters for a new field. A name that is against the rules was read, but cannot be written."

	| copy |
	copy := OrderedDictionary new.
	parameters keysAndValuesDo: [ :name :text | (EmailFieldWriter isToken: name) ifTrue: [ copy at: name put: text ] ].
	^ copy
]
