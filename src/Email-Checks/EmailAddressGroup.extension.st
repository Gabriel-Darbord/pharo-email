Extension { #name : 'EmailAddressGroup' }

{ #category : '*Email-Checks' }
EmailAddressGroup >> description [

	^ {
		  name.
		  (addresses collect: [ :each | each description ] as: Array) }
]
