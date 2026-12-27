"
I read a date as RFC 5322, 3.3 and 4.3 have it, and answer a DateAndTime, or nil.

```smalltalk
EmailDateParser parse: 'Fri, 21 Nov 97 09:55:06 EST'. ""1997-11-21T09:55:06-05:00""
```

I look at what each word is and not at its place, so I also read `Fri Nov 21 09:55:06 1997`. A year of two digits is from 1950 to 2049. A zone that nobody knows counts as UTC. The block of #parse:onFault: is told when the date is not as the RFC has it, also when I can read it: another form, a wrong day of the week, a year before 1900.
"
Class {
	#name : 'EmailDateParser',
	#superclass : 'EmailHeaderScanner',
	#instVars : [
		'day',
		'month',
		'year',
		'time',
		'offset',
		'weekday',
		'shape'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'converting' }
EmailDateParser class >> textOf: aDateAndTime [
	"The date as it is written in a header: RFC 5322, 3.3. The names are the English ones. An offset has whole minutes there, and a year has 4 digits and is from 1900 on."

	| minutes date twoDigits |
	minutes := aDateAndTime offset asSeconds rounded // 60.
	date := aDateAndTime offset: minutes minutes.
	(date year between: 1900 and: 9999) ifFalse: [
		EmailInvalidValue signal: 'This cannot be the date of a message: ' , aDateAndTime printString ].
	twoDigits := [ :number | number printPaddedWith: $0 to: 2 ].
	^ String streamContents: [ :stream |
			  stream << (#( 'Sun' 'Mon' 'Tue' 'Wed' 'Thu' 'Fri' 'Sat' ) at: date dayOfWeek) << ', ' << (twoDigits value: date dayOfMonth)
			  << ' ' << (#( 'Jan' 'Feb' 'Mar' 'Apr' 'May' 'Jun' 'Jul' 'Aug' 'Sep' 'Oct' 'Nov' 'Dec' ) at: date month) << ' '
			  << date year printString << ' ' << (twoDigits value: date hour) << ':' << (twoDigits value: date minute) << ':'
			  << (twoDigits value: date second) << (minutes < 0
				   ifTrue: [ ' -' ]
				   ifFalse: [ ' +' ]) << (twoDigits value: minutes abs // 60) << (twoDigits value: minutes abs \\ 60) ]
]

{ #category : 'private' }
EmailDateParser >> afternoonOf: anArray [

	^ anArray first < 12
		  ifTrue: [ { (anArray first + 12) } , anArray allButFirst ]
		  ifFalse: [ anArray ]
]

{ #category : 'accessing' }
EmailDateParser >> faultKind [

	^ #invalidDate
]

{ #category : 'testing' }
EmailDateParser >> hasRightShape [
	"Whether the words were those of RFC 5322, 3.3 and 4.3, in their order. `shape` has one letter for each: the weekday, a comma, the day, the month, the year, the time, and an offset or the name of a zone."

	^ #( 'w,dmyto' 'w,dmytz' 'dmyto' 'dmytz' ) includes: shape contents
]

{ #category : 'testing' }
EmailDateParser >> hasRightWeekday [

	^ weekday isNil or: [ weekday = (Date year: year month: month day: day) dayOfWeek ]
]

{ #category : 'initialization' }
EmailDateParser >> initialize [

	super initialize.
	shape := WriteStream on: String new
]

{ #category : 'testing' }
EmailDateParser >> isOffset: aNumber [

	^ aNumber // 100 < 24 and: [ aNumber \\ 100 < 60 ]
]

{ #category : 'accessing' }
EmailDateParser >> months [

	^ #( 'jan' 'feb' 'mar' 'apr' 'may' 'jun' 'jul' 'aug' 'sep' 'oct' 'nov' 'dec' )
]

{ #category : 'private' }
EmailDateParser >> newDate [
	"Nil without a day, a month and a year, and for a day that the month does not have."

	| numbers |
	(day isNil or: [ month isNil or: [ year isNil ] ]) ifTrue: [ ^ nil ].
	(year > 0 and: [ day between: 1 and: (Month daysInMonth: month forYear: year) ]) ifFalse: [ ^ nil ].
	numbers := time ifNil: [ #( 0 0 0 ) ].
	^ (DateAndTime
		   year: year
		   month: month
		   day: day
		   hour: numbers first
		   minute: numbers second
		   second: 0
		   offset: (offset ifNil: [ 0 ]) minutes) + numbers third seconds
]

{ #category : 'private' }
EmailDateParser >> note: aCharacter if: aBoolean [
	"Remember what the word is, or that it is wrong."

	shape nextPut: (aBoolean
			 ifTrue: [ aCharacter ]
			 ifFalse: [ $? ])
]

{ #category : 'parsing' }
EmailDateParser >> parse [

	| date |
	[
		self skipSeparators.
		self atEnd ] whileFalse: [ self readWord ].
	date := self newDate.
	(date isNotNil and: [ self hasRightShape and: [ self hasRightWeekday ] ]) ifFalse: [ self fault ].
	^ date
]

{ #category : 'reading' }
EmailDateParser >> readOffset [
	"The offset is +hhmm, in minutes. It is better than the name of a zone before it. Some old programs write +hmm. An offset that no zone can have tells nothing."

	| isNegative text digits number |
	isNegative := self next = $-.
	text := self readUpToAny: self wordDelimiters.
	digits := text copyWithout: $:.
	(time isNotNil and: [ (digits size between: 3 and: 4) and: [ digits isAllDigits ] ]) ifFalse: [ ^ self note: $o if: false ].
	number := digits asInteger.
	self note: $o if: (text size = 4 and: [ self isOffset: number ]).
	(self isOffset: number) ifFalse: [ ^ offset := nil ].
	offset := number // 100 * 60 + (number \\ 100).
	isNegative ifTrue: [ offset := offset negated ]
]

{ #category : 'private' }
EmailDateParser >> readRestOfTime: aString [
	"There can be white space and comments around the colons: RFC 5322, 4.3. A time is short."

	| word |
	word := aString.
	[
		self skipComments.
		self atEnd not and: [ word size < 9 and: [ word last = $: or: [ self peek = $: ] ] ] ] whileTrue: [
			| more |
			more := self readUpToAny: self wordDelimiters.
			more isEmpty ifTrue: [ ^ word ].
			word := word , more ].
	^ word
]

{ #category : 'reading' }
EmailDateParser >> readWord [

	| word |
	(self peek = $+ or: [ self peek = $- ]) ifTrue: [ ^ self readOffset ].
	word := self readUpToAny: self wordDelimiters.
	word isEmpty ifTrue: [
			self note: $? if: false.
			^ self skip ].
	word first isDigit ifFalse: [ ^ self useName: word asLowercase ].
	word := self readRestOfTime: word.
	(word includes: $:)
		ifTrue: [ self useTime: (word splitOn: $:) ]
		ifFalse: [ self useNumber: word ]
]

{ #category : 'reading' }
EmailDateParser >> skipSeparators [
	"Some programs write 21-Nov-1997."

	[
		self skipComments.
		self peek = $, or: [ self peek = $- and: [ day isNil or: [ year isNil ] ] ] ] whileTrue: [ shape nextPut: self next ]
]

{ #category : 'private' }
EmailDateParser >> timeFrom: aCollection [
	"Hours, minutes and seconds, or nil. A second can have the number 60."

	| numbers |
	(aCollection size between: 2 and: 3) ifFalse: [ ^ nil ].
	(aCollection allSatisfy: [ :each | (each size between: 1 and: 2) and: [ each isAllDigits ] ]) ifFalse: [ ^ nil ].
	numbers := aCollection collect: [ :each | each asInteger ] as: Array.
	numbers size = 2 ifTrue: [ numbers := numbers copyWith: 0 ].
	^ (numbers first < 24 and: [ numbers second < 60 and: [ numbers third <= 60 ] ]) ifTrue: [ numbers ]
]

{ #category : 'reading' }
EmailDateParser >> useName: aString [
	"The name of a day of the week, the one of a month, or the one of a zone after the time. The day of the week only tells whether the date is right."

	| start index |
	start := aString first: (3 min: aString size).
	time ifNotNil: [ (month isNil and: [ self months includes: start ]) ifFalse: [ ^ self useZone: aString ] ].
	index := self months indexOf: start.
	(index > 0 and: [ month isNil ]) ifTrue: [
			self note: $m if: aString size = 3.
			^ month := index ].
	index := self weekdays indexOf: start.
	self note: $w if: (index > 0 and: [ aString size = 3 ]).
	index > 0 ifTrue: [ weekday := index ]
]

{ #category : 'reading' }
EmailDateParser >> useNumber: aString [
	"The first short number is the day. A year of 2 or 3 digits is from an old program: RFC 5322, 4.3. A year of 4 digits is from 1900 on."

	| number |
	(aString size <= 4 and: [ aString isAllDigits ]) ifFalse: [ ^ self note: $? if: false ].
	number := aString asInteger.
	(day isNil and: [ aString size < 3 ]) ifTrue: [
			self note: $d if: true.
			^ day := number ].
	self note: $y if: (year isNil and: [ aString size > 1 and: [ aString size < 4 or: [ number >= 1900 ] ] ]).
	year ifNotNil: [ ^ self ].
	aString size = 4 ifTrue: [ ^ year := number ].
	year := number + ((number < 50 and: [ aString size < 3 ])
		         ifTrue: [ 2000 ]
		         ifFalse: [ 1900 ])
]

{ #category : 'reading' }
EmailDateParser >> useTime: aCollection [
	"The first time counts."

	| numbers |
	numbers := self timeFrom: aCollection.
	self note: $t if: (time isNil and: [ numbers isNotNil and: [ aCollection allSatisfy: [ :each | each size = 2 ] ] ]).
	time ifNil: [ time := numbers ]
]

{ #category : 'reading' }
EmailDateParser >> useZone: aString [
	"The name of a zone, or half of the day in an old program. One letter was the zone of an army, and counts as UTC."

	self note: $z if: ((self zones includesKey: aString) or: [
			 aString size = 1 and: [ (aString first between: $a and: $z) and: [ aString first ~= $j ] ] ]).
	aString = 'pm' ifTrue: [ ^ time := self afternoonOf: time ].
	offset ifNil: [ offset := self zones at: aString ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
EmailDateParser >> weekdays [

	^ #( 'sun' 'mon' 'tue' 'wed' 'thu' 'fri' 'sat' )
]

{ #category : 'accessing' }
EmailDateParser >> wordDelimiters [

	^ String streamContents: [ :stream |
			  stream << ' (,+-'.
			  stream
				  tab;
				  cr;
				  lf ]
]

{ #category : 'accessing' }
EmailDateParser >> zones [
	"The names in RFC 5322, 4.3, with their hours."

	^ {
		  ('ut' -> 0).
		  ('utc' -> 0).
		  ('gmt' -> 0).
		  ('z' -> 0).
		  ('est' -> -5).
		  ('edt' -> -4).
		  ('cst' -> -6).
		  ('cdt' -> -5).
		  ('mst' -> -7).
		  ('mdt' -> -6).
		  ('pst' -> -8).
		  ('pdt' -> -7) } collect: [ :each | each key -> (each value * 60) ] as: Dictionary
]
