# Signatures

A server can sign the messages that it sends, with DKIM
([RFC 6376](https://www.rfc-editor.org/rfc/rfc6376)). A signature says which
domain signed the message, and that the signed fields and the body did not
change. Load the group `DKIM`.

## Check a signature

The public key of a domain is in the DNS. This project opens no connection: your
program asks for the record `keyName`, of the type TXT, and gives its text.

```smalltalk
| message signature |
message := EmailMessage fromFile: 'letter.eml' asFileReference.
signature := message signatures first.
signature keyName.
signature isValidWith: (EmailPublicKey fromRecord: 'v=DKIM1; k=rsa; p=...')
```

`problemWith:` says in words what is wrong, and answers nil when the signature is
right. `problem` says what is wrong before a key is known.

```smalltalk
| message signature |
message := EmailMessage fromString: 'DKIM-Signature: v=1; a=rsa-sha1; d=example.org; s=mail; h=from; bh=AAAA; b=AAAA
From: ana@example.org

Hello'.
signature := message signatures first.
signature domain. "'example.org'"
signature keyName. "'mail._domainkey.example.org'"
signature problem isNil. "false"
```

A right signature does not say that the message is honest:

- Compare `domain` with the domain in the field From. Anybody can sign with a
  domain of their own.
- When `signedBodySize` is not nil, only the start of the body is signed.
  Somebody can have added text after it.
- A field that is not in `signedNames` can have been changed or added.
- The number of signatures in a message has no limit here. Check only as many as
  your program needs.

## Sign a message

```smalltalk
| message signer |
message := EmailMessage fromFile: 'letter.eml' asFileReference.
signer := EmailSigner
	domain: 'example.org'
	selector: 'mail'
	key: (EmailPrivateKey fromPem: 'private.pem' asFileReference contents).
signer sign: message.
'signed.eml' asFileReference binaryWriteStreamDo: [ :file | message writeOn: file ]
```

Sign a message when it is complete. A later change makes the signature wrong.
Mail is sent with CRLF at the end of lines, and the signature is made for that.

## What Pharo has for it, and what is missing

Pharo has SHA-256, and a fast power of large integers with a modulus. These are
enough for `rsa-sha256`, which most servers use.

- `ed25519-sha256` (RFC 8463) is left out: Pharo has nothing for it.
- `rsa-sha1` is refused, because RFC 8301 forbids it.
- A private key with a password is not read.
- The time to sign depends on the private key, because the integers of Pharo
  work so. Somebody who can measure many signatures could learn something about
  the key. Do not sign with it what strangers send to a server.
- The body is in memory while it is signed or checked, even for a message that
  is in a file.
- ARC, SPF and DMARC are left out.
