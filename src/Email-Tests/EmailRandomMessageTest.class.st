"
I read random messages that this project wrote, and compare with what was put in them. Python does the same in `scripts/compare.py`.
"
Class {
	#name : 'EmailRandomMessageTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Random',
	#package : 'Email-Tests',
	#tag : 'Random'
}

{ #category : 'support' }
EmailRandomMessageTest >> compare: aDictionary with: anotherDictionary [
	"The first one can say less: it has only the text of a text, and no bytes."

	aDictionary keysAndValuesDo: [ :key :value |
		| other |
		other := anotherDictionary at: key ifAbsent: [ nil ].
		key = 'parts'
			ifFalse: [
				key = 'fields'
					ifTrue: [ self compare: value with: other ]
					ifFalse: [ self assert: key -> other equals: key -> value ] ]
			ifTrue: [
				self assert: other size equals: value size.
				value with: other do: [ :each :otherPart | self compare: each with: otherPart ] ] ]
]

{ #category : 'accessing' }
EmailRandomMessageTest >> defaultTimeLimit [
	"There is much to read, and the computers of CI are slow."

	^ 2 minutes
]

{ #category : 'tests' }
EmailRandomMessageTest >> testChangedMessagesAreReadAsTheyWereWritten [
	"Another part and another subject, in a message that was read."

	| writer describer |
	writer := EmailRandomWriter seed: 113.
	describer := EmailDescriber new.
	300 timesRepeat: [
		| message expected new |
		message := EmailMessage fromBytes: writer next key asByteArray.
		message isMultipart ifTrue: [
			new := EmailPart text: 'One more'.
			message addPart: new.
			message header at: 'Subject' put: 'Déjà vu'.
			expected := describer describe: message.
			self compare: expected with: (describer describe: (EmailMessage fromBytes: message asByteArray)).
			self assert: (EmailMessage fromBytes: message asByteArray) parts last text equals: 'One more' ] ]
]

{ #category : 'tests' }
EmailRandomMessageTest >> testMessagesAreReadAsTheyWereWritten [

	| writer describer |
	writer := EmailRandomWriter seed: 112.
	describer := EmailDescriber new.
	1000 timesRepeat: [
		| pair message |
		pair := writer next.
		message := EmailMessage fromBytes: pair key asByteArray.
		self assertEmpty: message faults.
		self compare: pair value with: (describer describe: message) ]
]
