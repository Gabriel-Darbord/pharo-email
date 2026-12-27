"
I am a message with the answers to it, which are conversations too. I am made from the identifiers in Message-ID, In-Reply-To and References.

```smalltalk
| question answer conversations |
question := EmailMessage compose: [ :mail | mail from: 'ana@example.org'; subject: 'Lunch?' ].
answer := EmailMessage compose: [ :mail | mail from: 'bob@example.org'; subject: 'Re: Lunch?'; inReplyTo: question ].
conversations := EmailConversation from: { answer. question }.
conversations size. ""1""
conversations first message subject. ""'Lunch?'""
conversations first replies size. ""1""
```

My message is nil when several messages answer one that is not in the list. Subjects are not compared: two messages with the same subject and no common identifier are two conversations.
"
Class {
	#name : 'EmailConversation',
	#superclass : 'Object',
	#instVars : [
		'message',
		'replies'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'instance creation' }
EmailConversation class >> from: aCollection [
	"The conversations of some messages, in the order of their first messages in the collection."

	^ EmailConversationBuilder new conversationsFrom: aCollection
]

{ #category : 'instance creation' }
EmailConversation class >> message: aMessageOrNil replies: aCollection [

	^ self new setMessage: aMessageOrNil replies: aCollection
]

{ #category : 'accessing' }
EmailConversation >> date [
	"The date of my message, or the first one of an answer when it is missing. It can be nil."

	message ifNotNil: [ ^ message date ].
	replies do: [ :each | each date ifNotNil: [ :date | ^ date ] ].
	^ nil
]

{ #category : 'accessing' }
EmailConversation >> message [
	"The first message, or nil when it is missing."

	^ message
]

{ #category : 'accessing' }
EmailConversation >> messages [
	"All messages of the conversation, each one before its answers."

	^ Array streamContents: [ :stream | self messagesDo: [ :each | stream nextPut: each ] ]
]

{ #category : 'enumerating' }
EmailConversation >> messagesDo: aBlock [
	"Give all messages to aBlock, each one before its answers."

	| waiting |
	waiting := OrderedCollection with: self.
	[ waiting isEmpty ] whileFalse: [
			| next |
			next := waiting removeLast.
			next message ifNotNil: [ :found | aBlock value: found ].
			next replies reverseDo: [ :each | waiting addLast: each ] ]
]

{ #category : 'printing' }
EmailConversation >> printOn: aStream [

	super printOn: aStream.
	aStream << ' (' << (self subject ifNil: [ '' ]) << ')'
]

{ #category : 'accessing' }
EmailConversation >> replies [
	"The conversations that answer my message, the oldest first."

	^ replies
]

{ #category : 'initialization' }
EmailConversation >> setMessage: aMessageOrNil replies: aCollection [
	"The answers are sorted by date. One without a date stays after the one that was before it in the list."

	| last dates |
	message := aMessageOrNil.
	dates := IdentityDictionary new.
	last := DateAndTime fromSeconds: 0.
	aCollection do: [ :each | dates at: each put: (last := each date ifNil: [ last ]) ].
	replies := aCollection asArray sorted: [ :a :b | (dates at: a) <= (dates at: b) ]
]

{ #category : 'accessing' }
EmailConversation >> subject [
	"The subject of the first message that has one, or nil."

	self messagesDo: [ :each | each subject ifNotNil: [ :subject | ^ subject ] ].
	^ nil
]
