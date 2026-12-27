"
I test the pages of the inspector.
"
Class {
	#name : 'EmailInspectorTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailInspectorTest >> message [

	^ EmailMessage compose: [ :mail |
			  mail
				  from: 'Ana <ana@example.org>';
				  messageId: 'one@example.org';
				  subject: 'Café';
				  text: 'Hello';
				  attach: #[ 1 2 3 ] name: 'a.bin' type: 'application/octet-stream' ]
]

{ #category : 'tests' }
EmailInspectorTest >> rowsOf: aTable [

	^ aTable items
		  collect: [ :each | aTable columns collect: [ :column | (column evaluation cull: each) asString ] as: Array ]
		  as: Array
]

{ #category : 'tests' }
EmailInspectorTest >> testConversation [

	| question answer conversation tree |
	question := self message.
	answer := EmailMessage compose: [ :mail |
			          mail
				          from: 'bob@example.org';
				          subject: 'Re';
				          inReplyTo: question ].
	conversation := (EmailConversation from: {
			                 question.
			                 answer }) first.
	tree := conversation inspectorConversation: SpPresenter new.
	self assert: (tree display value: conversation) equals: 'Ana: Café'.
	self assert: ((tree children value: conversation) collect: tree display as: Array) equals: #( 'bob@example.org: Re' )
]

{ #category : 'tests' }
EmailInspectorTest >> testFaults [

	| table |
	table := (self read: 'From: ana@example.org
Date: soon

Text') inspectorFaults: SpPresenter new.
	self assert: (self rowsOf: table) equals: #( #( '' '2' 'The date is against the rules: Date' ) )
]

{ #category : 'tests' }
EmailInspectorTest >> testHeader [

	| table |
	table := (self read: 'Subject: =?utf-8?Q?Caf=C3=A9?=
To: ana@example.org

Text') inspectorHeader: SpPresenter new.
	self assert: (self rowsOf: table) equals: #( #( 'Subject' 'Café' ) #( 'To' 'ana@example.org' ) )
]

{ #category : 'tests' }
EmailInspectorTest >> testNewMessage [

	| message tree |
	message := self message.
	tree := message inspectorParts: SpPresenter new.
	self
		assert: ((tree children value: message) collect: tree display as: Array)
		equals: #( 'text/plain' 'application/octet-stream, a.bin' ).
	self assert: (message inspectorSource: SpPresenter new) text equals: message asByteArray asString withInternalLineEndings
]

{ #category : 'tests' }
EmailInspectorTest >> testPagesAreActive [

	| contexts titles |
	contexts := (StInspectionCollector on: self message) collectInspectionContexts select: [ :each | each isActive ].
	titles := contexts collect: [ :each | each title ] as: Array.
	self assert: (titles first: 5) equals: #( 'Parts' 'Text' 'Header' 'Source' 'Faults' )
]

{ #category : 'tests' }
EmailInspectorTest >> testParts [

	| message tree |
	message := EmailMessage fromBytes: self message asByteArray.
	tree := message inspectorParts: SpPresenter new.
	self assert: tree roots asArray equals: { message }.
	self assert: (tree display value: message) equals: 'multipart/mixed, Café'.
	self
		assert: ((tree children value: message) collect: tree display as: Array)
		equals: #( 'text/plain, 5 bytes' 'application/octet-stream, a.bin, 4 bytes' ).
	self assertEmpty: (tree children value: message parts first)
]

{ #category : 'tests' }
EmailInspectorTest >> testSource [

	self
		assert: ((self read: 'Subject: Hello

Text') inspectorSource: SpPresenter new) text lines
		equals: #( 'Subject: Hello' '' 'Text' ).
	self assert: (EmailMessage fromString: (String new: 1000000 withAll: $x)) inspectorSourceText size < 201000
]

{ #category : 'tests' }
EmailInspectorTest >> testText [

	| context |
	self assert: (self message inspectorText: SpPresenter new) text equals: 'Hello'.
	self assert: (self message parts first inspectorText: SpPresenter new) text equals: 'Hello'.
	context := StInspectionContext new.
	self message parts second inspectorTextContext: context.
	self deny: context isActive.
	self message inspectorTextContext: context.
	self assert: context isActive
]
