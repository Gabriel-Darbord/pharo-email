"
I am a content as it was read. My bytes are still encoded, and stay in the source. The field Content-Transfer-Encoding of my part says how to decode them.
"
Class {
	#name : 'EmailEncodedBody',
	#superclass : 'EmailBody',
	#instVars : [
		'segment'
	],
	#category : 'Email-Structure',
	#package : 'Email',
	#tag : 'Structure'
}

{ #category : 'instance creation' }
EmailEncodedBody class >> on: aSegment [

	^ self new setSegment: aSegment
]

{ #category : 'accessing' }
EmailEncodedBody >> encodedSegment [

	^ segment
]

{ #category : 'testing' }
EmailEncodedBody >> isEncodedContent [

	^ true
]

{ #category : 'initialization' }
EmailEncodedBody >> setSegment: aSegment [

	segment := aSegment
]

{ #category : 'reading' }
EmailEncodedBody >> stop: anOffset [

	segment stop: anOffset
]

{ #category : 'contents' }
EmailEncodedBody >> writeContentOn: aBinaryStream onFault: aBlock [

	| decoder |
	decoder := EmailContentDecoder encoding: part contentTransferEncoding on: aBinaryStream onFault: aBlock.
	segment blocksDo: [ :bytes | decoder decodeBlock: bytes ].
	decoder finish
]

{ #category : 'writing' }
EmailEncodedBody >> writeWith: aWriter [

	aWriter copy: segment
]
