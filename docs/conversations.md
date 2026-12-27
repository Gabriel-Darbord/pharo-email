# Conversations and mailbox files

## A conversation

`EmailConversation from:` sorts a list of messages into conversations, with the
fields Message-ID, In-Reply-To and References.

```smalltalk
| question answer conversations |
question := EmailMessage compose: [ :mail | mail from: 'ana@example.org'; subject: 'Lunch?' ].
answer := EmailMessage compose: [ :mail | mail from: 'bob@example.org'; subject: 'Re: Lunch?'; inReplyTo: question ].
conversations := EmailConversation from: { answer. question }.
conversations size. "1"
conversations first subject. "'Lunch?'"
conversations first replies first message from first address. "'bob@example.org'"
```

- `messages` has all messages of a conversation.
- `message` is nil when several messages answer one that is not in the list.
- Subjects are not compared. Two messages with the same subject and no common
  identifier are two conversations.
- Wrong identifiers can do no harm: a link that would make a loop is left out.

## A mailbox file

`EmailMailbox` reads a file in the format `mbox` ([RFC 4155](https://www.rfc-editor.org/rfc/rfc4155)).

```smalltalk
(EmailMailbox file: 'inbox.mbox' asFileReference) messagesDo: [ :each |
	Transcript show: each subject asString; cr ]
```

The messages stay in the file, so it can be larger than the memory. Do not
change the file while you use its messages.

A new message starts at a line that starts with `From `, has a time in it, and
follows an empty line. Other lines that start with `From ` stay in their
message.

Many programs write `>From ` when a line of a message starts with `From `. The
file does not say whether the program or the sender wrote the `>`. So it stays,
unless you ask to remove it:

```smalltalk
| mailbox |
mailbox := EmailMailbox bytes: 'From ana@example.org Fri Nov 21 09:55:06 1997
Subject: one

>From here to there.
' asByteArray.
mailbox messages first text trim. "'>From here to there.'"
mailbox unquoteFromLines.
mailbox messages first text trim. "'From here to there.'"
```
