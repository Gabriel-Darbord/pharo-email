"
I am what follows the header of a part. My subclasses are the kinds of bodies:

- EmailEncodedBody: a content as it was read, still encoded;
- EmailEncodedMessageBody: the same, and the content is a message;
- EmailPlainBody: a content that is given by the program, and encoded when it is written;
- EmailMessageBody: a message;
- EmailMultipartBody: several parts.

```smalltalk
| message |
message := EmailMessage fromString: 'Subject: Hello' , String crlf , String crlf , 'Text'.
message body isMultipart. ""false""
message body encodedSegment size. ""4""
```
"
Class {
	#name : 'EmailBody',
	#superclass : 'Object',
	#instVars : [
		'part'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'accessing' }
EmailBody >> children [
	"The parts right under me, or the message in me."

	^ self parts
]

{ #category : 'accessing' }
EmailBody >> childrenWithoutDecoding [
	"My children, when the reader found them in the source of the message that I am in."

	^ self children
]

{ #category : 'accessing' }
EmailBody >> encodedSegment [
	"My bytes as they were read, or nil when I am new."

	^ self subclassResponsibility
]

{ #category : 'testing' }
EmailBody >> isEmpty [
	"Whether nobody gave me a content."

	^ false
]

{ #category : 'testing' }
EmailBody >> isEncodedContent [
	"Whether I have bytes from a source to decode."

	^ false
]

{ #category : 'testing' }
EmailBody >> isMultipart [

	^ false
]

{ #category : 'accessing' }
EmailBody >> message [
	"The message in me, or nil."

	^ nil
]

{ #category : 'accessing' }
EmailBody >> part [
	"The part whose body I am."

	^ part
]

{ #category : 'initialization' }
EmailBody >> part: aPart [

	part := aPart
]

{ #category : 'accessing' }
EmailBody >> parts [

	^ #(  )
]

{ #category : 'reading' }
EmailBody >> readWith: aReader [
	"The reader is where I start. Tell it what to look for in me."

	
]

{ #category : 'reading' }
EmailBody >> stop: anOffset [

	self subclassResponsibility
]

{ #category : 'contents' }
EmailBody >> writeContentOn: aBinaryStream onFault: aBlock [
	"Write my content decoded. aBlock gets the kind of each fault."

	self subclassResponsibility
]

{ #category : 'writing' }
EmailBody >> writeWith: aWriter [
	"Write me as I am in a message."

	self subclassResponsibility
]
