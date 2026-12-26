# In the inspector

Inspect a message, or a part of one. The pages are in the group `Inspector`,
which is loaded by default.

- **Parts**: the tree of the parts, with those of attached messages. Each line
  has a type, a name or a subject, and a size. A double click opens the part.
- **Text**: the text to show, or the text of the part. A picture has no such
  page.
- **Header**: the fields in their order, decoded.
- **Source**: the bytes as they are in the message. A very long source is cut,
  and the page says so.
- **Faults**: what is wrong, with the part and the line. The page is empty when
  the message is right.

A conversation has a page with its messages, each one above its answers.

```smalltalk
(EmailMessage fromFile: 'letter.eml' asFileReference) inspect
```
