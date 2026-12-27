Extension { #name : 'EmailAddress' }

{ #category : '*Email-Checks' }
EmailAddress >> description [

	^ {
		  (displayName ifNil: [ '' ]).
		  self address }
]
