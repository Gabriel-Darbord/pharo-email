# Tests

Load the group `Tests` and run the package `Email-Tests`:

```smalltalk
Metacello new
	baseline: 'Email';
	repository: 'tonel://path/to/pharo-email/src';
	load: 'Tests'
```

The tests read `data/`, `docs/` and the README from the repository that the
package was loaded from. When it is somewhere else, say where:

```smalltalk
EmailTestFiles directory: 'path/to/pharo-email' asFileReference
```

They send no mail and open no connection. They run the examples of the class
comments, of the README and of these pages.

## The messages of Mime4J

Apache James Mime4J has test messages, with the structure and the contents that
a reader must find in files beside them. `EmailMime4JTest` has one test for each
message. Its class side writes these tests from the files:

```smalltalk
EmailMime4JTest generateTests
```

A few files differ on purpose. `structureExceptions`, `lineEndExceptions` and
`truncatedExceptions` list them with the reason, and the test fails when a
listed file no longer differs.

`EmailReaderTest>>#testSameBytes` writes each message of Mime4J and Python again,
and the bytes must be the same.

## The comparison with Python

The package `email` of Python is the second judge. The comparison needs Python
3.14 or later, and no other package:

```sh
python3 scripts/compare.py write comparison
```

```smalltalk
EmailComparison new
	root: 'path/to/pharo-email' asFileReference;
	run: 'comparison' asFileReference
```

```sh
python3 scripts/compare.py check comparison
```

The first step writes random messages with Python, and what each one has. Pharo
reads them, reads all test messages, and writes random messages of its own. The
last step reads all of them with Python, and compares the tree of the parts, the
decoded contents, the names of files, the addresses, the dates and the subjects.
Both writers use many scripts and old encodings, and nested parts. The option
`--seed` gives other messages, and `--count` more or fewer.

The script ends with an error for a difference that has no reason in
`EXPLAINED`, and for a reason that is no longer needed. Only test messages can be
in this list: random messages must agree.

Some messages that Python writes are left out, because Python does not read its
own message back as it was. The first step counts them.

### Planted faults

A comparison that finds nothing can be blind. So Pharo does a part of the work
again with a fault of `EmailPlantedFault`: a boundary that is found inside a
line, a letter that is cut between two encoded words, and a lost empty line
before the first part. The last step fails when it does not find each of them.

## Signatures

`scripts/compare-signatures.py` does the same with
[dkimpy](https://launchpad.net/dkimpy): each one checks the signatures of the
other, and a copy of each message with one changed byte. It uses the messages of
the first script:

```sh
python3 -m pip install --require-hashes -r scripts/signatures.txt
python3 scripts/compare-signatures.py write comparison
```

```smalltalk
EmailComparison new
	root: 'path/to/pharo-email' asFileReference;
	runSignatures: 'comparison' asFileReference
```

```sh
python3 scripts/compare-signatures.py check comparison
```

The checks on GitHub run both comparisons. There, `EmailComparisonTest` starts
the part of Pharo, for the directory in the variable of the environment
`EMAIL_COMPARISON`.

## Damaged messages

`EmailDamager` takes the test messages and random messages, and damages them:
lost, doubled and changed bytes, lines that move, headers and boundaries that
are cut. `EmailDamagedMessageTest` asks each message everything that a program
can ask. There must be no error and no endless loop, and the message must be
written with the same bytes. The seed and the number are in the text of a
failure, so that it can be repeated.

The same class reads parts and messages that are 10,000 deep, a field of 10 MB
in one line and in many lines, and hundreds of thousands of fields.

## Memory

`EmailLargeMessageTest` writes a file of 50 MB with an attachment, reads it, and
saves the attachment. `EmailMemoryMeter` looks at the memory of Pharo during the
work: it must grow by less than 20 MB. A second test reads the same message in
memory, to see that the meter does find a large use.
