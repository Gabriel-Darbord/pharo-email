"
I do the part of Pharo in the comparison with the package `email` of Python. `scripts/compare.py` does the rest, and `docs/testing.md` tells how to run both.

```smalltalk
EmailComparison new
	root: 'pharo-email' asFileReference;
	run: 'comparison' asFileReference
```

I write, for Python: what I read in the messages that Python wrote, what I read in the test messages of `data/`, and random messages of my own. #root: is the root of this repository. Without it, it is the current directory.

I do a smaller part of it again with each EmailPlantedFault. Python must find a difference there.
"
Class {
	#name : 'EmailComparison',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'root',
		'seed',
		'count'
	],
	#category : 'Email-Checks',
	#package : 'Email-Checks'
}

{ #category : 'private' }
EmailComparison >> checkSignatureIn: aLine with: aPublicKey on: aStream [

	| problems |
	problems := #( 'signed' 'changed' ) collect: [ :each |
		            ((EmailMessage fromBytes: (aLine at: each) base64Decoded) signatures collect: [ :signature | signature problemWith: aPublicKey ]) first ].
	self
		line: {
				('name' -> (aLine at: 'name')).
				('signed' -> problems first).
				('changed' -> problems second) }
		on: aStream
]

{ #category : 'private' }
EmailComparison >> compareIn: aDirectory count: aNumber [

	self write: aDirectory / 'pharo-read.jsonl' with: [ :stream |
		self readPython: aNumber on: stream.
		self readFilesOn: stream ].
	self write: aDirectory / 'pharo-written.jsonl' with: [ :stream | self writeMessages: aNumber on: stream ]
]

{ #category : 'accessing' }
EmailComparison >> count: anInteger [
	"How many messages I write."

	count := anInteger
]

{ #category : 'initialization' }
EmailComparison >> initialize [

	super initialize.
	root := FileSystem workingDirectory.
	seed := 112.
	count := 5000
]

{ #category : 'private' }
EmailComparison >> line: aCollection on: aStream [
	"One JSON object for each line."

	aStream
		nextPutAll: (STONJSON toString: aCollection asDictionary);
		nextPut: Character lf
]

{ #category : 'private' }
EmailComparison >> linesOf: aFileReference do: aBlock [

	aFileReference readStreamDo: [ :lines | [ lines atEnd ] whileFalse: [ aBlock value: (STONJSON fromString: lines nextLine) ] ]
]

{ #category : 'private' }
EmailComparison >> read: aByteArray named: aString on: aStream [

	| message |
	message := EmailMessage fromBytes: aByteArray.
	self
		line: {
				('name' -> aString).
				('found' -> (EmailDescriber new describe: message)).
				('faults' -> (message faults collect: [ :each | each kind asString ] as: Array)).
				('same' -> (message asByteArray = aByteArray)) }
		on: aStream
]

{ #category : 'private' }
EmailComparison >> readFilesOn: aStream [

	((root / 'data' / 'mime4j') allFiles select: [ :each | each extension = 'msg' ])
	, ((root / 'data' / 'cpython') files select: [ :each | each extension = 'txt' ]) do: [ :each |
		self
			read: (each binaryReadStreamDo: [ :stream | stream upToEnd ])
			named: ('/' join: {
						 each parent basename.
						 each basename })
			on: aStream ]
]

{ #category : 'private' }
EmailComparison >> readPython: aNumber on: aStream [

	(directory / 'python-written.jsonl') readStreamDo: [ :lines |
		| index |
		index := 0.
		[ lines atEnd or: [ index = aNumber ] ] whileFalse: [
			| line |
			index := index + 1.
			line := STONJSON fromString: lines nextLine.
			self read: (line at: 'message') base64Decoded named: (line at: 'name') on: aStream ] ]
]

{ #category : 'accessing' }
EmailComparison >> root: aFileReference [
	"The root of this repository, which has the directory `data`."

	root := aFileReference
]

{ #category : 'running' }
EmailComparison >> run: aDirectory [
	"Read what `compare.py write` left in the directory, and leave there what `compare.py check` reads."

	directory := aDirectory.
	self compareIn: directory count: count.
	EmailPlantedFault all do: [ :each |
		each during: [ self compareIn: (directory / each name) ensureCreateDirectory count: (count min: 300) ] ]
]

{ #category : 'running' }
EmailComparison >> runSignatures: aDirectory [
	"The same for signatures, with `scripts/compare-signatures.py`. The messages that Python signed are there; I check each one, and each one with a changed byte. I also sign the same messages for Python. The keys come from the tests of dkimpy: they sign for the domain example.com."

	| data publicKey privateKey |
	directory := aDirectory.
	data := root / 'data' / 'dkimpy'.
	publicKey := EmailPublicKey fromRecord: (data / 'test.txt') contents.
	privateKey := EmailPrivateKey fromPem: (data / 'test.private') contents.
	self write: aDirectory / 'pharo-checked.jsonl' with: [ :checked |
		self write: aDirectory / 'pharo-signed.jsonl' with: [ :signed |
			self linesOf: aDirectory / 'python-signed.jsonl' do: [ :line |
				self checkSignatureIn: line with: publicKey on: checked.
				self sign: line with: privateKey on: signed ] ] ]
]

{ #category : 'accessing' }
EmailComparison >> seed: anInteger [
	"Which random messages I write."

	seed := anInteger
]

{ #category : 'private' }
EmailComparison >> sign: aLine with: aPrivateKey on: aStream [
	"In the canonical forms that Python used for the same message."

	| message |
	message := EmailMessage fromBytes: (aLine at: 'message') base64Decoded.
	(EmailSigner domain: 'example.com' selector: 'test' key: aPrivateKey)
		headerForm: (aLine at: 'headerForm');
		bodyForm: (aLine at: 'bodyForm');
		sign: message.
	self
		line: {
				('name' -> (aLine at: 'name')).
				('message' -> message asByteArray base64Encoded) }
		on: aStream
]

{ #category : 'private' }
EmailComparison >> write: aFileReference with: aBlock [

	aFileReference ensureDelete.
	aFileReference writeStreamDo: aBlock
]

{ #category : 'private' }
EmailComparison >> writeMessages: aNumber on: aStream [

	| writer |
	writer := EmailRandomWriter seed: seed.
	1 to: aNumber do: [ :index |
		| pair |
		pair := writer next.
		self
			line: {
					('name' -> ('pharo ' , index printString)).
					('message' -> pair key asByteArray base64Encoded).
					('found' -> pair value) }
			on: aStream ]
]
