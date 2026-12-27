"
I tell how much the memory of the image grows while a block runs.

```smalltalk
| growth kept |
growth := EmailMemoryMeter new growthDuring: [ kept := ByteArray new: 100000000 ].
growth > 50000000. ""true""
```

I look at the size of the heap every two milliseconds. The heap has some free place before the block runs, so a small growth is not seen.
"
Class {
	#name : 'EmailMemoryMeter',
	#superclass : 'Object',
	#instVars : [
		'peak',
		'isRunning'
	],
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'measuring' }
EmailMemoryMeter >> growthDuring: aBlock [
	"In bytes."

	| start watcher |
	3 timesRepeat: [ Smalltalk garbageCollect ].
	start := peak := self heapSize.
	isRunning := true.
	watcher := [
	           [ isRunning ] whileTrue: [
		           self look.
		           2 milliSeconds wait ] ] forkAt: Processor userInterruptPriority.
	aBlock ensure: [ isRunning := false ].
	self look.
	watcher terminate.
	^ peak - start
]

{ #category : 'private' }
EmailMemoryMeter >> heapSize [

	^ Smalltalk vm parameterAt: 3
]

{ #category : 'private' }
EmailMemoryMeter >> look [

	peak := peak max: self heapSize
]
