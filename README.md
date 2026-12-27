# Email

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/Pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-email/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-email/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Email reads any email message into objects, even a broken one, and writes
correct ones. It knows nested parts, attachments, pictures inside a page, names
of files in all their forms, and old encodings.

Reading never fails. What is wrong in a message is in a list of faults, each
with its place. A message that was read and not changed is written back with the
same bytes. A large message can stay in its file: an attachment is decoded only
when a program asks for it.

It is written in Pharo only. It works beside `MailMessage`, which Pharo has, and
changes nothing in it.

## Example

```smalltalk
| message |
message := EmailMessage fromString: 'From: =?iso-8859-1?Q?Ren=E9e?= Roe <renee@example.org>
To: bob@example.com
Subject: =?utf-8?B?TGUgY2Fmw6k=?=
Date: yesterday
Content-Type: multipart/mixed; boundary=part

--part

See you there.
--part
Content-Type: text/csv
Content-Disposition: attachment; filename*=utf-8''''caf%C3%A9.csv
Content-Transfer-Encoding: base64

b25lLHR3bw==
--part--
'.
message subject. "'Le café'"
message from first displayName. "'Renée Roe'"
message textToShow. "'See you there.'"
message attachments first fileName. "'café.csv'"
message attachments first text. "'one,two'"
message faults first description. "'The date is against the rules: Date'"
```

Write a message, and send it with the mail client of Pharo:

```smalltalk
| message |
message := EmailMessage compose: [ :mail |
	mail
		from: 'Ana <ana@example.org>';
		to: 'bob@example.com';
		subject: 'The café';
		text: 'See the drawing.';
		attach: 'drawing.png' asFileReference ].
message sendUsingServer: 'mail.example.org'
```

## Load

```smalltalk
Metacello new
	baseline: 'Email';
	repository: 'github://Gabriel-Darbord/pharo-email:main/src';
	load
```

This loads the messages, the way to `MailMessage` and to the mail client of
Pharo, and the pages of the inspector. It also loads
[pharo-encoding](https://github.com/Gabriel-Darbord/pharo-encoding), for the old
encodings. The group `Core` has only the messages. The group `DKIM` adds
[signatures](docs/signatures.md):

```smalltalk
Metacello new
	baseline: 'Email';
	repository: 'github://Gabriel-Darbord/pharo-email:main/src';
	load: #( 'default' 'DKIM' )
```

## What it does not cover

- It is not a client for IMAP, POP or SMTP, and has no window to read or write
  mail.
- It does not encrypt or decrypt, and does not check signatures of S/MIME or
  OpenPGP. Their parts are read as attachments.
- It does not clean the HTML of a message. Do not show it to a user as it is.
- It does not find the reply in a text that also quotes older messages.
- It does not read the files of Outlook, `.msg` and `.pst`.

[What is left out](docs/differences.md#what-is-left-out) says more.

## Documentation

- [Reading](docs/reading.md): the tree of the parts, texts, attachments,
  addresses, dates, large files
- [Broken messages](docs/faults.md): the list of the faults, and what is done
  with each
- [Writing and sending](docs/writing.md): new messages, changes, answers, the
  mail client of Pharo
- [Conversations and mailbox files](docs/conversations.md)
- [Signatures](docs/signatures.md): check and make DKIM signatures
- [In the inspector](docs/inspector.md)
- [With `MailMessage`, `MIMEDocument` and Zinc](docs/pharo.md): what they do
  well, where they stop, and how to go from one to the other
- [Differences](docs/differences.md): what other readers do otherwise, and what
  is left out
- [Tests](docs/testing.md): the comparison with Mime4J and Python, and the
  damaged messages
- [Changelog](CHANGELOG.md)

## Other projects

- [Mandrill](https://github.com/noha/Mandrill) sends mail through the service of
  the same name.
- [EmailReplyParser](https://github.com/pdebruic/EmailReplyParser) finds the
  reply in the text of a message. Give it the text that this project finds.
- [MSG-Pharo](https://github.com/seandenigris/MSG-Pharo) is about the files of
  Outlook.
- For Squeak, [IMAPClient](https://github.com/hpi-swa-teaching/IMAPClient) gets
  messages from a server,
  [SMailDir](https://github.com/codeZeilen/SMailDir) is about folders of
  messages (Maildir), and
  [squeak-inbox-talk](https://github.com/hpi-swa-lab/squeak-inbox-talk) reads
  mailing lists.

## Licence

The code is under the [MIT licence](LICENSE). The test messages in `data/` come
from other projects, and [data/README.md](data/README.md) says where from and
under which licence.
