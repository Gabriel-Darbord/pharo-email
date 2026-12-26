# With `MailMessage`, `MIMEDocument` and Zinc

Pharo has classes for mail. This page says what they do well, where they stop,
and how to go from one to the other. The findings come from the test messages in
[data](../data/README.md), and from messages written by both, on Pharo 13, 14 and
15.

## In short

- To send a short message with a text, `MailMessage` is enough.
- To read a message that comes from somebody else, use this project.
- To write a message with letters that are not ASCII, with pictures in a page,
  or with values that come from a stranger, use this project.
- To send, use the client of Pharo in all cases.

## Go from one to the other

The group `Network`, which is loaded by default, has both ways:

```smalltalk
| message old |
message := EmailMessage compose: [ :mail |
	mail
		from: 'ana@example.org';
		to: 'bob@example.com';
		subject: 'The café';
		text: 'See you there.' ].
old := message asMailMessage.
old class. "MailMessage"
old from. "'ana@example.org'"
(EmailMessage fromMailMessage: old) subject. "'The café'"
(EmailMessage fromMailMessage: old) textToShow trim. "'See you there.'"
```

`asMailMessage` is for a program that wants a `MailMessage`. To send a message,
`sendUsingServer:` and `sendWith:` are better: see
[Writing and sending](writing.md#send).

## `MailMessage`

What it does well:

- It writes a message with a text and with attachments, and `SMTPClient` sends
  it.
- `fromRfc822:` reads the fields of nearly all test messages, and unfolds them.
- It decodes the base64 and the quoted-printable of a message with one part.

Where it stops, when it reads:

- `MailMessage from: aString` does not read the string. The class has this
  message, but it is also the name of a field. Use `fromRfc822:`.
- It cannot take a message with parts apart: `parts` is an error or is empty.
- The subject and the names stay in encoded words. `decodeMimeHeader` decodes
  UTF-8 when it is sent to them. It is an error when a letter is cut between two
  words, and Japanese text in ISO-2022-JP is not decoded.
- A name of a file in the form of RFC 2231 is nil, and a name with a semicolon
  is cut.
- The text is not decoded from its encoding, and the date loses its zone.
- It does not keep the bytes: it cuts the end of the text and changes the line
  ends.
- A few test messages are an error, and there is no list of what is wrong.

Where it stops, when it writes:

- **A line break in a subject adds a field.** So a subject that comes from a
  stranger can add a Bcc.
- Letters that are not ASCII go into fields, names of files and texts as they
  are, without the encodings of mail.
- The text keeps the line ends of Pharo. `SMTPClient` corrects them when it
  sends, but a file that is written from it has them.

## `MailAddressParser`

It finds the addresses in a field, also in groups, with comments and with names
in quotes. It drops the names of people and of groups.

## `MIMEDocument`

It is a content with its type, and the way to give one to `MailMessage`. It
reads and writes no message by itself. To make a part from one:

```smalltalk
| document |
document := MIMEDocument contentType: 'text/csv' content: 'one,two'.
(EmailPart content: document content asByteArray type: document contentType) text. "'one,two'"
```

## Zinc

Zinc is for HTTP, which looks like mail and has other rules.

- `ZnMimeType` knows the type of a file by its extension, and this project uses
  it for attachments. It reads a type with its parameters, but cuts a value in
  quotes that has a semicolon.
- `ZnHeaders` unfolds a header, and gives a text for each name, or several when a
  name is repeated. It decodes no encoded words.
- `ZnMimePart` and `ZnMultiPartFormDataEntity` read the parts of a form. They do
  not know preambles, nested parts, or the encodings of mail.
- `ZnBase64Encoder` refuses a wrong character, where mail asks to skip it.
- The encoders of Zinc and pharo-encoding do the same work for UTF-8. For old
  encodings, this project needs pharo-encoding.
