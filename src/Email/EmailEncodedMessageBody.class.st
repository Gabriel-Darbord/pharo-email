"
I am an attached message that is encoded, for example in base64. The standard forbids it, but such messages exist. I decode and read the message when it is asked for, and keep it. The offsets in it count from the start of the decoded bytes.

```smalltalk
| message |
message := EmailMessage fromString: 'Content-Type: message/rfc822' , String crlf , 'Content-Transfer-Encoding: base64' , String crlf , String crlf , 'U3ViamVjdDogSGVsbG8='.
message attachedMessage subject. ""'Hello'""
```
"
Class {
	#name : 'EmailEncodedMessageBody',
	#superclass : 'EmailEncodedBody',
	#instVars : [
		'message'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'accessing' }
EmailEncodedMessageBody >> children [

	^ { self message }
]

{ #category : 'accessing' }
EmailEncodedMessageBody >> message [

	^ message ifNil: [
			  | content |
			  content := ByteArray streamContents: [ :stream | self writeContentOn: stream onFault: [ :kind |  ] ].
			  message := EmailReader new readSource: (EmailSource bytes: content).
			  message parent: part.
			  message ]
]

{ #category : 'initialization' }
EmailEncodedMessageBody >> part: aPart [

	super part: aPart.
	message ifNotNil: [ message parent: aPart ]
]

{ #category : 'writing' }
EmailEncodedMessageBody >> writeWith: aWriter [
	"Encode the message again when it changed."

	(message isNil or: [ message isChanged not ]) ifTrue: [ ^ super writeWith: aWriter ].
	(EmailContentEncoder named: part contentTransferEncoding) encode: (EmailSegment on: message asByteArray) with: aWriter
]
