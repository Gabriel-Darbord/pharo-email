# Broken messages

Real mail breaks the rules. Reading never fails: it takes as much as it can, and
notes what is wrong.

```smalltalk
| message fault |
message := EmailMessage fromString: 'From: ana@example.org
Date: yesterday
Content-Type: multipart/mixed; boundary=b

--b
Content-Transfer-Encoding: base64

SGVs*bG8='.
fault := message faults second.
message faults collect: [ :each | each kind ]. "#(#unclosedMultipart #invalidDate #invalidBase64)"
fault line. "2"
fault offset. "22"
fault part path. "''"
fault description. "'The date is against the rules: Date'"
message parts first content asString. "'Hello'"
```

- `kind` is a symbol, and `description` says the same in words.
- `part` is the part that has the fault.
- `offset` counts the bytes from the start of the source, and `line` counts the
  lines from 1. For a fault in a field, they are the place where the field
  starts. For a fault in a content, they are the place where the content starts.
- In an attached message that is itself in base64, they count in the decoded
  bytes.

A fault is not an error. A program that only shows mail can ignore the list. A
program that must decide if a message is honest should be careful with a message
that has faults: another program can read it in another way.

## The kinds

| Kind | What is done |
|---|---|
| `malformedHeaderLine` | The line is kept, and nobody reads it. |
| `missingBlankLine` | The body starts at the first line that cannot be in a header. This line can be the first boundary of a multipart. |
| `missingBoundaryParameter` | The body is a content, and has no parts. |
| `boundaryNotFound` | The multipart has no parts. Its text is in `body preamble`. |
| `unclosedMultipart` | The last part ends where the parent, or the message, ends. |
| `encodedStructure` | A multipart: its lines are read as they are. A `message/rfc822` is decoded first. A `message/global` can be encoded, and has no fault. |
| `tooManyEncodedMessages` | The message is a content. Ask `EmailMessage class>>#fromBytes:` to read it. |
| `mixedLineEnds` | Both line ends are accepted. Only the first such line is noted. |
| `longLine` | The line is read whole. Only the first such line is noted. |
| `missingField` | The answer for this field is nil or empty. A message with several authors in From needs a field Sender; without it, `sender` is the first author. |
| `duplicateField` | The first one counts. For addresses, all of them do. |
| `invalidContentType` | The part is `text/plain`, or what the standard says for its place. |
| `invalidParameter` | The parameters that can be read are kept. |
| `invalidAddress` | The addresses that can be read are kept. Sender must have one address. |
| `invalidDate` | The date is what can be read, or nil. The fault is also there for a wrong day of the week, a year before 1900, and a form that the standard does not have. A time zone that cannot exist is read as UTC. |
| `invalidIdentifier` | The identifiers that can be read are kept. Message-ID must have one. |
| `invalidEncodedWord` | The word stays as it is written. |
| `undecodableHeader` | Raw bytes are read as windows-1252. In an encoded word, U+FFFD is in place of wrong bytes. |
| `unknownCharset` | The text is read as UTF-8 when its bytes fit, else as windows-1252. |
| `unknownEncoding` | The content has the bytes as they are. |
| `invalidBase64` | The wrong characters are skipped. |
| `truncatedBase64` | The bytes that are complete are kept. A missing `=` at the end is this fault too. |
| `dataAfterBase64` | What follows the end is dropped. One `=` too many is this fault too. |
| `invalidQuotedPrintable` | The `=` stays in the content. |
| `truncatedQuotedPrintable` | The `=` at the very end is dropped: the end of its line was lost. |
| `invalidUuencode` | The lines that can be read are kept. |
| `undecodableText` | U+FFFD is in place of wrong bytes. A text that says US-ASCII, or nothing, is read as for `unknownCharset`. |

`EmailFault class>>#descriptions` has the same kinds.

## A damaged line in the header

When a line is not a field, a program can think two things: the empty line after
the header is missing, or this line is damaged. The first one is the usual
choice: the line starts the body. To go on with the header, ask the reader:

```smalltalk
| source |
source := EmailSource bytes: 'Subject: one
this is not a field
To: ana@example.org

Hello' asByteArray.
(EmailReader new readSource: source) to size. "0"
(EmailReader new skipMalformedHeaderLines; readSource: source) to size. "1"
```

## What a hostile message cannot do

The tests read messages that are made to hurt: parts and messages inside each
other 10,000 deep, a header of 10 MB, hundreds of thousands of fields, and
thousands of messages with random damage. None gives an error or an endless
loop. See [Tests](testing.md#damaged-messages).

Each encoded message is decoded into memory. When encoded messages are inside each
other, each one has all that follow, so only the first five are read. See
`EmailReader class>>#encodedDepthLimit`.

These things stay the work of your program: limit the size of a message before
you read it, use `safeFileName` for files, and clean the HTML before you show it.
