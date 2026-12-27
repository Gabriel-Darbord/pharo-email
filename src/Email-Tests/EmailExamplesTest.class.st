"
I run the examples of the class comments, of the README and of the pages in `docs`. An example is a block of code marked `smalltalk`. A line that ends with a comment, after its full stop, says what the expression prints:

    3 + 4. ""7""

A block that has no such line is not run, but it must compile.
"
Class {
	#name : 'EmailExamplesTest',
	#superclass : 'TestCase',
	#category : 'Email-Tests-Tests',
	#package : 'Email-Tests',
	#tag : 'Tests'
}

{ #category : 'running' }
EmailExamplesTest >> examplesIn: aString [
	"The lines of each block marked as smalltalk."

	| blocks lines |
	blocks := OrderedCollection new.
	aString lines do: [ :line |
			lines ifNil: [ line = '```smalltalk' ifTrue: [ lines := OrderedCollection new ] ] ifNotNil: [
					line = '```'
						ifFalse: [ lines add: line ]
						ifTrue: [
								blocks add: lines.
								lines := nil ] ] ].
	^ blocks
]

{ #category : 'running' }
EmailExamplesTest >> resultIn: aLine [
	"What is between the quotes at the end of the line, or nil."

	| start |
	(aLine endsWith: '"') ifFalse: [ ^ nil ].
	start := aLine findString: '. "'.
	^ start = 0
		  ifTrue: [ nil ]
		  ifFalse: [ aLine copyFrom: start + 3 to: aLine size - 1 ]
]

{ #category : 'running' }
EmailExamplesTest >> runExample: lines from: aSource [
	"Each result is that of all the lines before it, as a reader would run them. Answer how many results were checked."

	| count code |
	count := 0.
	code := WriteStream on: String new.
	lines do: [ :line |
			code
				nextPutAll: line;
				cr.
			(self resultIn: line) ifNotNil: [ :result |
					count := count + 1.
					self assert: aSource -> line -> (self class compiler evaluate: code contents) printString equals: aSource -> line -> result ] ].
	self class compiler compile: 'example' , String cr , code contents.
	^ count
]

{ #category : 'running' }
EmailExamplesTest >> runExamplesIn: aString from: aSource [
	"Answer how many results were checked."

	^ (self examplesIn: aString) inject: 0 into: [ :count :lines | count + (self runExample: lines from: aSource) ]
]

{ #category : 'running' }
EmailExamplesTest >> testClassComments [

	| packages count |
	packages := self packageOrganizer packages select: [ :each | each name = 'Email' or: [ each name beginsWith: 'Email-' ] ].
	count := packages inject: 0 into: [ :sum :package |
		         package definedClasses
			         inject: sum
			         into: [ :subsum :class | subsum + (self runExamplesIn: class comment from: class name) ] ].
	self assert: count > 50
]

{ #category : 'running' }
EmailExamplesTest >> testReadmeAndPages [

	| root count |
	root := EmailTestFiles directory.
	count := { (root / 'README.md') } , (root / 'docs') files
		         inject: 0
		         into: [ :sum :file | sum + (self runExamplesIn: file contents from: file basename) ].
	self assert: count > 20
]
