"
I am the kind of a field with a word and parameters: Content-Type and Content-Disposition.

```smalltalk
(EmailField name: 'Content-Type' text: 'text/plain; charset=utf-8') parameterizedValue at: 'charset'. ""'utf-8'""
```
"
Class {
	#name : 'EmailParameterFieldKind',
	#superclass : 'EmailFieldKind',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'accessing' }
EmailParameterFieldKind class >> names [

	^ #( 'content-type' 'content-disposition' )
]

{ #category : 'reading' }
EmailParameterFieldKind >> check: aString onFault: aBlock [

	EmailParameterParser parse: aString onFault: aBlock
]

{ #category : 'writing' }
EmailParameterFieldKind >> write: aString with: aFieldWriter [

	| value |
	value := EmailParameterParser parse: aString onFault: [ :kind | EmailInvalidValue signal: 'This value cannot be read: ' , aString printString ].
	aFieldWriter writeValue: value value parameters: value parameters
]
