"
I find the parts of a message that a reader of mail shows, and those that it offers to save. I follow the algorithm of JMAP (RFC 8621, 4.1.4).

```smalltalk
| message finder |
message := EmailMessage multipart: 'alternative' parts: {
	(EmailPart text: 'Hello').
	(EmailPart html: '<b>Hello</b>') }.
finder := EmailContentFinder on: message.
finder textParts size. ""1""
finder htmlParts first contentType. ""'text/html'""
```

`textParts` and `htmlParts` are two ways to show the same message, in the order of the parts. A part that has only one form is in both. A picture between two texts is also in them. JMAP then does not count it as an attachment. I do, because a program that saves the attachments must not lose it. I do not look into attached messages: they are attachments.
"
Class {
	#name : 'EmailContentFinder',
	#superclass : 'Object',
	#instVars : [
		'textParts',
		'htmlParts',
		'attachments'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'instance creation' }
EmailContentFinder class >> on: aPart [

	^ self new
		  search: aPart;
		  yourself
]

{ #category : 'private' }
EmailContentFinder >> addForm: aPart texts: textsOrNil pages: pagesOrNil [

	| list |
	list := attachments.
	aPart contentType = 'text/plain' ifTrue: [ list := textsOrNil ].
	aPart contentType = 'text/html' ifTrue: [ list := pagesOrNil ].
	list ifNotNil: [ list add: aPart ]
]

{ #category : 'private' }
EmailContentFinder >> addShown: aPart texts: textsOrNil pages: pagesOrNil [
	"A picture is in the lists of the texts, and is also something to save."

	textsOrNil ifNotNil: [ textsOrNil add: aPart ].
	pagesOrNil ifNotNil: [ pagesOrNil add: aPart ].
	(self isMedia: aPart contentType) ifTrue: [ attachments add: aPart ]
]

{ #category : 'accessing' }
EmailContentFinder >> attachments [
	"All parts that are not shown as a text, also the pictures of a page."

	^ attachments
]

{ #category : 'private' }
EmailContentFinder >> completeTexts: texts from: textCount pages: pages from: pageCount [
	"An alternative with only one form is shown with it in both lists."

	texts size = textCount
		ifTrue: [ texts addAll: (pages allButFirst: pageCount) ]
		ifFalse: [ pages size = pageCount ifTrue: [ pages addAll: (texts allButFirst: textCount) ] ]
]

{ #category : 'accessing' }
EmailContentFinder >> htmlParts [

	^ htmlParts
]

{ #category : 'initialization' }
EmailContentFinder >> initialize [

	super initialize.
	textParts := OrderedCollection new.
	htmlParts := OrderedCollection new.
	attachments := OrderedCollection new
]

{ #category : 'testing' }
EmailContentFinder >> isMedia: aString [

	^ #( 'image/' 'audio/' 'video/' ) anySatisfy: [ :each | aString beginsWith: each ]
]

{ #category : 'testing' }
EmailContentFinder >> isShown: aPart isFirst: aBoolean in: aSubtype [
	"A text with the name of a file is an attachment, except at the first place."

	| type |
	type := aPart contentType.
	aPart contentDisposition = 'attachment' ifTrue: [ ^ false ].
	(#( 'text/plain' 'text/html' ) includes: type) | (self isMedia: type) ifFalse: [ ^ false ].
	aBoolean ifTrue: [ ^ true ].
	^ aSubtype ~= 'related' and: [ (self isMedia: type) or: [ aPart fileName isNil ] ]
]

{ #category : 'searching' }
EmailContentFinder >> search: aPart [

	self
		search: { aPart }
		in: 'mixed'
		isInAlternative: false
		texts: textParts
		pages: htmlParts
]

{ #category : 'searching' }
EmailContentFinder >> search: aCollection in: aSubtype isInAlternative: aBoolean texts: textsOrNil pages: pagesOrNil [
	"This is the function parseStructure of RFC 8621. A list is nil inside an alternative that has the other form."

	| texts pages textCount pageCount |
	texts := textsOrNil.
	pages := pagesOrNil.
	textCount := texts ifNil: [ 0 ] ifNotNil: [ texts size ].
	pageCount := pages ifNil: [ 0 ] ifNotNil: [ pages size ].
	aCollection doWithIndex: [ :part :index |
			| type |
			type := part contentType.
			part isMultipart
				ifTrue: [
						| subtype |
						subtype := type copyAfter: $/.
						self
							search: part parts
							in: subtype
							isInAlternative: (aBoolean or: [ subtype = 'alternative' ])
							texts: texts
							pages: pages ]
				ifFalse: [
						(self isShown: part isFirst: index = 1 in: aSubtype)
							ifFalse: [ attachments add: part ]
							ifTrue: [
									aSubtype = 'alternative'
										ifTrue: [ self addForm: part texts: texts pages: pages ]
										ifFalse: [
												(aBoolean and: [ type = 'text/plain' ]) ifTrue: [ pages := nil ].
												(aBoolean and: [ type = 'text/html' ]) ifTrue: [ texts := nil ].
												self addShown: part texts: texts pages: pages ] ] ] ].
	(aSubtype = 'alternative' and: [ texts isNotNil and: [ pages isNotNil ] ]) ifTrue: [
			self
				completeTexts: texts
				from: textCount
				pages: pages
				from: pageCount ]
]

{ #category : 'accessing' }
EmailContentFinder >> textParts [

	^ textParts
]
