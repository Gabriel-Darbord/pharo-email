Extension { #name : 'EmailConversation' }

{ #category : '*Email-Inspector' }
EmailConversation >> inspectorConversation: aBuilder [
	"The messages, each one above its answers. A double click opens a message."

	<inspectorPresentationOrder: 0 title: 'Conversation'>
	^ aBuilder newTree
		  roots: { self };
		  display: [ :each | each inspectorLabel ];
		  children: [ :each | each replies ];
		  whenActivatedDo: [ :selection | selection selectedItem message inspect ];
		  expandRoots;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailConversation >> inspectorLabel [
	"Who wrote my message, and its subject."

	message ifNil: [ ^ '(a missing message)' ].
	^ String streamContents: [ :stream |
			  message sender ifNotNil: [ :sender | stream << (sender displayName ifNil: [ sender address ]) << ': ' ].
			  stream << (message subject ifNil: [ '' ]) ]
]
