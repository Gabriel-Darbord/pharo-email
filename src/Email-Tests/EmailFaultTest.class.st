Class {
	#name : 'EmailFaultTest',
	#superclass : 'EmailTestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
EmailFaultTest >> assert: aString hasFaults: anArray [
	"The fields that a message must have are added, so that only the other faults are there."

	self
		assert: (self faultKindsOf: 'From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 -0600
' , aString)
		equals: anArray
]

{ #category : 'tests' }
EmailFaultTest >> testContentFaults [

	self
		assert: 'Content-Transfer-Encoding: base64

SGk'
		hasFaults: #( #truncatedBase64 ).
	self
		assert: 'Content-Transfer-Encoding: base64

S*Gk='
		hasFaults: #( #invalidBase64 ).
	self
		assert: 'Content-Transfer-Encoding: quoted-printable

a=zz'
		hasFaults: #( #invalidQuotedPrintable ).
	self
		assert: 'Content-Transfer-Encoding: magic

Text'
		hasFaults: #( #unknownEncoding ).
	self
		assert: 'Content-Type: text/plain; charset=x-none

Text'
		hasFaults: #( #unknownCharset )
]

{ #category : 'tests' }
EmailFaultTest >> testContentThatEndsTooEarly [

	self
		assert: 'Content-Transfer-Encoding: base64

QQ='
		hasFaults: #( #truncatedBase64 ).
	self
		assert: 'Content-Transfer-Encoding: base64

QQ=='
		hasFaults: #(  ).
	self
		assert: 'Content-Transfer-Encoding: base64

QUE='
		hasFaults: #(  ).
	self
		assert: 'Content-Transfer-Encoding: quoted-printable

hello='
		hasFaults: #( #truncatedQuotedPrintable ).
	self
		assert: 'Content-Transfer-Encoding: quoted-printable

hello=
'
		hasFaults: #(  )
]

{ #category : 'tests' }
EmailFaultTest >> testCorrectMessage [

	self
		assert: 'Subject: Hello

Text
'
		hasFaults: #(  )
]

{ #category : 'tests' }
EmailFaultTest >> testDatesAgainstTheRules [
	"RFC 5322, 3.3 and 4.3. The date is still read."

	| faultsOf |
	faultsOf := [ :date | (self faultKindsOf: 'From: ana@example.org' , String cr , 'Date: ' , date) asArray ].
	#( 'Fri, 21 Nov 1997 09:55:06 -0600' '21 Nov 1997 09:55 +0000' 'Fri, 21 Nov 97 09:55:06 EST' 'Fri, 21 Nov 1997 09:55:06 GMT (noon)'
	   'Fri, 21 Nov 1997 09:55:06 Z' ) do: [ :each | self assert: each -> (faultsOf value: each) equals: each -> #(  ) ].
	#( 'Fri, 21 Nov 1997 09:55:06 +0060 GMT' 'Mon, 21 Nov 1997 09:55:06 +0000' 'Tue, 21 Nov 1899 09:55:06 +0000'
	   'Fri Nov 21 09:55:06 1997' 'Friday, 21 November 1997 09:55:06 GMT' 'Fri, 21 Nov 1997 09:55:06 +01:00'
	   'Fri, 21 Nov 1997 09:55:06 +0000 again' ) do: [ :each |
			self assert: (self field: 'Date' value: each) date dayOfMonth equals: 21.
			self assert: each -> (faultsOf value: each) equals: each -> #( #invalidDate ) ]
]

{ #category : 'tests' }
EmailFaultTest >> testEachKindHasADescription [

	EmailFault descriptions associationsDo: [ :each |
			self
				assert: (EmailFault
						 kind: each key
						 part: nil
						 offset: nil
						 detail: nil) description
				equals: each value ]
]

{ #category : 'tests' }
EmailFaultTest >> testEncodedMessages [
	"RFC 6532, 3.5: only a message/global can be encoded."

	self
		assert: 'Content-Type: message/rfc822
Content-Transfer-Encoding: base64

RnJvbTogYUBleGFtcGxlLm9yZw0KRGF0ZTogRnJpLCAyMSBOb3YgMTk5NyAwOTo1NTowNiAtMDYwMA0KDQo='
		hasFaults: #( #encodedStructure ).
	self
		assert: 'Content-Type: message/global
Content-Transfer-Encoding: base64

RnJvbTogYUBleGFtcGxlLm9yZw0KRGF0ZTogRnJpLCAyMSBOb3YgMTk5NyAwOTo1NTowNiAtMDYwMA0KDQo='
		hasFaults: #(  )
]

{ #category : 'tests' }
EmailFaultTest >> testFieldsThatMustBeThereOnce [

	self
		assert: (self faultKindsOf: 'Subject: x

Text')
		equals: #( #missingField #missingField ).
	self
		assert: (self read: 'Subject: x

Text') faults first detail
		equals: 'Date'.
	self
		assert: 'Subject: x
Subject: y

Text'
		hasFaults: #( #duplicateField )
]

{ #category : 'tests' }
EmailFaultTest >> testFieldsWithOneValue [

	self
		assert: 'Message-ID: <a@example.org> <b@example.org>

Text'
		hasFaults: #( #invalidIdentifier ).
	self
		assert: 'Sender: ana@example.org, bob@example.org

Text'
		hasFaults: #( #invalidAddress )
]

{ #category : 'tests' }
EmailFaultTest >> testHeaderFaults [

	self
		assert: 'no field

Text'
		hasFaults: #( #missingBlankLine ).
	self
		assert: 'To: ana@

Text'
		hasFaults: #( #invalidAddress ).
	self
		assert: 'Message-ID: nothing

Text'
		hasFaults: #( #invalidIdentifier ).
	self
		assert: 'Subject: =?utf-8?B?*?=

Text'
		hasFaults: #( #invalidEncodedWord ).
	self
		assert: 'Subject: =?x-none?Q?a?=

Text'
		hasFaults: #( #unknownCharset ).
	self
		assert: 'Content-Type: text

Text'
		hasFaults: #( #invalidContentType )
]

{ #category : 'tests' }
EmailFaultTest >> testInvalidDate [

	self
		assert: (self faultKindsOf: 'From: ana@example.org
Date: soon

Text')
		equals: #( #invalidDate )
]

{ #category : 'tests' }
EmailFaultTest >> testInvalidParts [
	"Of an address and an identifier."

	self
		assertCollection: (self faultKindsOf: 'From: ana@example..org
Date: Fri, 21 Nov 1997 09:55:06 -0600
Message-ID: <missing>

Text')
		hasSameElements: #( #invalidAddress #invalidIdentifier )
]

{ #category : 'tests' }
EmailFaultTest >> testInvalidTimeZone [
	"The time counts as UTC."

	#( '+0060' '-0099' '+2400' ) do: [ :zone |
			| message |
			message := self read: ('From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 {1}

Text' format: { zone }).
			self assert: (message faults collect: [ :each | each kind ] as: Array) equals: #( #invalidDate ).
			self assert: message date equals: (DateAndTime
					 year: 1997
					 month: 11
					 day: 21
					 hour: 9
					 minute: 55
					 second: 6
					 offset: 0 seconds) ]
]

{ #category : 'tests' }
EmailFaultTest >> testLineEnds [

	| kinds |
	kinds := (EmailMessage fromString:
		          'From: ana@example.org' , String crlf , 'Date: Fri, 21 Nov 1997 09:55:06 -0600' , String lf , String lf , 'x') faults
		         collect: [ :each | each kind ].
	self assert: kinds equals: #( #mixedLineEnds ).
	self
		assert: 'Subject: x

' , (String new: 999 withAll: $x)
		hasFaults: #( #longLine )
]

{ #category : 'tests' }
EmailFaultTest >> testMissingBlankLine [

	| message |
	message := self read: 'From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 -0600
Hello Bob,
how are you?
'.
	self assert: message text lines equals: #( 'Hello Bob,' 'how are you?' ).
	self assert: (message faults collect: [ :each | each kind ]) equals: #( #missingBlankLine )
]

{ #category : 'tests' }
EmailFaultTest >> testPlaceOfAFault [

	| fault message |
	message := self read: 'From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 -0600
Content-Type: multipart/mixed; boundary=b

--b
Content-Disposition: attachment; filename="x
Content-Transfer-Encoding: base64

SGk*
--b--
'.
	self assert: message faults size equals: 3.
	fault := message faults first.
	self assert: fault part identicalTo: message parts first.
	self assert: fault line equals: 6.
	self assert: (message asByteArray copyFrom: fault offset + 1 to: fault offset + 19) asString equals: 'Content-Disposition'
]

{ #category : 'tests' }
EmailFaultTest >> testSeveralAuthorsWithoutASender [
	"RFC 5322, 3.6.2."

	| message |
	message := self read: 'Date: Fri, 21 Nov 1997 09:55:06 -0600
From: ana@example.org, bob@example.org

Text'.
	self assert: (message faults collect: [ :each | each kind -> each detail ] as: Array) equals: { (#missingField -> 'Sender') }.
	self assertEmpty: (self read: 'Date: Fri, 21 Nov 1997 09:55:06 -0600
From: ana@example.org, bob@example.org
Sender: bob@example.org

Text') faults
]

{ #category : 'tests' }
EmailFaultTest >> testStructureFaults [

	self
		assert: 'Content-Type: multipart/mixed

Text'
		hasFaults: #( #missingBoundaryParameter ).
	self
		assert: 'Content-Type: multipart/mixed; boundary=b

Text'
		hasFaults: #( #boundaryNotFound ).
	self
		assert: 'Content-Type: multipart/mixed; boundary=b

--b

Text'
		hasFaults: #( #unclosedMultipart ).
	self
		assert: 'Content-Type: multipart/mixed; boundary=b
Content-Transfer-Encoding: base64

--b

Text
--b--
'
		hasFaults: #( #encodedStructure )
]

{ #category : 'tests' }
EmailFaultTest >> testUndecodableText [

	| message |
	message := EmailMessage fromBytes: 'From: ana@example.org
Date: Fri, 21 Nov 1997 09:55:06 -0600
Content-Type: text/plain; charset=utf-8

Caf' asByteArray , #[ 233 ].
	self assert: (message faults collect: [ :each | each kind ]) equals: #( #undecodableText ).
	self assert: (message text beginsWith: 'Caf')
]
