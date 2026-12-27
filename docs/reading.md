# Reading

A message comes from bytes, from a file, or from a string:

```smalltalk
EmailMessage fromBytes: #[ 83 117 98 106 101 99 116 58 32 72 105 ].
EmailMessage fromFile: 'letter.eml' asFileReference.
EmailMessage fromString: 'Subject: Hi'
```

Take bytes or a file when you can. The bytes of a message are in several
encodings at once, so a program that made a string of them has already guessed
one. `fromString:` writes the characters of the string in UTF-8.

## The tree of the parts

A message is a part, and a part can have parts. `parts` are the parts of a
multipart. `children` also has the message inside a part `message/rfc822`.
`allParts` is the whole tree, and starts with the message.

```smalltalk
| message |
message := EmailMessage fromString: 'Subject: Two parts
Content-Type: multipart/alternative; boundary=b

--b
Content-Type: text/plain

Hello
--b
Content-Type: text/html

<b>Hello</b>
--b--
'.
message contentType. "'multipart/alternative'"
message parts collect: [ :each | each contentType ] as: Array. "#('text/plain' 'text/html')"
message parts second path. "'2'"
message parts second content asString. "'<b>Hello</b>'"
message parts second text. "'<b>Hello</b>'"
```

`content` is the decoded bytes of a part, and `text` is these bytes as text, in
the encoding that the part names.

## What a user wants to see

| Question | Answer |
|---|---|
| `textToShow` | the text. When there is only a page, it is made from the page |
| `htmlWithPictures` | the page as one text, with its pictures inside, or a page made from the text |
| `attachments` | all parts that a program should offer to save |
| `pictures` | the pictures that the page shows |

These answers follow the algorithm of [RFC 8621](https://www.rfc-editor.org/rfc/rfc8621#section-4.1.4),
with these differences:

- A picture between two texts is shown, and it is also an attachment. So a
  program that saves the attachments does not lose it.
- A multipart that the sender marked as an attachment is one attachment, and its
  parts are not shown.
- In a `multipart/related`, the parameter `start` names the page (RFC 2387). The
  page is shown also when it is marked as an attachment. All other parts belong
  to the page: they are pictures of it or attachments, and their texts are not
  shown.

A picture belongs to the page when the page shows it, as in `<img src="cid:…">` or
in a style. An address `cid:` in a text or in a link does not count. A part that
the page names, and that is no picture, is an attachment. Pictures of
an attached message are not used for the page.

`htmlWithPictures` is what the sender wrote. It can have scripts, forms, and
addresses that tell the sender when it is read. Clean it before you show it.

## Attachments

```smalltalk
| message folder |
message := EmailMessage compose: [ :mail |
	mail
		text: 'The numbers.';
		attach: 'one,two' utf8Encoded name: '../numbers.csv' type: 'text/csv' ].
folder := FileSystem memory root / 'mail'.
folder ensureCreateDirectory.
message attachments first saveIn: folder.
message attachments first fileName. "'../numbers.csv'"
message attachments first safeFileName. "'numbers.csv'"
(folder / 'numbers.csv') contents. "'one,two'"
```

The name of a file comes from a stranger. `fileName` is the name as it is in the
message. `safeFileName` has no folder and no character that a system refuses,
and `saveIn:` uses it. `saveIn:` never replaces a file: when the name is taken,
it adds a number. `saveTo:` writes to the file that you name, and replaces it.

## Fields

```smalltalk
| message |
message := EmailMessage fromString: 'From: Ana <ana@example.org>
To: Friends: bob@example.org, cleo@example.org;, dan@example.com (Dan)
Date: Fri, 21 Nov 1997 09:55:06 -0600
Message-ID: <1@example.org>
X-Tag: one
X-Tag: two'.
message from first address. "'ana@example.org'"
message to size. "3"
message to last displayName. "'Dan'"
(message header fieldNamed: 'To') addressEntries first name. "'Friends'"
message date asUTC printString. "'1997-11-21T15:55:06+00:00'"
message messageId. "'1@example.org'"
message header at: 'x-tag'. "'one'"
(message header fieldsNamed: 'x-tag') size. "2"
message cc. "#()"
message replyTo first address. "'ana@example.org'"
```

A field that is absent gives an empty collection or nil. But `replyTo` and
`sender` say who gets an answer and who sent the message, so without their
fields they take From. `bcc`, `recipients`, `inReplyTo` and `references` work in
the same way.
Any other field has `text`, `addresses`, `date`, `identifiers` and
`parameterizedValue`: ask for the one that fits its meaning.

## Keep the message itself

`saveTo:` and `saveIn:` save the content of a part. To save a whole message with
its header, write it on a stream. When nothing was changed, these are the bytes
that were read:

```smalltalk
| bytes |
bytes := 'Subject:   Hi' asByteArray , #[ 10 10 13 10 233 ].
(EmailMessage fromBytes: bytes) asByteArray = bytes. "true"
```

```smalltalk
'copy.eml' asFileReference binaryWriteStreamDo: [ :file |
	(EmailMessage fromFile: 'letter.eml' asFileReference) writeOn: file ]
```

## Large messages and memory

A message keeps places in its source and not copies of its bytes. With
`fromFile:`, the source stays in the file. `saveTo:`, `saveIn:` and
`writeContentOn:` decode one block after the other. A test reads a message of
50 MB from a file and saves its attachment: the memory of Pharo grows by less
than 20 MB.

- The file must stay as it is while the message is used.
- `content` and `text` answer the whole content, and so need memory for it.
- Memory grows with the number of parts and of fields, whatever their size.
- An attached message in base64 or quoted-printable is decoded into memory when it
  is asked for, and is kept.
- `faults` decodes all contents, block by block. `structureFaults` has only what
  was found while the parts were searched. It decodes nothing, and so does not
  have the faults inside an attached message that is encoded.
- Contents are not kept. Keep the answer of `content` if you need it twice.
