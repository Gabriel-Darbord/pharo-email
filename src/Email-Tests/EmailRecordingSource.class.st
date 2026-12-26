"
I am a source that remembers which intervals were read, so that a test can check that nothing is read before it is needed.

```smalltalk
| source |
source := EmailRecordingSource on: 'Subject: Hello' asByteArray.
source copyFrom: 0 to: 7.
source reads. ""an OrderedCollection((0 to: 6))""
```
"
Class {
	#name : 'EmailRecordingSource',
	#superclass : 'EmailByteSource',
	#instVars : [
		'reads'
	],
	#category : 'Email-Tests-Support',
	#package : 'Email-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
EmailRecordingSource >> copyFrom: start to: stop [

	reads add: (start to: stop - 1).
	^ super copyFrom: start to: stop
]

{ #category : 'recording' }
EmailRecordingSource >> forget [

	reads := OrderedCollection new
]

{ #category : 'testing' }
EmailRecordingSource >> hasRead: anOffset [

	^ reads anySatisfy: [ :each | each includes: anOffset ]
]

{ #category : 'initialization' }
EmailRecordingSource >> initialize [

	super initialize.
	self forget
]

{ #category : 'accessing' }
EmailRecordingSource >> longestRead [

	^ reads max: [ :each | each size ]
]

{ #category : 'accessing' }
EmailRecordingSource >> reads [

	^ reads
]
