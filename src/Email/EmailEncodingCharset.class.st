"
I am a charset that the project Encoding has. As in a browser, `iso-8859-1` is read as windows-1252, which has the same letters and more signs.
"
Class {
	#name : 'EmailEncodingCharset',
	#superclass : 'EmailCharset',
	#instVars : [
		'encoding'
	],
	#category : 'Email-Contents',
	#package : 'Email',
	#tag : 'Contents'
}

{ #category : 'converting' }
EmailEncodingCharset >> decode: aByteArray ifInvalid: aBlock [

	^ self decode: aByteArray with: encoding ifInvalid: aBlock
]

{ #category : 'accessing' }
EmailEncodingCharset >> encoding: aTextEncoding [

	encoding := aTextEncoding
]
