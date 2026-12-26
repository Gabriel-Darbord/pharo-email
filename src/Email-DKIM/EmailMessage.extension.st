Extension { #name : 'EmailMessage' }

{ #category : '*Email-DKIM' }
EmailMessage >> bodyBytes [
	"What follows the header, still encoded, as it is written."

	^ ByteArray streamContents: [ :stream | body writeWith: (EmailWriter on: stream lineEnd: self lineEnd) ]
]

{ #category : '*Email-DKIM' }
EmailMessage >> signatures [
	"The DKIM signatures of the message, the newest first."

	^ (header fieldsNamed: 'DKIM-Signature') collect: [ :each | EmailSignature message: self field: each ] as: Array
]
