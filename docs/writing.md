# Writing and sending

## A new message

`EmailMessage compose:` gives an `EmailComposer` to its block. The composer
chooses the structure of the parts.

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'Ana Roe <ana@example.org>';
		to: 'Bob <bob@example.com>, cleo@example.com';
		cc: (EmailAddress fromString: 'dan@example.com');
		bcc: 'eve@example.com';
		subject: 'Le café est prêt';
		text: 'See the drawing.';
		html: '<p>See the drawing: <img src="cid:plan@example.org"></p>';
		picture: #[ 137 80 78 71 ] type: 'image/png' id: 'plan@example.org';
		attach: 'one,two' utf8Encoded name: 'numbers.csv' type: 'text/csv' ].
message contentType. "'multipart/mixed'"
message allParts collect: [ :each | each contentType ] as: Array. "#('multipart/mixed' 'multipart/alternative' 'text/plain' 'multipart/related' 'text/html' 'image/png' 'text/csv')"
message subject. "'Le café est prêt'"
message faults. "#()"
```

- Addresses are a string, an `EmailAddress`, or a collection of them.
- `attach:` and `picture:id:` take a file. The file is read when the message is
  written, so it can be large, and it must stay until then.
- `attachMessage:` attaches another message. Its type is `message/rfc822`, or
  `message/global` when a header in it has characters in UTF-8.
- When you call `to:`, `cc:`, `bcc:`, `from:` or `replyTo:` again, the addresses
  are added. For a field that a message has only once, such as the subject, the
  last call counts.
- A message with several authors must say which one sent it. Without `sender:`, it
  is the first author. `sender:` takes one address.
- `field:put:` adds any other field. It refuses Content-Type and
  Content-Transfer-Encoding: the composer writes them for the content. Dates,
  addresses and identifiers are checked, and a date is written in the form of
  today.
- `messageId:` and the names of pictures have the form `left@right`.
- A date has a year from 1900 to 9999.
- Without `date:` and `messageId:`, the message gets the current time and a new
  identifier.

`asByteArray` answers the message, and `writeOn:` writes it on a binary stream,
block by block:

```smalltalk
| message |
message := EmailMessage compose: [ :mail | mail from: 'ana@example.org'; text: 'Hello' ].
'letter.eml' asFileReference binaryWriteStreamDo: [ :file | message writeOn: file ]
```

What is written follows the standards: lines of at most 76 characters in encoded
contents and headers, encoded words and names of files in ASCII, and CRLF at the
end of lines. A boundary is new and random.

A word that cannot be cut, such as a long identifier, has a longer line. No line
can have more than 998 characters, so a longer word is refused.

A message that you attach is not encoded: the standard forbids it. Its lines get
the line ends of the new message, and all other bytes stay as they are. When it
has bytes that are not ASCII, the parts around it say `8bit`. When it has a line
of more than 998 bytes, a byte 0, or a CR or LF that ends no line, they say
`binary`. Many servers refuse such a message.

## An answer

`inReplyTo:` puts the new message in the conversation of another one. It does
not choose the addresses or the subject: your program does. When it is called
again, the last message counts.

```smalltalk
| question answer |
question := EmailMessage fromString: 'From: ana@example.org
Subject: Lunch?
Message-ID: <1@example.org>

Today?'.
answer := EmailMessage compose: [ :mail |
	mail
		from: 'bob@example.com';
		to: question replyTo;
		subject: 'Re: ' , question subject;
		inReplyTo: question;
		text: 'Yes.' ].
answer references. "#('1@example.org')"
answer recipients first address. "'ana@example.org'"
```

An identifier that is against the rules is left out: no correct message can have
it. When the other message has correct ones in References, these still keep the
answer in the conversation.

## Values that come from strangers

A line break in a subject, a name, a name of a file or an address cannot add a
field. In a text it becomes a space:

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'ana@example.org';
		subject: 'Hello' , String crlf , 'Bcc: eve@example.com' ].
message subject. "'Hello Bcc: eve@example.com'"
message bcc. "#()"
```

A value that no correct message can have, such as an address without a domain,
or with two dots after each other, signals `EmailInvalidValue`.

## Change a message

```smalltalk
| message |
message := EmailMessage fromString: 'Subject: One
X-Tag:   kept   as it is

Hello'.
message header at: 'Subject' put: 'Two'.
message addPart: (EmailPart text: 'A note').
message subject. "'Two'"
message parts first text. "'Hello'"
message contentType. "'multipart/mixed'"
(message asByteArray asString includesSubstring: 'X-Tag:   kept   as it is'). "true"
```

Only what you change is written again. All other fields and parts keep their
bytes, and the message keeps its line ends. A part that comes from another
message gets the line ends of this one, except in a content that is `binary`.

- `text:`, `content:type:` and `file:` replace the content of a part.
- `addPart:` and `removePart:` change the parts of a multipart.
- `header at:put:`, `header remove:` and `header add:` change the fields.

When a new content has a line that looks like a boundary of the message, the
message gets a new boundary. Without that, a reader would end the part there.

When you change Content-Type or Content-Transfer-Encoding of a part that was
read, its body is not read again. To give a part another content, use the
messages above, which write these fields for you.

## Send

Pharo has a mail client, `SMTPClient`. The group `Network`, which is loaded by
default, gives a message to it:

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'ana@example.org';
		to: 'bob@example.com';
		subject: 'Hello';
		text: 'See you there.' ].
message sendUsingServer: 'mail.example.org:25'
```

Most servers want a password and a connection that nobody can read. The class
`ZdcSecureSMTPClient` of Pharo has both. It connects and logs in when it is
opened:

```smalltalk
| client message |
message := EmailMessage fromFile: 'letter.eml' asFileReference.
client := ZdcSecureSMTPClient new.
client
	user: 'ana';
	password: 'secret'.
[
	client openOnHost: (NetNameResolver addressForName: 'mail.example.org') port: 465.
	message sendWith: client.
	client quit ] ensure: [ client close ]
```

Send `useStartTLS` to the client before it is opened, for a server that starts
without encryption, usually on port 587.

- The message goes to all addresses in To, Cc and Bcc. The text that is sent has
  no field Bcc, and the message keeps it.
- The sender is the field Sender, or else the first address in From.
- Nothing is sent when the message has no sender or no recipient, or when its
  text or one of the addresses is not ASCII: Pharo cannot tell the server about
  them. This is so for an address in Bcc too. All messages that this project
  composes are ASCII, except those with an address that is not.
- The whole message is in memory while it is sent.
