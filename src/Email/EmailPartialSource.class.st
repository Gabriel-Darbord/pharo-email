"
I am an interval of another source, such as one message in a mailbox file. My offsets start at 0.

```smalltalk
((EmailSource bytes: 'one two' asByteArray) from: 4 to: 7) copyFrom: 0 to: 3. ""#[116 119 111]""
```
"
Class {
	#name : 'EmailPartialSource',
	#superclass : 'EmailSource',
	#instVars : [
		'source',
		'start',
		'stop'
	],
	#category : 'Email-Sources',
	#package : 'Email',
	#tag : 'Sources'
}

{ #category : 'enumerating' }
EmailPartialSource >> blocksFrom: startOffset to: stopOffset do: aBlock [

	source blocksFrom: start + startOffset to: start + stopOffset do: aBlock
]

{ #category : 'accessing' }
EmailPartialSource >> copyFrom: startOffset to: stopOffset [

	^ source copyFrom: start + startOffset to: start + stopOffset
]

{ #category : 'initialization' }
EmailPartialSource >> setSource: aSource start: startOffset stop: stopOffset [

	source := aSource.
	start := startOffset.
	stop := stopOffset
]

{ #category : 'accessing' }
EmailPartialSource >> size [

	^ stop - start
]

{ #category : 'accessing' }
EmailPartialSource >> start [
	"Where I start in the other source."

	^ start
]
