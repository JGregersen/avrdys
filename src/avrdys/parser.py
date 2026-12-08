"""Parser for avrdis listing output.

``parse_avrdis`` turns the listing format

    C:00086 9100 Fadcr:  lds r16, 0x7A ; comment
    C:00088 007A

into a :class:`~avrdys.program.Program`.  Everything after a
semicolon is a comment; the prefix (``C:`` by default) is accepted but
not interpreted; addresses and values are hexadecimal.

Parsing policy:

* Unknown mnemonics and unparseable operands become ``Undecoded``
  data, and a warning is recorded in ``Program.warnings`` -- a single
  malformed line never aborts the parse.
* Adjacent undecoded lines are combined into one ``Undecoded`` object.
* Multi-word instructions (``jmp``, ``call``, ``lds``, ``sts``)
  consume their continuation lines (bare ``<addr> <word>`` lines).
* Labels are collected in a first pass, so forward references resolve.
"""

from __future__ import annotations

import re
from dataclasses import dataclass

from .instructions import Instruction, instruction_by_mnemonic, operand_error
from .program import AddressedObject, Comment, Program, Undecoded

__all__ = ["parse_avrdis"]

# One code line of the listing:
#   [prefix] <hex addr> <hex word> [label:] [instruction text]
_LINE_RE = re.compile(
    r"^(?:(?P<prefix>\w+):)?\s*(?P<addr>[0-9A-Fa-f]+)\s+(?P<word>[0-9A-Fa-f]{1,4})"
    r"(?:\s+(?P<label>[A-Za-z0-9_-]+):)?(?:\s+(?P<text>\S.*?))?\s*$"
)


@dataclass
class _Line:
    """Classified source line."""

    lineno: int
    comment: str | None  # comment text, if any
    addr: int | None = None  # None for comment-only / blank lines
    word: int | None = None
    label: str | None = None
    text: str | None = None  # instruction text without comment


def _classify(line: str, lineno: int) -> _Line:
    comment = None
    code = line
    semi = line.find(";")
    if semi != -1:
        code = line[:semi]
        comment = line[semi + 1 :].strip()
        if comment == "":
            comment = None
    m = _LINE_RE.match(code.strip())
    if m is None:
        info = _Line(lineno=lineno, comment=comment)
        if code.strip():
            info.text = code.strip()  # unparseable; reported as warning
        return info
    return _Line(
        lineno=lineno,
        comment=comment,
        addr=int(m.group("addr"), 16),
        word=int(m.group("word"), 16),
        label=m.group("label"),
        text=m.group("text"),
    )


def parse_avrdis(text: str) -> Program:
    """Parse avrdis listing output into a :class:`Program`.

    Raises ValueError on duplicate labels; everything else is handled
    leniently and reported through ``Program.warnings``.
    """
    lines = [_classify(line, i) for i, line in enumerate(text.splitlines(), 1)]

    program = Program()

    # Pass 1: collect labels so that forward references resolve.
    for info in lines:
        if info.label is not None:
            program.add_label(info.addr, info.label)

    # Pass 2: build the program objects.
    resolver = program.label_address
    pending_comments: list[Comment] = []

    def flush_comments(addr: int) -> None:
        for comment in pending_comments:
            program.add(addr, comment)
        pending_comments.clear()

    def add_undecoded(addr: int, word: int, reason: str) -> None:
        data = bytes((word & 0xFF, (word >> 8) & 0xFF))
        last = program.objects[-1] if program.objects else None
        if (
            last is not None
            and isinstance(last.obj, Undecoded)
            and last.address + last.obj.size == addr
        ):
            last.obj.data = last.obj.data + data  # combine adjacent lines
        else:
            program.add(addr, Undecoded(data))
        if reason is not None:
            program.warnings.append(reason)

    pending_words = 0  # remaining continuation words of a multi-word instruction
    pending_instr: Instruction | None = None
    pending_instr_start = 0
    pending_next_addr = 0

    for info in lines:
        if info.addr is None:
            # Blank or comment-only line.
            if info.comment is not None:
                pending_comments.append(Comment(string=info.comment, inline=False))
            elif info.text is not None:
                program.warnings.append(
                    f"line {info.lineno}: unparseable line: {info.text!r}"
                )
            continue

        assert info.word is not None
        addr, word = info.addr, info.word

        if pending_words > 0:
            # Continuation word of a multi-word instruction.
            assert pending_instr is not None
            if info.text is not None:
                # The listing contradicts the instruction size: a line
                # carrying instruction text is a new instruction, not a
                # continuation word.  Leave the pending instruction
                # truncated (its extent is the words collected so far)
                # and parse this line normally.
                program.warnings.append(
                    f"line {info.lineno}: expected continuation word at "
                    f"0x{pending_next_addr:X}, found instruction text"
                )
                pending_words = 0
                pending_instr = None
            else:
                if addr != pending_next_addr:
                    program.warnings.append(
                        f"line {info.lineno}: expected continuation word at "
                        f"0x{pending_next_addr:X}, found 0x{addr:X}"
                    )
                pending_instr.words.append(word)
                pending_words -= 1
                pending_next_addr = addr + 2
                if info.comment is not None:
                    program.add(
                        pending_instr_start, Comment(string=info.comment, inline=True)
                    )
                continue

        def finish_object(instruction: Instruction | Undecoded, reason: str | None):
            flush_comments(addr)
            if isinstance(instruction, Undecoded):
                add_undecoded(addr, word, reason)
            else:
                program.add(addr, instruction)
            if info.comment is not None:
                program.add(addr, Comment(string=info.comment, inline=True))

        if info.text is None:
            # Bare data word.
            finish_object(
                Undecoded(bytes(2)),
                f"line {info.lineno}: no instruction at 0x{addr:X}",
            )
            continue

        parts = info.text.split(None, 1)
        mnemonic, operand_text = parts[0], (parts[1] if len(parts) > 1 else "")
        if mnemonic == ".dw":
            # avrdis prints undecodable data as ".dw <value>"; the value
            # is already in the word column, so no warning is needed.
            finish_object(Undecoded(bytes(2)), None)
            continue
        cls = instruction_by_mnemonic(mnemonic)
        if cls is None:
            finish_object(
                Undecoded(bytes(2)),
                f"line {info.lineno}: unknown mnemonic {mnemonic!r} at 0x{addr:X}",
            )
            continue

        try:
            instruction = cls.from_text(operand_text, resolver)
            instruction.words.append(word)
        except (operand_error, KeyError, ValueError) as exc:
            finish_object(
                Undecoded(bytes(2)),
                f"line {info.lineno}: cannot decode {mnemonic!r} at "
                f"0x{addr:X}: {exc}",
            )
            continue

        finish_object(instruction, None)
        if cls.size > 2:
            pending_instr = instruction
            pending_instr_start = addr
            pending_words = cls.size // 2 - 1
            pending_next_addr = addr + 2

    # Trailing standalone comments.
    if program.objects:
        last = program.objects[-1]
        flush_comments(last.address + getattr(last.obj, "size", 0))
    else:
        flush_comments(0)

    return program
