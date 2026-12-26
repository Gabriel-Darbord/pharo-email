"
I read a message of 50 MB from a file and save its attachment. The memory must not grow with the size of the message.
"
Class {
	#name : 'EmailLargeMessageTest',
	#superclass : 'EmailTestCase',
	#instVars : [
		'file',
		'copy'
	],
	#category : 'Email-Tests-Random',
	#package : 'Email-Tests',
	#tag : 'Random'
}

{ #category : 'accessing' }
EmailLargeMessageTest >> defaultTimeLimit [

	^ 1 minute
]

{ #category : 'running' }
EmailLargeMessageTest >> setUp [
	"An attachment of 38 MB, in base64."

	| lines |
	super setUp.
	file := FileReference newTempFilePrefix: 'email' suffix: '.eml'.
	copy := FileReference newTempFilePrefix: 'email' suffix: '.bin'.
	lines := String new: 78000 streamContents: [ :stream |
		         1000 timesRepeat: [ stream << (ByteArray new: 57 withAll: 77) base64Encoded << String crlf ] ].
	file binaryWriteStreamDo: [ :stream |
		stream nextPutAll: (self crlf:
				 'From: ana@example.org|Content-Type: multipart/mixed; boundary=b||--b||Hello|--b|Content-Type: application/zip|Content-Transfer-Encoding: base64||')
				asByteArray.
		673 timesRepeat: [ stream nextPutAll: lines asByteArray ].
		stream nextPutAll: (self crlf: '--b--|') asByteArray ]
]

{ #category : 'running' }
EmailLargeMessageTest >> tearDown [

	file ensureDelete.
	copy ensureDelete.
	super tearDown
]

{ #category : 'tests' }
EmailLargeMessageTest >> testMemoryDoesNotGrowWithTheMessage [

	| growth |
	growth := EmailMemoryMeter new growthDuring: [ (EmailMessage fromFile: file) attachments first saveTo: copy ].
	self assert: file size > 50000000.
	self assert: copy size equals: 673 * 57000.
	self assert: growth < 20000000
]

{ #category : 'tests' }
EmailLargeMessageTest >> testMeterSeesAMessageInMemory [
	"The same with the whole message in memory, to know that the other test can fail."

	| growth |
	growth := EmailMemoryMeter new growthDuring: [
		          (EmailMessage fromBytes: (EmailTestFiles bytesOf: file)) attachments first content ].
	self assert: growth > 20000000
]
