"
I sort messages into conversations. EmailConversation class>>#from: uses me.

First each message goes under the last message that it names. Then the lists in References join the messages that are missing. A link that would make a loop is left out, so wrong identifiers cannot hurt. The work grows with the number of identifiers.

```smalltalk
| message |
message := EmailMessage compose: [ :mail | mail subject: 'Lunch?' ].
(EmailConversationBuilder new conversationsFrom: { message }) size. ""1""
```
"
Class {
	#name : 'EmailConversationBuilder',
	#superclass : 'Object',
	#instVars : [
		'nodes',
		'nodesById'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'private' }
EmailConversationBuilder >> addMessage: aMessage [
	"The second message with the same identifier gets a node of its own that nobody can name."

	| node |
	node := EmailConversationNode on: aMessage.
	nodes add: node.
	aMessage messageId ifNotNil: [ :identifier | nodesById at: identifier ifAbsentPut: [ node ] ]
]

{ #category : 'private' }
EmailConversationBuilder >> ancestorsOf: aMessage [
	"The identifiers before aMessage, the oldest first. The last one in References is the message that is answered."

	^ aMessage references ifEmpty: [ aMessage inReplyTo ]
]

{ #category : 'private' }
EmailConversationBuilder >> conversations [
	"Go through the nodes from below, so that the answers of a node are ready when its turn comes."

	| answers roots |
	answers := IdentityDictionary new.
	roots := nodes select: [ :each | each parent isNil ].
	(self nodesBelow: roots) reverseDo: [ :node |
		answers at: node put: (self conversationsAt: node with: (node children flatCollect: [ :child | answers removeKey: child ])) ].
	^ roots flatCollect: [ :each | answers at: each ] as: Array
]

{ #category : 'private' }
EmailConversationBuilder >> conversationsAt: aNode with: aCollection [
	"The place of a missing message is taken by its answers. At the top, a missing message holds its answers together when there are several."

	aNode message ifNil: [ (aNode parent isNotNil or: [ aCollection size < 2 ]) ifTrue: [ ^ aCollection ] ].
	^ { (EmailConversation message: aNode message replies: aCollection) }
]

{ #category : 'building' }
EmailConversationBuilder >> conversationsFrom: aCollection [
	"In the order of the first message of each."

	| ancestors |
	ancestors := OrderedCollection new.
	aCollection do: [ :each |
			self addMessage: each.
			ancestors add: (self ancestorsOf: each) ].
	nodes copy
		with: ancestors
		do: [ :node :identifiers | identifiers ifNotEmpty: [ node moveUnder: (self nodeNamed: identifiers last) ] ].
	ancestors do: [ :identifiers | self linkAll: identifiers ].
	^ self conversations
]

{ #category : 'initialization' }
EmailConversationBuilder >> initialize [

	super initialize.
	nodes := OrderedCollection new.
	nodesById := Dictionary new
]

{ #category : 'private' }
EmailConversationBuilder >> linkAll: aCollection [

	aCollection overlappingPairsDo: [ :older :newer | (self nodeNamed: newer) moveUnder: (self nodeNamed: older) ]
]

{ #category : 'private' }
EmailConversationBuilder >> nodeNamed: aString [
	"A message that is not in the list has a node without a message."

	^ nodesById at: aString ifAbsentPut: [ nodes add: (EmailConversationNode on: nil) ]
]

{ #category : 'private' }
EmailConversationBuilder >> nodesBelow: aCollection [
	"The nodes, each one before those under it."

	| all index |
	all := aCollection asOrderedCollection copy.
	index := 1.
	[ index <= all size ] whileTrue: [
			all addAll: (all at: index) children.
			index := index + 1 ].
	^ all
]
