# Differences and limits

## What other readers do otherwise

The standards leave little choice for a right message, and there the readers
agree. They differ for messages that are broken or rare.

### Mime4J

| Message | Here | Mime4J |
|---|---|---|
| The boundary in Content-Type ends with spaces | The spaces do not count, because RFC 2046, 5.1.1 says that a program on the way can add them | They count |
| Quoted-printable in a message with LF | The text has LF, as in all other encodings | The text has CRLF |
| Base64 that stops in the middle | The bytes that are complete are kept | They are dropped |

### Python

| Message | Here | Python |
|---|---|---|
| `ana@example.org (Ana)` | The name is Ana (RFC 5322, 3.4) | No name |
| Two delimiters after each other | An empty part between them | Nothing |
| No line has the boundary | A multipart without parts, and the text is its preamble | A text |
| More text after the boundary on its line | A delimiter (RFC 2046, 5.1.1) | A line of text |
| A message in base64 | It is decoded, and its parts are read | The base64 is a text |
| Spaces before the colon of a field | A field (RFC 5322, 4.5) | The end of the header |
| A name of a file as an encoded word without quotes | It is decoded | No name |
| Letters that are not ASCII in a text that says US-ASCII | UTF-8 if the bytes fit, else windows-1252 | A mark for each byte |
| `message/delivery-status`, `message/external-body` | A content | A message |

The full list, with the test messages, is in `EXPLAINED` in
[scripts/compare.py](../scripts/compare.py), and in the exceptions of
`EmailMime4JTest`.

### Mail programs

`iso-8859-1` is read as windows-1252, as browsers do. Real mail that says the
first often has the quotes and dashes of the second.

`htmlWithPictures`, `textToShow` and `attachments` follow RFC 8621, with the
differences that [Reading](reading.md#what-a-user-wants-to-see) names.

## What is left out

- **Servers.** No client for IMAP, POP or SMTP. `SMTPClient` of Pharo sends.
- **Windows.** No user interface for mail. Only the inspector shows messages.
- **Encryption**, S/MIME and OpenPGP. The parts are read as contents.
- **Safe HTML.** The page is what the sender wrote.
- **Calendars, delivery reports and `winmail.dat`.** They are contents, and
  their own formats are not read.
- **`message/partial` and `message/external-body`.** Pieces of a message are not
  joined, and nothing is fetched.
- **The language of an RFC 2231 value.** It is skipped.
- **Unicode names of domains.** `ana@bücher.example` is read, and written in
  UTF-8 (RFC 6532). It is not turned into Punycode, and sending it is refused,
  because the client of Pharo does not know the extension SMTPUTF8.
- **`ed25519` signatures**, ARC, SPF and DMARC: see
  [Signatures](signatures.md#what-pharo-has-for-it-and-what-is-missing).
