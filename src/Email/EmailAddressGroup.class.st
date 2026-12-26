"
I am a group of addresses with a name, such as `Friends: ana@example.org, bob@example.org;`. A group can be empty: `undisclosed-recipients:;`.

```smalltalk
| group |
group := (EmailField name: 'To' text: 'Friends: ana@example.org, bob@example.org;') addressEntries first.
group name. ""'Friends'""
group addresses size. ""2""
```
"
Class {
	#name : 'EmailAddressGroup',
	#superclass : 'Object',
	#instVars : [
		'name',
		'addresses'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'instance creation' }
EmailAddressGroup class >> name: aString addresses: aCollection [

	^ self new setName: aString addresses: aCollection
]

{ #category : 'accessing' }
EmailAddressGroup >> addresses [

	^ addresses
]

{ #category : 'accessing' }
EmailAddressGroup >> name [

	^ name
]

{ #category : 'printing' }
EmailAddressGroup >> printOn: aStream [

	super printOn: aStream.
	(aStream << ' (' << name << ', ') print: addresses size; << ' addresses)'
]

{ #category : 'initialization' }
EmailAddressGroup >> setName: aString addresses: aCollection [

	name := aString.
	addresses := aCollection
]

{ #category : 'writing' }
EmailAddressGroup >> writeWith: aFieldWriter suffix: aString [

	aFieldWriter writeName: (name ifEmpty: [ 'Group' ]) suffix: ':'.
	addresses allButLastDo: [ :each | each writeWith: aFieldWriter suffix: ',' ].
	addresses ifNotEmpty: [ addresses last writeWith: aFieldWriter suffix: '' ].
	aFieldWriter putWord: ';' , aString
]
