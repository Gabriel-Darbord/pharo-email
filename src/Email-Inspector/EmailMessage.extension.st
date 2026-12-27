Extension { #name : 'EmailMessage' }

{ #category : '*Email-Inspector' }
EmailMessage >> hasInspectorText [

	^ true
]

{ #category : '*Email-Inspector' }
EmailMessage >> inspectorName [

	^ self subject
]

{ #category : '*Email-Inspector' }
EmailMessage >> inspectorTextToShow [

	^ self textToShow
]
