"
I am signaled when a program writes something that no correct message can have: a name of a field with a space, or an address without a domain. Reading a message never signals me.

```smalltalk
[ EmailMessage new header at: 'To' put: 'nobody' ]
	on: EmailInvalidValue
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'EmailInvalidValue',
	#superclass : 'Error',
	#category : 'Email-Writing',
	#package : 'Email',
	#tag : 'Writing'
}
