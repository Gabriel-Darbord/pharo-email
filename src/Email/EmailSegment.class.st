"
I am an interval of a source: a header, a body, a field. I read my bytes only when they are asked for.

```smalltalk
| source |
source := EmailSource bytes: 'one two' asByteArray.
(EmailSegment source: source start: 4 stop: 7) bytes asString. ""'two'""
```
"
Class {
	#name : 'EmailSegment',
	#superclass : 'Object',
	#instVars : [
		'source',
		'start',
		'stop'
	],
	#category : 'Email-Sources',
	#package : 'Email',
	#tag : 'Sources'
}

{ #category : 'instance creation' }
EmailSegment class >> on: aByteArray [

	^ (EmailSource bytes: aByteArray) segment
]

{ #category : 'instance creation' }
EmailSegment class >> source: aSource start: start stop: stop [

	^ self new setSource: aSource start: start stop: stop
]

{ #category : 'accessing' }
EmailSegment >> blocksDo: aBlock [
	"Give my bytes to aBlock, one block after the other."

	source blocksFrom: start to: stop do: aBlock
]

{ #category : 'accessing' }
EmailSegment >> bytes [

	^ source copyFrom: start to: stop
]

{ #category : 'testing' }
EmailSegment >> isEmpty [

	^ start = stop
]

{ #category : 'testing' }
EmailSegment >> isNotEmpty [

	^ start < stop
]

{ #category : 'printing' }
EmailSegment >> printOn: aStream [

	super printOn: aStream.
	aStream << ' ('; print: start; << ' to '; print: stop; << ')'
]

{ #category : 'initialization' }
EmailSegment >> setSource: aSource start: startOffset stop: stopOffset [

	source := aSource.
	start := startOffset.
	stop := stopOffset
]

{ #category : 'accessing' }
EmailSegment >> size [

	^ stop - start
]

{ #category : 'accessing' }
EmailSegment >> source [

	^ source
]

{ #category : 'accessing' }
EmailSegment >> start [
	"The offset of my first byte."

	^ start
]

{ #category : 'accessing' }
EmailSegment >> stop [
	"The offset after my last byte."

	^ stop
]

{ #category : 'accessing' }
EmailSegment >> stop: anOffset [
	"The reader knows where I end only when it has read me. What is before my start is not mine."

	stop := anOffset max: start
]
