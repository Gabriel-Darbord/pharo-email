"
I am a stream that keeps nothing of what is written on me. I only know how many bytes came, and whether all were ASCII. So a content can be checked without having it in memory.

```smalltalk
| stream |
stream := EmailNullStream new.
stream nextPutAll: #[ 72 105 233 ].
stream size. ""3""
stream isAscii. ""false""
```
"
Class {
	#name : 'EmailNullStream',
	#superclass : 'Object',
	#instVars : [
		'size',
		'isAscii'
	],
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}

{ #category : 'initialization' }
EmailNullStream >> initialize [

	super initialize.
	size := 0.
	isAscii := true
]

{ #category : 'testing' }
EmailNullStream >> isAscii [

	^ isAscii
]

{ #category : 'writing' }
EmailNullStream >> next: aNumber putAll: aByteArray startingAt: anIndex [

	^ self nextPutAll: (aByteArray copyFrom: anIndex to: anIndex + aNumber - 1)
]

{ #category : 'writing' }
EmailNullStream >> nextPut: aByte [

	size := size + 1.
	aByte > 127 ifTrue: [ isAscii := false ].
	^ aByte
]

{ #category : 'writing' }
EmailNullStream >> nextPutAll: aByteArray [

	size := size + aByteArray size.
	isAscii := isAscii and: [ aByteArray allSatisfy: [ :each | each < 128 ] ].
	^ aByteArray
]

{ #category : 'accessing' }
EmailNullStream >> size [

	^ size
]
