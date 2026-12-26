"
I am a piece of a header, with its line ends. My subclass EmailField is a field. I am myself a line that is not a field: the line `From ` that a mailbox puts before a message, or a line that nobody understands. I am kept, so that the header can be written back with it.

```smalltalk
| message |
message := EmailMessage fromString: 'From ana@example.org Fri Nov 21 09:55:06 1997' , String crlf , 'Subject: Hello'.
message header lines collect: [ :each | each isField ] as: Array. ""#(false true)""
```
"
Class {
	#name : 'EmailHeaderLine',
	#superclass : 'EmailSegment',
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'testing' }
EmailHeaderLine >> endsWithLineEnd [

	^ stop > start and: [ #[ 10 13 ] includes: (source copyFrom: stop - 1 to: stop) first ]
]

{ #category : 'testing' }
EmailHeaderLine >> isField [

	^ false
]

{ #category : 'writing' }
EmailHeaderLine >> writeWith: aWriter [
	"The last line of a header can be without a line end."

	aWriter copy: self.
	self endsWithLineEnd ifFalse: [ aWriter newLine ]
]
