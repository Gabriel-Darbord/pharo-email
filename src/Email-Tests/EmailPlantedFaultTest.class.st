"
I test that each planted fault is there while its block runs, and gone after it.
"
Class {
	#name : 'EmailPlantedFaultTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Random',
	#package : 'Email-Tests',
	#tag : 'Random'
}

{ #category : 'support' }
EmailPlantedFaultTest >> planted: aName during: aBlock [

	^ (EmailPlantedFault all detect: [ :each | each name = aName ]) during: aBlock
]

{ #category : 'tests' }
EmailPlantedFaultTest >> testBoundaryInLine [

	| read |
	read := [ (self read: (self crlf: 'Content-Type: multipart/mixed; boundary=b||--b||One --b|Two|--b--|')) parts size ].
	self assert: read value equals: 1.
	self assert: (self planted: 'boundary-in-line' during: read) equals: 2.
	self assert: read value equals: 1
]

{ #category : 'tests' }
EmailPlantedFaultTest >> testCutLetter [
	"Each encoded word must be UTF-8 alone."

	| text words |
	text := String new: 60 withAll: $あ.
	words := [
	         (((EmailField name: 'Subject' text: text) bytes asString substrings: ' ') select: [ :each | each trimBoth beginsWith: '=?' ]) allSatisfy: [ :each |
			         | bytes |
			         bytes := ((each trimBoth splitOn: $?) at: 4) base64Decoded.
			         (EmailCharset named: 'utf-8') decode: bytes ifInvalid: [ bytes := nil ].
			         bytes isNotNil ] ].
	self assert: words value.
	self deny: (self planted: 'cut-letter' during: words).
	self assert: words value
]

{ #category : 'tests' }
EmailPlantedFaultTest >> testLostLine [

	| write |
	write := [
	         (self faultKindsOf:
			          (EmailMessage new
				           multipart: 'mixed' parts: { (EmailPart text: 'One') };
				           asByteArray) asString) includes: #missingBlankLine ].
	self deny: write value.
	self assert: (self planted: 'lost-line' during: write).
	self deny: write value
]

{ #category : 'tests' }
EmailPlantedFaultTest >> testRightMethodComesBackAfterAnError [

	| right |
	right := EmailPart >> #needsBlankLine.
	self should: [ self planted: 'lost-line' during: [ EmailInvalidValue signal: 'Stop' ] ] raise: EmailInvalidValue.
	self assert: EmailPart >> #needsBlankLine identicalTo: right
]
