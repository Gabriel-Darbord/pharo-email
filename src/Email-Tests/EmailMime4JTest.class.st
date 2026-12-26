"
I read the test messages of Apache James Mime4J, and compare the structure and the contents with the files that Mime4J has beside them. The files are in `data/mime4j`.

My test methods are made from the files, one for each message:

```smalltalk
EmailMime4JTest generateTests
```

A message that is read in another way on purpose is in #exceptions, with the reason. Its test checks that the difference is still there.
"
Class {
	#name : 'EmailMime4JTest',
	#superclass : 'TestCase',
	#category : 'Email-Tests-Judges',
	#package : 'Email-Tests',
	#tag : 'Judges'
}

{ #category : 'generating' }
EmailMime4JTest class >> generateTests [
	"Write a test method for each message, and remove those that I wrote before."

	(self protocolNamed: self generatedProtocolName ifAbsent: [ nil ]) ifNotNil: [ :protocol |
		protocol methodSelectors do: [ :each | self removeSelector: each ] ].
	EmailTestFiles mime4jMessages do: [ :file | self compile: (self testSourceFor: file) classified: self generatedProtocolName ]
]

{ #category : 'generating' }
EmailMime4JTest class >> generatedProtocolName [

	^ 'tests - generated'
]

{ #category : 'private' }
EmailMime4JTest class >> testSourceFor: aFileReference [

	| path |
	path := '{1}/{2}' format: {
			        aFileReference parent basename.
			        aFileReference basenameWithoutExtension }.
	^ String streamContents: [ :stream |
			  stream << 'test'.
			  (path splitOn: [ :character | character isAlphaNumeric not ]) do: [ :word | stream << word capitalized ].
			  stream << '

	self checkMessage: ' << path printString ]
]

{ #category : 'running' }
EmailMime4JTest >> assertText: aString equals: anotherString of: aName [
	"Show only the place of the difference: a message can be long."

	| start |
	aString = anotherString ifTrue: [ ^ self assert: true ].
	start := (1 to: (aString size min: anotherString size))
		         detect: [ :index | (aString at: index) ~= (anotherString at: index) ]
		         ifNone: [ (aString size min: anotherString size) + 1 ].
	self assert: aName -> (self excerptOf: aString around: start) equals: aName -> (self excerptOf: anotherString around: start)
]

{ #category : 'running' }
EmailMime4JTest >> checkContent: aString equals: anotherString of: aName [

	(self lineEndExceptions includes: aName) ifTrue: [
			self deny: aString equals: anotherString.
			^ self assertText: (aString copyWithoutAll: String crlf) equals: (anotherString copyWithoutAll: String crlf) of: aName ].
	(self truncatedExceptions includes: aName) ifTrue: [
			self assert: (aString size - anotherString size between: 1 and: 2).
			^ self assertText: (aString first: anotherString size) equals: anotherString of: aName ].
	self assertText: aString equals: anotherString of: aName
]

{ #category : 'running' }
EmailMime4JTest >> checkContentOf: aPart number: aString for: aFileReference [
	"An empty content has no file."

	| isText file expected |
	isText := aPart contentType beginsWith: 'text/'.
	file := aFileReference parent / ('{1}_decoded_{2}.{3}' format: {
			         aFileReference basenameWithoutExtension.
			         aString.
			         (isText
				          ifTrue: [ 'txt' ]
				          ifFalse: [ 'bin' ]) }).
	expected := file exists
		            ifTrue: [ (EmailTestFiles bytesOf: file) asString ]
		            ifFalse: [ '' ].
	self checkContent: aPart content asString equals: expected of: file basename.
	^ '<{1}-body name="{2}"/>' format: {
			  (isText
				   ifTrue: [ 'text' ]
				   ifFalse: [ 'binary' ]).
			  file basename }
]

{ #category : 'running' }
EmailMime4JTest >> checkMessage: aName [
	"Compare the structure, then the contents, then the bytes written back."

	| file message structure expected |
	file := EmailTestFiles directory / 'data' / 'mime4j' / (aName , '.msg').
	message := self readMessage: file.
	self assertText: message asByteArray asString equals: (EmailTestFiles bytesOf: file) asString of: file basename.
	structure := EmailMime4JPrinter new print: message.
	expected := self expected: '.xml' of: file.
	(self structureExceptions includesKey: file basenameWithoutExtension , '.xml') ifTrue: [ ^ self deny: structure equals: expected ].
	self assertText: structure equals: expected of: file basename.
	self assertText: (self contentsOf: message for: file) equals: (self expected: '_decoded.xml' of: file) of: file basename
]

{ #category : 'running' }
EmailMime4JTest >> contentsOf: aMessage for: aFileReference [
	"Check each content, and answer the structure with the names of the files of the contents."

	^ EmailMime4JPrinter new
		  printContentsWith: [ :part :number | self checkContentOf: part number: number for: aFileReference ];
		  print: aMessage
]

{ #category : 'private' }
EmailMime4JTest >> excerptOf: aString around: anIndex [

	^ aString copyFrom: (anIndex - 40 max: 1) to: (anIndex + 40 min: aString size)
]

{ #category : 'running' }
EmailMime4JTest >> expected: aSuffix of: aFileReference [

	^ (EmailTestFiles bytesOf: aFileReference parent / (aFileReference basenameWithoutExtension , aSuffix)) asString
]

{ #category : 'accessing' }
EmailMime4JTest >> lineEndExceptions [
	"The files whose content has other line ends than ours. The contents are in quoted-printable, in messages whose lines end with LF. We keep LF, as Python does, and as the other encodings do. Mime4J gives CRLF."

	^ #( 'empty-preamble_decoded_1_1.txt' 'german-qp_decoded_1.txt' 'jt-0498_decoded_1_2_1.txt' 'mp-msg-rfc822_decoded_1_2_1.txt' )
]

{ #category : 'running' }
EmailMime4JTest >> readMessage: aFileReference [
	"The tests of Mime4J set an option for the messages with this name."

	| reader |
	reader := EmailReader new.
	(aFileReference basename beginsWith: 'malformedHeaderStartsBody') ifFalse: [ reader skipMalformedHeaderLines ].
	^ reader readSource: (EmailSource file: aFileReference)
]

{ #category : 'accessing' }
EmailMime4JTest >> structureExceptions [
	"The files whose structure is another one than ours, with the reason."

	| spaces |
	spaces := 'The boundary parameter ends with spaces. RFC 2046, 5.1.1 forbids that, and says that spaces after a boundary are padding.'.
	^ {
		  ('weird-boundary.xml' -> spaces).
		  ('very-long-boundary.xml' -> spaces).
		  ('very-very-long-boundary.xml' -> spaces) } asDictionary
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgs20020612Doublebound [

	self checkMessage: 'mimetools-testmsgs/2002_06_12_doublebound'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsAk0696 [

	self checkMessage: 'mimetools-testmsgs/ak-0696'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsAttachmentFilenameEncodingLatin1 [

	self checkMessage: 'mimetools-testmsgs/attachment-filename-encoding-Latin1'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsAttachmentFilenameEncodingUTF8 [

	self checkMessage: 'mimetools-testmsgs/attachment-filename-encoding-UTF8'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsBadbound [

	self checkMessage: 'mimetools-testmsgs/badbound'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsBadfile [

	self checkMessage: 'mimetools-testmsgs/badfile'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsBluedotPostcard [

	self checkMessage: 'mimetools-testmsgs/bluedot-postcard'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsBluedotSimple [

	self checkMessage: 'mimetools-testmsgs/bluedot-simple'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsDoubleBound [

	self checkMessage: 'mimetools-testmsgs/double-bound'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsDoubleSemicolon [

	self checkMessage: 'mimetools-testmsgs/double-semicolon'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsDoubleSemicolon2 [

	self checkMessage: 'mimetools-testmsgs/double-semicolon2'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsDupNames [

	self checkMessage: 'mimetools-testmsgs/dup-names'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsEmptyPreamble [

	self checkMessage: 'mimetools-testmsgs/empty-preamble'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsFrag [

	self checkMessage: 'mimetools-testmsgs/frag'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsGerman [

	self checkMessage: 'mimetools-testmsgs/german'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsGermanQp [

	self checkMessage: 'mimetools-testmsgs/german-qp'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsHdrFakeout [

	self checkMessage: 'mimetools-testmsgs/hdr-fakeout'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsInfinite [

	self checkMessage: 'mimetools-testmsgs/infinite'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsIntl [

	self checkMessage: 'mimetools-testmsgs/intl'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsJt0498 [

	self checkMessage: 'mimetools-testmsgs/jt-0498'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsLennie [

	self checkMessage: 'mimetools-testmsgs/lennie'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMpMsgRfc822 [

	self checkMessage: 'mimetools-testmsgs/mp-msg-rfc822'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMulti2evil [

	self checkMessage: 'mimetools-testmsgs/multi-2evil'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMulti2gifs [

	self checkMessage: 'mimetools-testmsgs/multi-2gifs'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMulti2gifsBase64 [

	self checkMessage: 'mimetools-testmsgs/multi-2gifs-base64'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiBad [

	self checkMessage: 'mimetools-testmsgs/multi-bad'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiBadnames [

	self checkMessage: 'mimetools-testmsgs/multi-badnames'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiClen [

	self checkMessage: 'mimetools-testmsgs/multi-clen'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiDigest [

	self checkMessage: 'mimetools-testmsgs/multi-digest'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiFrag [

	self checkMessage: 'mimetools-testmsgs/multi-frag'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiIgor [

	self checkMessage: 'mimetools-testmsgs/multi-igor'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiIgor2 [

	self checkMessage: 'mimetools-testmsgs/multi-igor2'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiNested [

	self checkMessage: 'mimetools-testmsgs/multi-nested'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiNested2 [

	self checkMessage: 'mimetools-testmsgs/multi-nested2'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiNested3 [

	self checkMessage: 'mimetools-testmsgs/multi-nested3'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiSimple [

	self checkMessage: 'mimetools-testmsgs/multi-simple'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsMultiWeirdspace [

	self checkMessage: 'mimetools-testmsgs/multi-weirdspace'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsNotMime [

	self checkMessage: 'mimetools-testmsgs/not-mime'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsReFwd [

	self checkMessage: 'mimetools-testmsgs/re-fwd'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsRussian [

	self checkMessage: 'mimetools-testmsgs/russian'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsSigUu [

	self checkMessage: 'mimetools-testmsgs/sig-uu'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsSimple [

	self checkMessage: 'mimetools-testmsgs/simple'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsTicket60931 [

	self checkMessage: 'mimetools-testmsgs/ticket-60931'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsTwopart [

	self checkMessage: 'mimetools-testmsgs/twopart'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsUuJunk [

	self checkMessage: 'mimetools-testmsgs/uu-junk'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsUuJunkTarget [

	self checkMessage: 'mimetools-testmsgs/uu-junk-target'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsUuZeegee [

	self checkMessage: 'mimetools-testmsgs/uu-zeegee'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testMimetoolsTestmsgsXGzip64 [

	self checkMessage: 'mimetools-testmsgs/x-gzip64'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBadNewlinesMultipleParts [

	self checkMessage: 'testmsgs/bad-newlines-multiple-parts'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBadNewlinesMultiplePartsBase64 [

	self checkMessage: 'testmsgs/bad-newlines-multiple-parts-base64'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBase64EncodedText [

	self checkMessage: 'testmsgs/base64-encoded-text'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBase64encodedRfc822message [

	self checkMessage: 'testmsgs/base64encoded-rfc822message'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBase64encodedRfc822messageNested [

	self checkMessage: 'testmsgs/base64encoded-rfc822message-nested'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBasicPlain [

	self checkMessage: 'testmsgs/basic-plain'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBasicPlainVeryLongLines [

	self checkMessage: 'testmsgs/basic-plain-very-long-lines'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBasicPlainWithBadHeaderSeparator [

	self checkMessage: 'testmsgs/basic-plain-with-bad-header-separator'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsBoundaryNameClash [

	self checkMessage: 'testmsgs/boundary-name-clash'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsEndingBoundaries [

	self checkMessage: 'testmsgs/ending-boundaries'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsExample [

	self checkMessage: 'testmsgs/example'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsIntermediateBoundaries [

	self checkMessage: 'testmsgs/intermediate-boundaries'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMalformedHeaderNocrlfcrlf [

	self checkMessage: 'testmsgs/malformedHeader-nocrlfcrlf'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMalformedHeaderNoheader [

	self checkMessage: 'testmsgs/malformedHeader-noheader'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMalformedHeaderStartsBodyNocrlfcrlf [

	self checkMessage: 'testmsgs/malformedHeaderStartsBody-nocrlfcrlf'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMalformedHeaderStartsBodyNoheader [

	self checkMessage: 'testmsgs/malformedHeaderStartsBody-noheader'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMisplacedBoundary [

	self checkMessage: 'testmsgs/misplaced-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMissingBoundary [

	self checkMessage: 'testmsgs/missing-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMissingInnerBoundary [

	self checkMessage: 'testmsgs/missing-inner-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMissingInnerStartBoundary [

	self checkMessage: 'testmsgs/missing-inner-start-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMultipartdigestnestedemptyparts [

	self checkMessage: 'testmsgs/multipartdigestnestedemptyparts'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMultipartemptypart [

	self checkMessage: 'testmsgs/multipartemptypart'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMultipartnestedemptyparts [

	self checkMessage: 'testmsgs/multipartnestedemptyparts'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMultipartnestedemptypartsnorfc822 [

	self checkMessage: 'testmsgs/multipartnestedemptypartsnorfc822'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsMultipartnopart [

	self checkMessage: 'testmsgs/multipartnopart'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsObsolete [

	self checkMessage: 'testmsgs/obsolete'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsQpBody [

	self checkMessage: 'testmsgs/qp-body'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsRussianHeaders [

	self checkMessage: 'testmsgs/russian-headers'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsSimpleAttachment [

	self checkMessage: 'testmsgs/simple-attachment'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsVeryLongBoundary [

	self checkMessage: 'testmsgs/very-long-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsVeryVeryLongBoundary [

	self checkMessage: 'testmsgs/very-very-long-boundary'
]

{ #category : 'tests - generated' }
EmailMime4JTest >> testTestmsgsWeirdBoundary [

	self checkMessage: 'testmsgs/weird-boundary'
]

{ #category : 'accessing' }
EmailMime4JTest >> truncatedExceptions [
	"The files whose content is up to 2 bytes shorter than ours. The base64 stops before the end of a group of 4 characters. The 2 or 3 characters that are there give 1 or 2 bytes. Mime4J drops them."

	^ #( 'frag_decoded_1_2_1_2_1_2_1_2.bin' 'multi-frag_decoded_1_3_2.bin' )
]
