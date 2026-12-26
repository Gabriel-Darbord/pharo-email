"
I read a date as RFC 5322, 3.3 and 4.3 have it, and answer a DateAndTime, or nil.

```smalltalk
EmailDateParser parse: 'Fri, 21 Nov 97 09:55:06 EST'. ""1997-11-21T09:55:06-05:00""
```

I look at what each word is and not at its place, so I also read `Fri Nov 21 09:55:06 1997`. A year of two digits is from 1950 to 2049. A zone that nobody knows counts as UTC.
"
Class {
	#name : 'EmailDateParser',
	#superclass : 'EmailHeaderScanner',
	#instVars : [
		'day',
		'month',
		'year',
		'time',
		'offset'
	],
	#category : 'Email-Header',
	#package : 'Email',
	#tag : 'Header'
}

{ #category : 'converting' }
EmailDateParser class >> textOf: aDateAndTime [
	"The date as it is written in a header: RFC 5322, 3.3. The names are the English ones."

	| minutes twoDigits |
	minutes := aDateAndTime offset asSeconds rounded // 60.
	twoDigits := [ :number | number printPaddedWith: $0 to: 2 ].
	^ String streamContents: [ :stream |
			  stream << (#( 'Sun' 'Mon' 'Tue' 'Wed' 'Thu' 'Fri' 'Sat' ) at: aDateAndTime dayOfWeek) << ', '
			  << (twoDigits value: aDateAndTime dayOfMonth) << ' '
			  << (#( 'Jan' 'Feb' 'Mar' 'Apr' 'May' 'Jun' 'Jul' 'Aug' 'Sep' 'Oct' 'Nov' 'Dec' ) at: aDateAndTime month) << ' '
			  << (aDateAndTime year printPaddedWith: $0 to: 4) << ' ' << (twoDigits value: aDateAndTime hour) << ':'
			  << (twoDigits value: aDateAndTime minute) << ':' << (twoDigits value: aDateAndTime second) << (minutes < 0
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

{ #category : 'parsing' }
EmailDateParser >> parse [

	| date |
	[
		self skipSeparators.
		self atEnd ] whileFalse: [ self readWord ].
	date := self newDate.
	(date isNil or: [ time isNil or: [ offset isNil ] ]) ifTrue: [ self fault ].
	^ date
]

{ #category : 'reading' }
EmailDateParser >> readOffset [
	"The offset is +hhmm, in minutes. It is better than the name of a zone before it. Some old programs write +hmm. An offset that no zone can have tells nothing."

	| isNegative digits number |
	isNegative := self next = $-.
	digits := (self readUpToAny: self wordDelimiters) copyWithout: $:.
	(time isNotNil and: [ (digits size between: 3 and: 4) and: [ digits isAllDigits ] ]) ifFalse: [ ^ self ].
	digits size = 3 ifTrue: [ self fault ].
	number := digits asInteger.
	(number // 100 < 24 and: [ number \\ 100 < 60 ]) ifFalse: [ ^ offset := nil ].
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
	word isEmpty ifTrue: [ ^ self skip ].
	word first isDigit ifFalse: [ ^ self useName: word asLowercase ].
	word := self readRestOfTime: word.
	(word includes: $:) ifTrue: [ ^ time := time ifNil: [ self timeFrom: (word splitOn: $:) ] ].
	word size <= 4 ifTrue: [ self useNumber: word ]
]

{ #category : 'reading' }
EmailDateParser >> skipSeparators [
	"Some programs write 21-Nov-1997."

	[
		self skipComments.
		self peek = $, or: [ self peek = $- and: [ day isNil or: [ year isNil ] ] ] ] whileTrue: [ self skip ]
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

{ #category : 'private' }
EmailDateParser >> useName: aString [
	"The name of a month, or the one of a zone after the time. The name of the day of the week tells nothing."

	| index |
	index := #( 'jan' 'feb' 'mar' 'apr' 'may' 'jun' 'jul' 'aug' 'sep' 'oct' 'nov' 'dec' ) indexOf:
		         (aString first: (3 min: aString size)).
	(index > 0 and: [ month isNil ]) ifTrue: [ ^ month := index ].
	time ifNil: [ ^ self ].
	aString = 'pm' ifTrue: [ ^ time := self afternoonOf: time ].
	(aString = 'am' or: [ offset isNotNil ]) ifTrue: [ ^ self ].
	offset := self zones at: aString ifAbsent: [ nil ]
]

{ #category : 'private' }
EmailDateParser >> useNumber: aString [
	"The first short number is the day. A year of 2 or 3 digits is from an old program: RFC 5322, 4.3."

	| number |
	aString isAllDigits ifFalse: [ ^ self ].
	number := aString asInteger.
	(day isNil and: [ aString size < 3 ]) ifTrue: [ ^ day := number ].
	year ifNotNil: [ ^ self ].
	aString size = 4 ifTrue: [ ^ year := number ].
	year := number + ((number < 50 and: [ aString size < 3 ])
		         ifTrue: [ 2000 ]
		         ifFalse: [ 1900 ])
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
