Class {
	#name : 'EmailQuestionsTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailQuestionsTest >> testAttachedMessageIsAnAttachment [

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b

--b

See this
--b
Content-Type: message/rfc822

Subject: inner

Hidden
--b--
'.
	self assert: message textToShow equals: 'See this'.
	self assert: message attachments size equals: 1.
	self assert: message attachments first attachedMessage subject equals: 'inner'
]

{ #category : 'tests' }
EmailQuestionsTest >> testBrokenHtmlToText [

	#( '<' '<p' '<p a="' '&' '&#' '&#x110000;' '<!--' '</' '<script>' ) do: [ :each |
		self assert: (self textOfPage: 'Text' , each) isString ]
]

{ #category : 'tests' }
EmailQuestionsTest >> testHtmlToText [

	self assert: (self textOfPage: 'a &amp; b &lt;c&gt; &eacute; &#233; &#xE9;') equals: 'a & b <c> é é é'.
	self assert: (self textOfPage: 'one<br>two') lines equals: #( 'one' 'two' ).
	self
		assert: (self textOfPage: '  many 
   spaces ')
		equals: 'many spaces'.
	self assert: (self textOfPage: '<style>p { color: red }</style><script>if (a < b) x();</script>Text<!-- note -->') equals: 'Text'.
	self assertCollection: (self textOfPage: '<ul><li>one</li><li>two</li></ul>') lines hasSameElements: #( '- one' '- two' ).
	self assert: (self textOfPage: '<a href="https://example.org">here</a>') equals: 'here'
]

{ #category : 'tests' }
EmailQuestionsTest >> testPageUsesOnlyPictures [
	"A part that is no picture could be a page with a script."

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           html: '<img src="cid:a"><img src=''cid:b''><img src="cid:none">';
				           picture: #[ 1 ] type: 'image/png' id: 'a';
				           picture: #[ 1 ] type: 'text/html' id: 'b' ].
	self assert: message htmlWithPictures equals: '<img src="data:image/png;base64,AQ=="><img src=''cid:b''><img src="cid:none">'
]

{ #category : 'tests' }
EmailQuestionsTest >> testPictureBetweenTexts [
	"RFC 8621, 4.1.4: a picture between two texts is shown between them, and is also an attachment."

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b

--b

Before
--b
Content-Type: image/png
Content-Transfer-Encoding: base64

AAEC
--b

After
--b
Content-Disposition: attachment

A file
--b--
'.
	self assert: message textToShow equals: 'Before' , String cr , 'After'.
	self assert: message attachments size equals: 2.
	self assert: (message htmlWithPictures includesSubstring: 'data:image/png;base64,AAEC')
]

{ #category : 'tests' }
EmailQuestionsTest >> testPlainTextIsPreferred [

	| message |
	message := self read: 'Content-Type: multipart/alternative; boundary=b

--b

Plain
--b
Content-Type: text/html

<p>Page</p>
--b--
'.
	self assert: message textToShow equals: 'Plain'.
	self assert: message htmlWithPictures trimBoth equals: '<p>Page</p>'.
	self assertEmpty: message attachments
]

{ #category : 'tests' }
EmailQuestionsTest >> testTextToShow [

	self
		assert: (self read: 'Subject: x

Hello') textToShow
		equals: 'Hello'.
	self
		assert: (self read: 'Content-Type: text/html

<p>One</p><p>Two</p>') textToShow lines
		equals: #( 'One' '' 'Two' ).
	self assertEmpty: (self read: 'Content-Type: image/png

xx') textToShow
]

{ #category : 'tests' }
EmailQuestionsTest >> textOfPage: aString [

	^ EmailHtmlToText convert: aString
]
