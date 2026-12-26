"
I am the mail client of Pharo without a connection. I keep the lines that a server would get, so that the tests can check them.

```smalltalk
| client |
client := EmailRecordingClient new.
client recipient: 'ana@example.org'.
client lines first. ""'RCPT TO: <ana@example.org>'""
```
"
Class {
	#name : 'EmailRecordingClient',
	#superclass : 'SMTPClient',
	#instVars : [
		'lines'
	],
	#category : 'Email-Tests-Support',
	#package : 'Email-Tests',
	#tag : 'Support'
}

{ #category : 'private - protocol' }
EmailRecordingClient >> checkResponse [
	"Each command succeeds."

	
]

{ #category : 'initialization' }
EmailRecordingClient >> initialize [

	super initialize.
	lines := OrderedCollection new
]

{ #category : 'accessing' }
EmailRecordingClient >> lines [

	^ lines
]

{ #category : 'private - protocol' }
EmailRecordingClient >> sendCommand: aString [

	lines add: aString
]
