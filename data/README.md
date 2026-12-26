# Test messages from other projects

These files are here to test the reader. Nobody changed them.

| Folder | Where they come from | Version | Licence |
|---|---|---|---|
| `mime4j/` | [Apache James Mime4J](https://github.com/apache/james-mime4j), `core/src/test/resources` | commit `eec943a1478349504973c3668451106a4370171a` | Apache License 2.0: `mime4j/LICENSE` and `mime4j/NOTICE` |
| `mime4j/mimetools-testmsgs/` | the same commit; the messages were first in the Perl project MIME-tools | the same | Artistic License: `mime4j/mimetools-testmsgs/ARTISTIC-LICENSE.txt` |
| `cpython/` | [CPython](https://github.com/python/cpython), `Lib/test/test_email/data` | commit `b29e39aaaca979f858a05365f7ec47f703e30192` | Python Software Foundation License: `cpython/LICENSE` |
| `dkimpy/` | [dkimpy](https://launchpad.net/dkimpy) 1.1.8, `dkim/tests/data` in its [source package](https://pypi.org/project/dkimpy/1.1.8/) | SHA-256 of the package: `b5f60fb47bbf5d8d762f134bcea0c388eba6b498342a682a21f1686545094b77` | the licence of dkimpy, which is like the one of zlib: `dkimpy/LICENSE` |

Beside each message `x.msg` of Mime4J are the results that Mime4J expects:

- `x.xml`: the structure, with the bytes as they are in the message.
- `x_decoded.xml`: the structure, with decoded contents. The contents are in files such as `x_decoded_1_2.bin`.

The names and addresses in these messages are published in those projects.
Every other example of this repository uses `example.org` and `example.com`.

The private keys in `dkimpy/` are published for tests. Never use them for anything else.
