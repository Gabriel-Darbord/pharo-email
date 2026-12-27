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
EmailQuestionsTest >> testFileOfAMac [
	"RFC 1740: the two parts are the halves of one file. The second one is what other systems can use."

	| message |
	message := self read: 'Content-Type: multipart/mixed; boundary=b

--b

Hello
--b
Content-Type: multipart/appledouble; boundary=c
Content-Disposition: attachment

--c
Content-Type: application/applefile; name=a.png

x
--c
Content-Type: image/png; name=a.png
Content-Disposition: attachment

y
--c--
--b--
'.
	self assert: (message attachments collect: [ :each | each contentType ]) equals: #( 'application/applefile'
	   'image/png' )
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
EmailQuestionsTest >> testIdentifiersInAPage [
	"Only a place where the page shows a picture counts, and not a text, a comment or a link."

	{
		('<img src="cid:a@example.org">' -> #( 'a@example.org' )).
		('<IMG SRC = cid:a@example.org>' -> #( 'a@example.org' )).
		('<img src=''CID:a&#64;example.org''>' -> #( 'a@example.org' )).
		('<img srcset="cid:a@example.org 1x, cid:b@example.org 2x">' -> #( 'a@example.org' 'b@example.org' )).
		('<td background="cid:a@example.org">' -> #( 'a@example.org' )).
		('<p style="background: url(cid:a@example.org)">' -> #( 'a@example.org' )).
		('<p style="background: url(&quot;cid:a@example.org&quot;)">' -> #( 'a@example.org' )).
		('<style>p { background: url(''cid:a@example.org'') }</style>' -> #( 'a@example.org' )).
		('<p>acid:a@example.org cid:a@example.org</p>' -> #(  )).
		('<img src="acid:a@example.org">' -> #(  )).
		('<img alt="cid:a@example.org">' -> #(  )).
		('<a href="cid:a@example.org">cid:a@example.org</a>' -> #(  )).
		('<!-- <img src="cid:a@example.org"> -->' -> #(  )) } do: [ :each |
		self assert: each key -> (EmailPageWriter identifiersIn: each key) asSet equals: each key -> each value asSet ]
]

{ #category : 'tests' }
EmailQuestionsTest >> testLinkToAFile [
	"The page has a link to the file and cannot show it, so the file is an attachment."

	| message |
	message := self read: 'Content-Type: multipart/related; boundary=b

--b
Content-Type: text/html

<a href="cid:doc@example.org">Here</a>
--b
Content-Type: application/pdf; name=test.pdf
Content-ID: <doc@example.org>

x
--b--
'.
	self assertEmpty: message pictures.
	self assert: (message attachments collect: [ :each | each fileName ]) equals: #( 'test.pdf' )
]

{ #category : 'tests' }
EmailQuestionsTest >> testMultipartThatIsAnAttachment [

	| text message |
	text := 'Content-Type: multipart/mixed; boundary=b

--b

Hello
--b
Content-Type: multipart/alternative; boundary=c
Content-Disposition: attachment; filename=extra.mime

--c

Other
--c--
--b--
'.
	message := self read: text.
	self assert: message textToShow equals: 'Hello'.
	self assert: (message attachments collect: [ :each | each fileName ]) equals: #( 'extra.mime' ).
	self assert: (message attachments first content asString includesSubstring: 'Other').
	"The message itself has nothing else to show."
	message := self read: 'Content-Disposition: attachment
' , text.
	self assert: message textToShow equals: 'Hello'
]

{ #category : 'tests' }
EmailQuestionsTest >> testPageUsesOnlyPictures [
	"A part that is no picture could be a page with a script."

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           html: '<img src="cid:a@example.org"><img src=''cid:b@example.org''><img src="cid:none">';
				           picture: #[ 1 ] type: 'image/png' id: 'a@example.org';
				           picture: #[ 1 ] type: 'text/html' id: 'b@example.org' ].
	self assert: message htmlWithPictures equals: '<img src="data:image/png;base64,AQ=="><img src=''cid:b@example.org''><img src="cid:none">'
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
EmailQuestionsTest >> testPictureInAMixedMessage [
	"The page shows the picture, so it is not there a second time after the page."

	| text message |
	text := 'Content-Type: multipart/mixed; boundary=b

--b
Content-Type: text/html

<p>Hi<img src="cid:i@example.org"></p>
--b
Content-Type: image/png
Content-ID: <i@example.org>
Content-Transfer-Encoding: base64

AQ==
--b--
'.
	message := self read: text.
	self assert: message htmlWithPictures equals: '<p>Hi<img src="data:image/png;base64,AQ=="></p>'.
	self assert: message pictures size equals: 1.
	self assertEmpty: message attachments.
	message := self read: (text copyReplaceAll: 'src="cid:' with: 'alt="cid:').
	self assert: (message htmlWithPictures includesSubstring: 'data:image/png').
	self assert: message attachments size equals: 1
]

{ #category : 'tests' }
EmailQuestionsTest >> testPictureWhoseIdentifierHasAPlus [

	#( 'i+one@example.org' 'i%2Bone@example.org' ) do: [ :each |
			| message |
			message := EmailMessage compose: [ :mail |
					           mail
						           html: '<img src="cid:' , each , '">';
						           picture: #[ 1 ] type: 'image/png' id: 'i+one@example.org' ].
			self assert: message pictures size equals: 1.
			self assert: message htmlWithPictures equals: '<img src="data:image/png;base64,AQ==">' ]
]

{ #category : 'tests' }
EmailQuestionsTest >> testPicturesOfAnAttachedMessage [
	"They have the same Content-ID as the picture of the message, or are the only ones."

	| inner page message |
	page := '<img src="cid:i@example.org">'.
	inner := EmailMessage compose: [ :mail |
			         mail
				         html: page;
				         picture: #[ 2 ] type: 'image/png' id: 'i@example.org' ].
	message := EmailMessage compose: [ :mail |
			           mail
				           html: page;
				           picture: #[ 1 ] type: 'image/png' id: 'i@example.org';
				           attachMessage: inner ].
	self assert: message htmlWithPictures equals: '<img src="data:image/png;base64,AQ==">'.
	message := EmailMessage compose: [ :mail |
			           mail
				           html: page;
				           attachMessage: inner ].
	self assert: message htmlWithPictures equals: page
]

{ #category : 'tests' }
EmailQuestionsTest >> testPicturesWithTheSameIdentifier [
	"The page shows one of them. The other must not be lost."

	| message |
	message := EmailMessage compose: [ :mail |
			           mail
				           html: '<img src="cid:i@example.org">';
				           picture: #[ 1 ] type: 'image/png' id: 'i@example.org';
				           picture: #[ 2 ] type: 'image/png' id: 'i@example.org' ].
	self assert: (message pictures collect: [ :each | each content ]) equals: { #[ 1 ] }.
	self assert: (message attachments collect: [ :each | each content ]) equals: { #[ 2 ] }.
	self assert: message htmlWithPictures equals: '<img src="data:image/png;base64,AQ==">'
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
EmailQuestionsTest >> testRelatedPageIsNamedByStart [
	"RFC 2387, 3.2. When the name is wrong, the first part counts."

	| text |
	text := 'Content-Type: multipart/related; boundary=b; start="<root@example.org>"

--b
Content-Type: image/png
Content-ID: <i@example.org>
Content-Transfer-Encoding: base64

AQ==
--b
Content-Type: text/html
Content-ID: <root@example.org>

<p>Hi<img src="cid:i@example.org"></p>
--b--
'.
	#( '"<root@example.org>"' 'root@example.org' ) do: [ :each |
			| message |
			message := self read: (text copyReplaceAll: '"<root@example.org>"' with: each).
			self assert: message textToShow equals: 'Hi'.
			self assertEmpty: message attachments.
			self assert: message htmlWithPictures equals: '<p>Hi<img src="data:image/png;base64,AQ=="></p>' ].
	self assertEmpty: (self read: (text copyReplaceAll: '"<root@example.org>"' with: 'other@example.org')) textToShow
]

{ #category : 'tests' }
EmailQuestionsTest >> testRelatedPageWithADisposition [
	"RFC 2387, 4: the disposition of the page does not count in a multipart/related."

	| message |
	message := self read: 'Content-Type: multipart/related; boundary=b; start="<root@example.org>"

--b
Content-Type: image/png
Content-ID: <i@example.org>
Content-Transfer-Encoding: base64

AQ==
--b
Content-Type: text/html
Content-ID: <root@example.org>
Content-Disposition: attachment; filename=page.html

<p>Hi<img src="cid:i@example.org"></p>
--b--
'.
	self assert: message textToShow equals: 'Hi'.
	self assert: message htmlWithPictures equals: '<p>Hi<img src="data:image/png;base64,AQ=="></p>'.
	self assertEmpty: message attachments
]

{ #category : 'tests' }
EmailQuestionsTest >> testRelatedPartIsNotShown [
	"Only the page of a multipart/related is shown. What another part has inside is not a text of the message, and is not lost."

	| message |
	message := self read: 'Content-Type: multipart/related; boundary=b

--b
Content-Type: text/html

<p>Hi</p>
--b
Content-Type: multipart/alternative; boundary=c

--c
Content-Type: text/plain

Hidden
--c
Content-Type: text/html

<p>Hidden</p>
--c--
--b--
'.
	self assert: message textToShow equals: 'Hi'.
	self deny: (message htmlWithPictures includesSubstring: 'Hidden').
	self denyEmpty: message attachments.
	self assert: (message attachments anySatisfy: [ :each | each content asString includesSubstring: 'Hidden' ])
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
