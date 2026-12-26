"
I do the part of Pharo in the comparisons with Python, where a program and not a person starts them: the checks on GitHub do so. The variable of the environment `EMAIL_COMPARISON` names the directory that `scripts/compare.py write` and `scripts/compare-signatures.py write` have filled. Without it, my tests are skipped.

I only write the files. The step `check` of the two scripts compares them. `docs/testing.md` tells more.
"
Class {
	#name : 'EmailComparisonTest',
	#superclass : 'TestCase',
	#category : 'Email-Tests-Judges',
	#package : 'Email-Tests',
	#tag : 'Judges'
}

{ #category : 'support' }
EmailComparisonTest >> comparison [

	^ EmailComparison new root: EmailTestFiles directory
]

{ #category : 'accessing' }
EmailComparisonTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'support' }
EmailComparisonTest >> directory [
	"What the scripts of Python share with us, or nil."

	^ OSEnvironment current at: 'EMAIL_COMPARISON' ifPresent: [ :path | path asFileReference ] ifAbsent: [ nil ]
]

{ #category : 'support' }
EmailComparisonTest >> messagesIn: aName [

	^ (self directory / aName) contents lines size
]

{ #category : 'tests' }
EmailComparisonTest >> testCompareMessages [

	self directory ifNil: [ ^ self skip: 'EMAIL_COMPARISON names no directory' ].
	self comparison run: self directory.
	self assert: (self messagesIn: 'pharo-written.jsonl') equals: 5000
]

{ #category : 'tests' }
EmailComparisonTest >> testCompareSignatures [

	self directory ifNil: [ ^ self skip: 'EMAIL_COMPARISON names no directory' ].
	self comparison runSignatures: self directory.
	self assert: (self messagesIn: 'pharo-checked.jsonl') equals: (self messagesIn: 'python-signed.jsonl')
]
