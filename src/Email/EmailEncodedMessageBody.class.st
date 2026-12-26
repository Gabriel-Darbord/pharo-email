"
I am an attached message that is encoded, for example in base64. The standard forbids it for `message/rfc822` and allows it for `message/global`. I decode and read the message when it is asked for, and keep it. The offsets in it count from the start of the decoded bytes.

```smalltalk
| message |
message := EmailMessage fromString: 'Content-Type: message/rfc822' , String crlf , 'Content-Transfer-Encoding: base64' , String crlf , String crlf , 'U3ViamVjdDogSGVsbG8='.
message attachedMessage subject. ""'Hello'""
```

`depth` is how many encoded messages I am in, with me. EmailReader has a limit for it, because each of them keeps its decoded bytes.
"
Class {
	#name : 'EmailEncodedMessageBody',
	#superclass : 'EmailEncodedBody',
	#instVars : [
		'message',
		'depth'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailEncodedMessageBody class >> on: aSegment depth: anInteger [

	^ (self on: aSegment)
		  setDepth: anInteger;
		  yourself
]

{ #category : 'accessing' }
EmailEncodedMessageBody >> children [

	^ { self message }
]

{ #category : 'accessing' }
EmailEncodedMessageBody >> childrenWithoutDecoding [

	^ #(  )
]

{ #category : 'testing' }
EmailEncodedMessageBody >> isMessageChanged [
	"Whether the program changed the message that I decoded."

	^ message isNotNil and: [ message isChanged ]
]

{ #category : 'accessing' }
EmailEncodedMessageBody >> message [

	^ message ifNil: [
			  | content |
			  content := ByteArray streamContents: [ :stream | super writeContentOn: stream onFault: [ :kind |  ] ].
			  message := EmailReader new
				             encodedDepth: depth;
				             readSource: (EmailSource bytes: content).
			  message parent: part.
			  message ]
]

{ #category : 'initialization' }
EmailEncodedMessageBody >> part: aPart [

	super part: aPart.
	message ifNotNil: [ message parent: aPart ]
]

{ #category : 'initialization' }
EmailEncodedMessageBody >> setDepth: anInteger [

	depth := anInteger
]

{ #category : 'contents' }
EmailEncodedMessageBody >> writeContentOn: aBinaryStream onFault: aBlock [
	"When the message changed, my bytes are old."

	self isMessageChanged ifTrue: [ ^ message writeOn: aBinaryStream ].
	super writeContentOn: aBinaryStream onFault: aBlock
]

{ #category : 'writing' }
EmailEncodedMessageBody >> writeWith: aWriter [
	"Encode the message again when it changed."

	self isMessageChanged ifFalse: [ ^ super writeWith: aWriter ].
	(EmailContentEncoder named: part contentTransferEncoding) encode: (EmailSegment on: message asByteArray) with: aWriter
]
