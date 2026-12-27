Class {
	#name : 'EmailConversationTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailConversationTest >> assert: aCollection hasTrees: anArray [

	self assert: ((EmailConversation from: aCollection) collect: [ :each | self treeOf: each ] as: Array) equals: anArray
]

{ #category : 'tests' }
EmailConversationTest >> message: anIdentifier answers: anArray at: anHour [

	^ EmailMessage compose: [ :mail |
			  mail
				  messageId: anIdentifier , '@example.org';
				  subject: anIdentifier;
				  date: (DateAndTime
						   year: 2026
						   month: 12
						   day: 25
						   hour: anHour
						   minute: 0
						   second: 0
						   offset: 0 hours).
			  anArray ifNotEmpty: [
				  mail field: 'References' put: (EmailIdentifierParser textOf: (anArray collect: [ :each | each , '@example.org' ])) ] ]
]

{ #category : 'tests' }
EmailConversationTest >> testAnswersAreSortedByDate [

	self
		assert: {
				(self message: 'c' answers: #( 'a' ) at: 3).
				(self message: 'b' answers: #( 'a' ) at: 2).
				(self message: 'd' answers: #( 'a' 'b' ) at: 4).
				(self message: 'a' answers: #(  ) at: 1) }
		hasTrees: #( #( 'a' #( #( 'b' #( #( 'd' #(  ) ) ) ) #( 'c' #(  ) ) ) ) )
]

{ #category : 'tests' }
EmailConversationTest >> testLoop [
	"Each message is there once, also when messages say that they answer each other."

	| conversations messages |
	messages := {
		            (self message: 'a' answers: #( 'b' ) at: 1).
		            (self message: 'b' answers: #( 'a' ) at: 2).
		            (self message: 'c' answers: #( 'c' ) at: 3) }.
	conversations := EmailConversation from: messages.
	self assertCollection: (conversations flatCollect: [ :each | each messages ]) hasSameElements: messages
]

{ #category : 'tests' }
EmailConversationTest >> testMessagesWithoutIdentifier [

	self
		assert: (EmailConversation from: {
					 (EmailMessage fromString: 'Subject: x').
					 (EmailMessage fromString: 'Subject: x') }) size
		equals: 2
]

{ #category : 'tests' }
EmailConversationTest >> testMissingMessage [

	self
		assert: {
				(self message: 'b' answers: #( 'a' ) at: 2).
				(self message: 'c' answers: #( 'a' ) at: 3) }
		hasTrees: #( #( nil #( #( 'b' #(  ) ) #( 'c' #(  ) ) ) ) ).
	self assert: { (self message: 'b' answers: #( 'a' ) at: 2) } hasTrees: #( #( 'b' #(  ) ) )
]

{ #category : 'tests' }
EmailConversationTest >> testSameIdentifierTwice [

	| messages |
	messages := {
		            (self message: 'a' answers: #(  ) at: 1).
		            (self message: 'a' answers: #(  ) at: 2) }.
	self assertCollection: ((EmailConversation from: messages) flatCollect: [ :each | each messages ]) hasSameElements: messages
]

{ #category : 'tests' }
EmailConversationTest >> treeOf: aConversation [

	^ {
		  (aConversation message ifNotNil: [ :message | message subject ]).
		  (aConversation replies collect: [ :each | self treeOf: each ]) }
]
