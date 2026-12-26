"
I am a place in a conversation while EmailConversationBuilder works. My message is nil when other messages name it and nobody has it.

`top` is a node above me, or me. I shorten the way to the highest node each time I go there, so the search for loops stays fast in long conversations.

```smalltalk
| first second |
first := EmailConversationNode on: nil.
second := EmailConversationNode on: nil.
second moveUnder: first.
second highest == first. ""true""
```
"
Class {
	#name : 'EmailConversationNode',
	#superclass : 'Object',
	#instVars : [
		'message',
		'parent',
		'children',
		'top'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'instance creation' }
EmailConversationNode class >> on: aMessageOrNil [

	^ self new setMessage: aMessageOrNil
]

{ #category : 'accessing' }
EmailConversationNode >> children [

	^ children
]

{ #category : 'accessing' }
EmailConversationNode >> highest [
	"The node that has no parent. All nodes on the way to it then know it."

	| highest each |
	highest := self.
	[ highest top == highest ] whileFalse: [ highest := highest top ].
	each := self.
	[ each == highest ] whileFalse: [
			| next |
			next := each top.
			each top: highest.
			each := next ].
	^ highest
]

{ #category : 'accessing' }
EmailConversationNode >> message [

	^ message
]

{ #category : 'linking' }
EmailConversationNode >> moveUnder: aNode [
	"Do nothing when I have a parent already, or when I am above aNode."

	(parent isNotNil or: [ aNode highest == self ]) ifTrue: [ ^ self ].
	parent := aNode.
	top := aNode.
	aNode children add: self
]

{ #category : 'accessing' }
EmailConversationNode >> parent [

	^ parent
]

{ #category : 'initialization' }
EmailConversationNode >> setMessage: aMessageOrNil [

	message := aMessageOrNil.
	children := OrderedCollection new.
	top := self
]

{ #category : 'accessing' }
EmailConversationNode >> top [

	^ top
]

{ #category : 'accessing' }
EmailConversationNode >> top: aNode [

	top := aNode
]
