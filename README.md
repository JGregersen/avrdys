Disassembly and reverse engineering tools for AVR architecture

Inspired by imrehorvath/avrdis

## Listing file specification
This is compiled from the output of avrdis.
Each line can contain some data indicated by a address prefix (default "C:").
Lines can also contain comments. Everything after a semicolon is a comment.
If a line contains data it is in this format:
<prefix><address> <value> <label> <decoded value>
If das is not or cannot be decoded, <decoded value> is ".dw <value>".
Address and value are represented in hexadecimal format.
The label section has a fixed width by default (as anything before it as well),
resulting in the decoded values to be aligned. Thoug strongly recommended, a
fixed width is not required. The label is followed by a colon (:). There must
be at least one space character between the colon and the instruction.
A label can be any combination of letters, numbers, dashes and underscores.