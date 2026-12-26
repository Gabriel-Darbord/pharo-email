"
I am a source whose bytes are in memory.

```smalltalk
(EmailByteSource on: #[ 1 2 3 ]) size. ""3""
```
"
Class {
	#name : 'EmailByteSource',
	#superclass : 'EmailSource',
	#instVars : [
		'bytes'
	],
	#category : 'Email-Sources',
	#package : 'Email',
	#tag : 'Sources'
}

{ #category : 'instance creation' }
EmailByteSource class >> on: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'accessing' }
EmailByteSource >> copyFrom: start to: stop [

	^ bytes copyFrom: start + 1 to: stop
]

{ #category : 'printing' }
EmailByteSource >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << self size printString << ' bytes)'
]

{ #category : 'initialization' }
EmailByteSource >> setBytes: aByteArray [

	bytes := aByteArray
]

{ #category : 'accessing' }
EmailByteSource >> size [

	^ bytes size
]
