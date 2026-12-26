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

`textParts` and `htmlParts` are two ways to show the same message, in the order of the parts. A part that has only one form is in both. I do not look into attached messages: they are attachments.

I do three things that JMAP does not say:

- A picture between two texts is in the lists of the texts, and JMAP then does not count it as an attachment. I do, because a program that saves the attachments must not lose it.
- A multipart whose Content-Disposition is `attachment` is one attachment, and its texts are not shown.
- The first part of a `multipart/related` is the page, unless the parameter `start` names another one (RFC 2387, 3.2).
"
Class {
	#name : 'EmailContentFinder',
	#superclass : 'Object',
	#instVars : [
		'textParts',
		'htmlParts',
		'attachments',
		'root'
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
EmailContentFinder >> isExpanded: aPart [
	"Whether I look at the parts of aPart. A multipart that is an attachment is saved as one (RFC 2183, 2), except the message itself, which has nothing else to show, and the two halves of a file of a Mac (RFC 1740)."

	^ aPart isMultipart and: [
		  aPart == root or: [ aPart contentDisposition ~= 'attachment' or: [ aPart contentType = 'multipart/appledouble' ] ] ]
]

{ #category : 'testing' }
EmailContentFinder >> isMedia: aString [

	^ #( 'image/' 'audio/' 'video/' ) anySatisfy: [ :each | aString beginsWith: each ]
]

{ #category : 'testing' }
EmailContentFinder >> isShown: aPart isMain: aBoolean in: aSubtype [
	"A text with the name of a file is an attachment, except at the first place."

	| type |
	type := aPart contentType.
	aPart contentDisposition = 'attachment' ifTrue: [ ^ false ].
	(#( 'text/plain' 'text/html' ) includes: type) | (self isMedia: type) ifFalse: [ ^ false ].
	aBoolean ifTrue: [ ^ true ].
	^ aSubtype ~= 'related' and: [ (self isMedia: type) or: [ aPart fileName isNil ] ]
]

{ #category : 'private' }
EmailContentFinder >> mainPartOf: aMultipart [
	"The first part, or the one that the parameter `start` of a multipart/related names: RFC 2387, 3.2."

	| start identifier |
	start := aMultipart contentType = 'multipart/related' ifTrue: [ aMultipart contentTypeValue at: 'start' ].
	start ifNil: [ ^ aMultipart parts first ].
	identifier := (EmailIdentifierParser parse: start) ifEmpty: [ start ] ifNotEmpty: [ :all | all first ].
	^ aMultipart parts detect: [ :each | each contentId = identifier ] ifNone: [ aMultipart parts first ]
]

{ #category : 'searching' }
EmailContentFinder >> search: aPart [

	root := aPart.
	self
		search: { aPart }
		main: aPart
		in: 'mixed'
		isInAlternative: false
		texts: textParts
		pages: htmlParts
]

{ #category : 'searching' }
EmailContentFinder >> search: aCollection main: mainPart in: aSubtype isInAlternative: aBoolean texts: textsOrNil pages: pagesOrNil [
	"This is the function parseStructure of RFC 8621. A list is nil inside an alternative that has the other form."

	| texts pages textCount pageCount |
	texts := textsOrNil.
	pages := pagesOrNil.
	textCount := texts ifNil: [ 0 ] ifNotNil: [ texts size ].
	pageCount := pages ifNil: [ 0 ] ifNotNil: [ pages size ].
	aCollection do: [ :part |
			(self isExpanded: part)
				ifTrue: [
						self
							searchMultipart: part
							isInAlternative: aBoolean
							texts: texts
							pages: pages ]
				ifFalse: [
						(self isShown: part isMain: part == mainPart in: aSubtype)
							ifFalse: [ attachments add: part ]
							ifTrue: [
									aSubtype = 'alternative'
										ifTrue: [ self addForm: part texts: texts pages: pages ]
										ifFalse: [
												(aBoolean and: [ part contentType = 'text/plain' ]) ifTrue: [ pages := nil ].
												(aBoolean and: [ part contentType = 'text/html' ]) ifTrue: [ texts := nil ].
												self addShown: part texts: texts pages: pages ] ] ] ].
	(aSubtype = 'alternative' and: [ texts isNotNil and: [ pages isNotNil ] ]) ifTrue: [
			self
				completeTexts: texts
				from: textCount
				pages: pages
				from: pageCount ]
]

{ #category : 'searching' }
EmailContentFinder >> searchMultipart: aPart isInAlternative: aBoolean texts: textsOrNil pages: pagesOrNil [

	| subtype |
	aPart parts ifEmpty: [ ^ self ].
	subtype := aPart contentType copyAfter: $/.
	self
		search: aPart parts
		main: (self mainPartOf: aPart)
		in: subtype
		isInAlternative: (aBoolean or: [ subtype = 'alternative' ])
		texts: textsOrNil
		pages: pagesOrNil
]

{ #category : 'accessing' }
EmailContentFinder >> textParts [

	^ textParts
]
