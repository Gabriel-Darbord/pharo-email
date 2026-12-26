"
I am a content that the program gave. My bytes are not encoded: they are encoded when the message is written, block by block. So a large file can be attached without being in memory.

```smalltalk
| body |
body := EmailPlainBody on: (EmailSource bytes: 'Hello' asByteArray) segment.
body isEncodedContent. ""false""
```
"
Class {
	#name : 'EmailPlainBody',
	#superclass : 'EmailEncodedBody',
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'accessing' }
EmailPlainBody >> encodedSegment [

	^ nil
]

{ #category : 'testing' }
EmailPlainBody >> isEmpty [

	^ segment isEmpty
]

{ #category : 'testing' }
EmailPlainBody >> isEncodedContent [

	^ false
]

{ #category : 'contents' }
EmailPlainBody >> writeContentOn: aBinaryStream onFault: aBlock [

	segment blocksDo: [ :bytes | aBinaryStream nextPutAll: bytes ]
]

{ #category : 'writing' }
EmailPlainBody >> writeWith: aWriter [

	(EmailContentEncoder named: part contentTransferEncoding) encode: segment with: aWriter
]
