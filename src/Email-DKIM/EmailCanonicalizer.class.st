"
I give the form of a header and of a body that a signature is computed from (RFC 6376, 3.4). Servers on the way change white space, and a signature should survive it.

I am the form `simple`, which keeps almost everything. My subclass is the form `relaxed`.

```smalltalk
(EmailCanonicalizer named: 'relaxed') canonicalField: 'Subject:  a   b' asByteArray. ""#[115 117 98 106 101 99 116 58 97 32 98]""
```

A line that ends with LF counts as one with CRLF, because mail is sent with CRLF.
"
Class {
	#name : 'EmailCanonicalizer',
	#superclass : 'Object',
	#category : 'Email-DKIM',
	#package : 'Email-DKIM'
}

{ #category : 'accessing' }
EmailCanonicalizer class >> formName [
	"My name in a signature."

	^ 'simple'
]

{ #category : 'instance creation' }
EmailCanonicalizer class >> named: aString [
	"The form with this name in a signature, or nil."

	^ (self withAllSubclasses detect: [ :each | each formName = aString ] ifNone: [ nil ]) ifNotNil: [ :class | class new ]
]

{ #category : 'converting' }
EmailCanonicalizer >> canonicalBody: aByteArray [
	"Empty lines at the end do not count."

	^ ByteArray new: aByteArray size + 2 streamContents: [ :stream |
			  | emptyLines |
			  emptyLines := 0.
			  self linesOf: aByteArray do: [ :each |
					  | line |
					  line := self canonicalLine: each.
					  line isEmpty
						  ifTrue: [ emptyLines := emptyLines + 1 ]
						  ifFalse: [
								  emptyLines timesRepeat: [ stream nextPutAll: #[ 13 10 ] ].
								  emptyLines := 0.
								  stream
									  nextPutAll: line;
									  nextPutAll: #[ 13 10 ] ] ].
			  stream position = 0 ifTrue: [ stream nextPutAll: self emptyBody ] ]
]

{ #category : 'converting' }
EmailCanonicalizer >> canonicalField: aByteArray [
	"A field with its name, without the line end after it."

	| lines |
	lines := OrderedCollection new.
	self linesOf: aByteArray do: [ :line | lines add: line ].
	^ #[ 13 10 ] join: lines
]

{ #category : 'private' }
EmailCanonicalizer >> canonicalLine: aByteArray [

	^ aByteArray
]

{ #category : 'private' }
EmailCanonicalizer >> emptyBody [

	^ #[ 13 10 ]
]

{ #category : 'private' }
EmailCanonicalizer >> linesOf: aByteArray do: aBlock [
	"Give each line without its line end."

	| start end |
	start := 1.
	[ start <= aByteArray size ] whileTrue: [
			| stop |
			end := aByteArray indexOf: 10 startingAt: start.
			end = 0 ifTrue: [ end := aByteArray size + 1 ].
			stop := end - ((end > start and: [ (aByteArray at: end - 1) = 13 ])
				                 ifTrue: [ 2 ]
				                 ifFalse: [ 1 ]).
			aBlock value: (aByteArray copyFrom: start to: stop).
			start := end + 1 ]
]
