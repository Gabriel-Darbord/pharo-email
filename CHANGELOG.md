# Changelog

## Unreleased

- Reading of any message from bytes, a string or a file: headers, nested parts
  and attached messages. A message that was not changed is written with the same
  bytes.
- Contents in base64, quoted-printable and uuencode, decoded when they are asked
  for. An attachment is saved block by block.
- Text in the encodings of pharo-encoding, and in UTF-7, HZ and ISO-2022-KR.
- Encoded words, headers in UTF-8, names of files in all their forms, addresses
  with groups and comments, dates, and identifiers of messages.
- A list of faults for a broken message, each with its place. Reading never
  fails.
- Writing of messages with a text, a page, pictures and attachments, and changes
  to a message that was read. A line break in a value cannot add a field.
- The way to `MailMessage` and back, and sending with `SMTPClient`.
- The text to show, the page with its pictures, all attachments, conversations,
  and mailbox files.
- Pages of the inspector: the tree of the parts, the text, the header, the
  source and the faults.
- The group `DKIM`: signatures with `rsa-sha256` are checked and made.
- The group `Checks`: a comparison with the package `email` of Python and with
  dkimpy.
