"
I am a source whose bytes stay in a file. I open the file for each block that is asked for, and close it again: nobody has to close me. The file must stay as it is as long as the message is used.

```smalltalk
(EmailFileSource on: 'message.eml' asFileReference) size
```
"
Class {
	#name : 'EmailFileSource',
	#superclass : 'EmailSource',
	#instVars : [
		'file',
		'size'
	],
	#category : 'Email-Sources',
	#package : 'Email',
	#tag : 'Sources'
}

{ #category : 'instance creation' }
EmailFileSource class >> on: aFileReference [

	^ self new setFile: aFileReference
]

{ #category : 'enumerating' }
EmailFileSource >> blocksFrom: start to: stop do: aBlock [
	"Open the file once for the whole interval."

	start < stop ifFalse: [ ^ self ].
	file binaryReadStreamDo: [ :stream |
			stream position: start.
			start to: stop - 1 by: self class blockSize do: [ :offset |
			aBlock value: (stream next: (self class blockSize min: stop - offset)) ] ]
]

{ #category : 'accessing' }
EmailFileSource >> copyFrom: start to: stop [

	start < stop ifFalse: [ ^ #[  ] ].
	^ file binaryReadStreamDo: [ :stream |
			  stream position: start.
			  stream next: stop - start ]
]

{ #category : 'accessing' }
EmailFileSource >> file [

	^ file
]

{ #category : 'printing' }
EmailFileSource >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << file basename << ')'
]

{ #category : 'initialization' }
EmailFileSource >> setFile: aFileReference [

	file := aFileReference.
	size := aFileReference size
]

{ #category : 'accessing' }
EmailFileSource >> size [

	^ size
]
