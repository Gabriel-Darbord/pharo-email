"
I am an attached message, whose type is message/rfc822 or message/global.
"
Class {
	#name : 'EmailMessageBody',
	#superclass : 'EmailBody',
	#instVars : [
		'message'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailMessageBody class >> on: aMessage [

	^ self new setMessage: aMessage
]

{ #category : 'accessing' }
EmailMessageBody >> children [

	^ { message }
]

{ #category : 'accessing' }
EmailMessageBody >> encodedSegment [

	^ message segment
]

{ #category : 'accessing' }
EmailMessageBody >> message [

	^ message
]

{ #category : 'initialization' }
EmailMessageBody >> part: aPart [

	super part: aPart.
	message parent: aPart
]

{ #category : 'reading' }
EmailMessageBody >> readWith: aReader [

	aReader openPart: message
]

{ #category : 'initialization' }
EmailMessageBody >> setMessage: aMessage [

	message := aMessage
]

{ #category : 'reading' }
EmailMessageBody >> stop: anOffset [
	"The message knows where it stops."

	
]

{ #category : 'contents' }
EmailMessageBody >> writeContentOn: aBinaryStream onFault: aBlock [

	message writeOn: aBinaryStream
]

{ #category : 'writing' }
EmailMessageBody >> writeWith: aWriter [

	message writeWith: aWriter
]
