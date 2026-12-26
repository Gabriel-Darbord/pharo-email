"
I load the packages of this project.

- `Core`: messages, read and written, with the group `Core` of pharo-encoding for the old encodings;
- `Network`: Core, and the way to and from `MailMessage` and the mail client of Pharo;
- `Inspector`: Core, and the pages of the inspector;
- `DKIM`: Core, and the signatures of messages;
- `Checks`: DKIM, and the comparison with the package `email` of Python;
- `Tests`: all of it, and the tests;
- `default`: Core, Network and Inspector.

No package adds a method to a class of Pharo.

```smalltalk
Metacello new
	baseline: 'Email';
	repository: 'github://Gabriel-Darbord/pharo-email:main/src';
	load: #( 'default' 'DKIM' )
```

"
Class {
	#name : 'BaselineOfEmail',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfEmail',
	#package : 'BaselineOfEmail'
}

{ #category : 'baselines' }
BaselineOfEmail >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec baseline: 'Encoding' with: [
					spec
						repository: 'github://Gabriel-Darbord/pharo-encoding:c865e95d305d40e60ca630f0fecda83e6856d8a4/src';
						loads: #( 'Core' ) ].
			spec
				package: 'Email' with: [ spec requires: #( 'Encoding' ) ];
				package: 'Email-Network' with: [ spec requires: #( 'Email' ) ];
				package: 'Email-Inspector' with: [ spec requires: #( 'Email' ) ];
				package: 'Email-DKIM' with: [ spec requires: #( 'Email' ) ];
				package: 'Email-Checks' with: [ spec requires: #( 'Email-DKIM' ) ];
				package: 'Email-Tests'
				with: [ spec requires: #( 'Email-Network' 'Email-Inspector' 'Email-DKIM' 'Email-Checks' ) ].
			spec
				group: 'Core' with: #( 'Email' );
				group: 'Network' with: #( 'Email-Network' );
				group: 'Inspector' with: #( 'Email-Inspector' );
				group: 'DKIM' with: #( 'Email-DKIM' );
				group: 'Checks' with: #( 'Email-Checks' );
				group: 'Tests' with: #( 'Email-Tests' );
				group: 'default' with: #( 'Core' 'Network' 'Inspector' ) ]
]
