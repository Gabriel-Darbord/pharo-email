"
I give the form `relaxed` of RFC 6376, 3.4.2 and 3.4.4: names in lower case, one space for each run of white space, and none at the ends of lines.

```smalltalk
(EmailRelaxedCanonicalizer new canonicalBody: 'a  b ' asByteArray) asString. ""'a b
'""
```
"
Class {
	#name : 'EmailRelaxedCanonicalizer',
	#superclass : 'EmailCanonicalizer',
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'accessing' }
EmailRelaxedCanonicalizer class >> formName [

	^ 'relaxed'
]

{ #category : 'converting' }
EmailRelaxedCanonicalizer >> canonicalField: aByteArray [

	| line colon |
	line := super canonicalField: aByteArray.
	line := line copyWithoutAll: #[ 10 13 ].
	colon := line indexOf: 58.
	^ ByteArray streamContents: [ :stream |
			  stream
				  nextPutAll: (self trim: (self canonicalLine: (line first: colon - 1))) asString asLowercase asByteArray;
				  nextPut: 58;
				  nextPutAll: (self trim: (self canonicalLine: (line allButFirst: colon))) ]
]

{ #category : 'private' }
EmailRelaxedCanonicalizer >> canonicalLine: aByteArray [
	"Most lines have nothing to change, and are given back as they are."

	| wasSpace |
	(self mustChange: aByteArray) ifFalse: [ ^ aByteArray ].
	wasSpace := false.
	^ ByteArray new: aByteArray size streamContents: [ :stream |
			  aByteArray do: [ :byte |
					  | isSpace |
					  isSpace := byte = 32 or: [ byte = 9 ].
					  isSpace ifFalse: [
							  wasSpace ifTrue: [ stream nextPut: 32 ].
							  stream nextPut: byte ].
					  wasSpace := isSpace ] ]
]

{ #category : 'private' }
EmailRelaxedCanonicalizer >> emptyBody [

	^ #[  ]
]

{ #category : 'private' }
EmailRelaxedCanonicalizer >> mustChange: aByteArray [

	| last |
	last := 0.
	aByteArray do: [ :byte |
			(byte = 9 or: [ byte = 32 and: [ last = 32 ] ]) ifTrue: [ ^ true ].
			last := byte ].
	^ last = 32
]

{ #category : 'private' }
EmailRelaxedCanonicalizer >> trim: aByteArray [
	"The runs of white space are already one space."

	^ (aByteArray isNotEmpty and: [ aByteArray first = 32 ])
		  ifTrue: [ aByteArray allButFirst ]
		  ifFalse: [ aByteArray ]
]
