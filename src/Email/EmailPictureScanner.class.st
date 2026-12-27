"
I find the pictures that a page shows with an address `cid:` (RFC 2392), and give each Content-ID to a block, with the place of the address in the page.

```smalltalk
| found |
found := OrderedCollection new.
EmailPictureScanner
	scan: '<p>acid:rain</p><img src=""cid:dot@example.org"">'
	do: [ :identifier :start :end | found add: identifier ].
found asArray. ""#('dot@example.org')""
```

An address counts where a page takes a picture from: in attributes such as `src`, `srcset` and `background`, and in the `url()` of a style. The same letters in a text, in a comment or in a link are no picture.
"
Class {
	#name : 'EmailPictureScanner',
	#superclass : 'EmailHtmlScanner',
	#instVars : [
		'block'
	],
	#category : 'Email-Questions',
	#package : 'Email',
	#tag : 'Questions'
}

{ #category : 'scanning' }
EmailPictureScanner class >> scan: aString do: aBlock [
	"Give each Content-ID, and the first and the last place of its address in aString, to aBlock, in the order of the page."

	(self new
		 setInput: aString;
		 block: aBlock) scan
]

{ #category : 'initialization' }
EmailPictureScanner >> block: aBlock [

	block := aBlock
]

{ #category : 'private' }
EmailPictureScanner >> decodePercent: aString [
	"A plus is a plus here. It is a space only in the forms of the web."

	^ [ (aString copyReplaceAll: '+' with: '%2B') urlDecoded ]
		  on: Error
		  do: [ :error | error return: aString ]
]

{ #category : 'private' }
EmailPictureScanner >> endOfStyleAddressFrom: start to: end [
	"The index of the last character of an address in the `url()` of a style."

	start to: end do: [ :index |
			((input at: index) isSeparator or: [ ('()<>' includes: (input at: index)) or: [ (self sizeOfQuoteAt: index) > 0 ] ]) ifTrue: [
				^ index - 1 ] ].
	^ end
]

{ #category : 'testing' }
EmailPictureScanner >> isPicture: anAttribute of: anElement [
	"Whether a page takes a picture from this attribute. The attribute `href` is a link, except in the pictures of SVG."

	^ (#( 'src' 'background' 'poster' 'data' ) includes: anAttribute) or: [
		  (#( 'href' 'xlink:href' ) includes: anAttribute) and: [ #( 'image' 'feimage' ) includes: anElement ] ]
]

{ #category : 'private' }
EmailPictureScanner >> sizeOfQuoteAt: anIndex [
	"How many characters the quotation mark at anIndex has, or 0 when there is none. In an attribute, it can be an entity."

	| character end |
	character := input at: anIndex.
	('"''' includes: character) ifTrue: [ ^ 1 ].
	character = $& ifFalse: [ ^ 0 ].
	end := self endOfEntityIn: input from: anIndex.
	(end > 0 and: [ #( 34 39 ) includes: (self codeOf: (input copyFrom: anIndex + 1 to: end - 1)) ]) ifFalse: [ ^ 0 ].
	^ end - anIndex + 1
]

{ #category : 'private' }
EmailPictureScanner >> useAddressFrom: start to: end [
	"Another kind of address is not for me."

	(end - start >= 3 and: [ (input copyFrom: start to: start + 3) sameAs: 'cid:' ]) ifFalse: [ ^ self ].
	block value: (self decodePercent: (self decodeEntities: (input copyFrom: start + 4 to: end))) value: start value: end
]

{ #category : 'hooks' }
EmailPictureScanner >> useElement: aName isEnd: aBoolean attributes: start to: end [

	aBoolean ifTrue: [ ^ self ].
	self attributesFrom: start to: end do: [ :name :from :to |
			name = 'style' ifTrue: [ self useStyle: from to: to ].
			name = 'srcset' ifTrue: [ self useWordsFrom: from to: to ].
			(self isPicture: name of: aName) ifTrue: [ self useValueFrom: from to: to ] ]
]

{ #category : 'hooks' }
EmailPictureScanner >> useStyle: start to: end [
	"The address can be in quotes."

	| style index |
	style := input copyFrom: start to: end.
	index := 1.
	[ (index := style findString: 'url(' startingAt: index caseSensitive: false) > 0 ] whileTrue: [
			| from |
			index := index + 4.
			from := self skipSpaceFrom: start + index - 1 to: end.
			from <= end ifTrue: [
					from := from + (self sizeOfQuoteAt: from).
					self useAddressFrom: from to: (self endOfStyleAddressFrom: from to: end) ] ]
]

{ #category : 'private' }
EmailPictureScanner >> useValueFrom: start to: end [
	"White space around the address does not belong to it."

	| last |
	last := end.
	[ last >= start and: [ (input at: last) isSeparator ] ] whileTrue: [ last := last - 1 ].
	self useAddressFrom: (self skipSpaceFrom: start to: last) to: last
]

{ #category : 'private' }
EmailPictureScanner >> useWordsFrom: start to: end [
	"The value has several addresses, each with a size after it, and commas between them."

	| from |
	from := start.
	start to: end + 1 do: [ :index |
			(index > end or: [ (input at: index) isSeparator or: [ (input at: index) = $, ] ]) ifTrue: [
					self useAddressFrom: from to: index - 1.
					from := index + 1 ] ]
]
