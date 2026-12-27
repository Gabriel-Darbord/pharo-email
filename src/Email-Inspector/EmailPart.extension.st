Extension { #name : 'EmailPart' }

{ #category : '*Email-Inspector' }
EmailPart >> hasInspectorText [

	^ self contentType beginsWith: 'text/'
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorFaults: aBuilder [
	"What is wrong in me and in the parts under me. A double click opens a fault."

	<inspectorPresentationOrder: 4 title: 'Faults'>
	^ aBuilder newTable
		  addColumn: ((SpStringTableColumn title: 'Part' evaluated: [ :fault | fault part path ])
				   width: 60;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Line' evaluated: [ :fault | fault line ifNil: [ '' ] ])
				   width: 60;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Fault' evaluated: #description);
		  items: self faults;
		  whenActivatedDo: [ :selection | selection selectedItem inspect ];
		  beResizable;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorHeader: aBuilder [
	"The fields in their order, decoded. A double click opens one."

	<inspectorPresentationOrder: 2 title: 'Header'>
	^ aBuilder newTable
		  addColumn: ((SpStringTableColumn title: 'Name' evaluated: #name)
				   width: 160;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :field | field text ]);
		  items: header fields;
		  whenActivatedDo: [ :selection | selection selectedItem inspect ];
		  beResizable;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorLabel [
	"My type, the name of my file or the subject of my message, and how many bytes my content has in the source. A new part has no source."

	^ String streamContents: [ :stream |
			  stream << self contentType.
			  self inspectorName ifNotNil: [ :name | stream << ', ' << (name truncateWithElipsisTo: 80) ].
			  self isMultipart ifFalse: [
					  body encodedSegment ifNotNil: [ :content |
							  stream << ', '.
							  content size printOn: stream.
							  stream << ' bytes' ] ] ]
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorName [

	^ self fileName
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorParts: aBuilder [
	"The tree of the parts, with those of attached messages. A double click opens a part."

	<inspectorPresentationOrder: 0 title: 'Parts'>
	^ aBuilder newTree
		  roots: { self };
		  display: [ :each | each inspectorLabel ];
		  children: [ :each | each children ];
		  whenActivatedDo: [ :selection | selection selectedItem inspect ];
		  expandRoots;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorSource: aBuilder [

	<inspectorPresentationOrder: 3 title: 'Source'>
	^ aBuilder newCode
		  withoutSyntaxHighlight;
		  text: self inspectorSourceText;
		  beNotEditable;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorSourceText [
	"My bytes as a text, up to a limit: an attachment can be very long, and the inspector shows this page at once."

	| limit bytes text |
	limit := 200000.
	bytes := ByteArray streamContents: [ :stream | self writeOn: stream ] limitedTo: limit.
	text := ((EmailCharset named: '') decode: bytes) withInternalLineEndings.
	bytes size < limit ifTrue: [ ^ text ].
	^ String streamContents: [ :stream |
			  stream << text.
			  stream
				  cr;
				  << '[The rest is not shown.]' ]
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorText: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Text'>
	^ aBuilder newText
		  text: self inspectorTextToShow withInternalLineEndings;
		  beNotEditable;
		  yourself
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorTextContext: aContext [
	"A picture has no text to show."

	aContext active: self hasInspectorText
]

{ #category : '*Email-Inspector' }
EmailPart >> inspectorTextToShow [

	^ self text
]
