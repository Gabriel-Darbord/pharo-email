Extension { #name : 'MailMessage' }

{ #category : '*Email-Network' }
MailMessage >> asEmailMessage [
	"Read my text again as an EmailMessage. Characters after U+00FF become UTF-8."

	| string |
	string := self text asString.
	^ EmailMessage fromBytes: ((string allSatisfy: [ :each | each asInteger < 256 ])
			   ifTrue: [ string asByteArray ]
			   ifFalse: [ string utf8Encoded ])
]
