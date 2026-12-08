"""Tests for parse_avrdis on synthetic listings."""

from __future__ import annotations

import pytest

from avrdys.parser import parse_avrdis
from avrdys.program import Comment, Instruction, Undecoded


def parse(text: str):
    return parse_avrdis(text)


class TestBasicParsing:
    def test_simple_instruction(self):
        p = parse("C:00086 9100 lds r16, 0x7A\n")
        assert len(p) == 1
        inst = next(iter(p))
        assert inst.mnemonic == "lds"
        assert inst.words == [0x9100]

    def test_labels_forward_and_backward(self):
        text = (
            "C:00144 D4FB         rcall L194\n"
            "C:00146 9508         ret\n"
            "C:00B3C DCFD L194:   rcall L67\n"
            "C:00B3E 9508         ret\n"
            "C:00B40 CFFC         rjmp L67\n"
            "C:00B42 9508 L67:    ret\n"
        )
        p = parse(text)
        assert p.label_address("L194") == 0xB3C
        target, inst = p.instr_reference(0x144)
        assert target == 0xB3C
        assert inst.mnemonic == "rcall"

    def test_multiword_instruction_merges_continuation(self):
        text = (
            "C:00000 940C         jmp Lreset ; Reset\n"
            "C:00002 2526\n"
            "C:00004 9508         ret\n"
            "C:00100 9508 Lreset: ret\n"
        )
        p = parse(text)
        assert p.label_address("Lreset") == 0x100
        jmp = p.instruction_at(0x00)
        assert jmp.size == 4
        assert jmp.words == [0x940C, 0x2526]
        assert p[0x02] is None  # continuation word is not a separate object
        assert isinstance(p.instruction_at(0x04), Instruction)

    def test_address_contiguity(self):
        text = (
            "C:00000 940C         jmp Lreset\n"
            "C:00002 2526\n"
            "C:00004 9508         ret\n"
        )
        p = parse(text)
        expected = 0x00
        for entry in p.items():
            assert entry.address == expected
            expected += getattr(entry.obj, "size")


class TestComments:
    def test_inline_comment(self):
        p = parse("C:00086 9100 lds r16, 0x7A ; ADCSRA\n")
        comments = list(p.comments())
        assert len(comments) == 1
        assert comments[0].string == "ADCSRA"
        assert comments[0].inline is True

    def test_standalone_comment_attached_to_next_object(self):
        text = (
            "; header comment\n"
            "C:00000 0000 nop\n"
            "; between\n"
            "C:00002 0000 nop\n"
        )
        p = parse(text)
        comments = list(p.comments())
        assert [c.string for c in comments] == ["header comment", "between"]
        assert all(c.inline is False for c in comments)
        # Standalone comments are placed at the address of the next object.
        assert p.objects[0].address == 0x00
        assert p.objects[1].address == 0x00

    def test_trailing_comment(self):
        p = parse("C:00000 0000 nop\n; the end\n")
        (comment,) = list(p.comments())
        assert comment.string == "the end"
        assert comment.inline is False


class TestUndecoded:
    def test_unknown_mnemonic_becomes_undecoded(self):
        p = parse("C:00070 000A frobnicate r1\n")
        entry = p[0x70]
        assert isinstance(entry.obj, Undecoded)
        assert entry.obj.data == b"\x0a\x00"  # little-endian
        assert any("unknown mnemonic" in w for w in p.warnings)

    def test_adjacent_undecoded_lines_combined(self):
        text = "C:00070 000A .dw\nC:00072 1F72 .dw\nC:00074 9508 ret\n"
        p = parse(text)
        undecoded = [e for e in p.items() if isinstance(e.obj, Undecoded)]
        assert len(undecoded) == 1
        assert undecoded[0].address == 0x70
        assert undecoded[0].obj.data == b"\x0a\x00\x72\x1f"
        assert undecoded[0].obj.size == 4

    def test_combining_stops_at_decodable_line(self):
        text = "C:00070 000A .dw\nC:00072 9508 ret\nC:00074 000B .dw\n"
        p = parse(text)
        undecoded = [e for e in p.items() if isinstance(e.obj, Undecoded)]
        assert len(undecoded) == 2
        assert [u.address for u in undecoded] == [0x70, 0x74]

    def test_gap_prevents_combining(self):
        text = "C:00070 000A .dw\nC:00076 000B .dw\n"
        p = parse(text)
        undecoded = [e for e in p.items() if isinstance(e.obj, Undecoded)]
        assert len(undecoded) == 2

    def test_malformed_operand_becomes_undecoded_with_warning(self):
        # Real line from examples/listing_example.asm with junk operand.
        p = parse("C:0009C 6100 ori r16, 16 0b(0001 0000) ; set ADIF bit\n")
        assert isinstance(p[0x9C].obj, Undecoded)
        assert any("cannot decode" in w for w in p.warnings)


class TestErrorPolicy:
    def test_unparseable_line_warns_and_continues(self):
        p = parse("C:00000 0000 nop\nthis is garbage\nC:00002 0000 nop\n")
        assert len(p) == 2
        assert any("unparseable" in w for w in p.warnings)

    def test_duplicate_label_raises(self):
        text = "C:00000 0000 x: nop\nC:00002 0000 x: nop\n"
        with pytest.raises(ValueError, match="duplicate label name"):
            parse(text)

    def test_prefix_is_optional(self):
        p = parse("0000 0000 nop\n")
        assert len(p) == 1

    def test_label_on_continuation_line(self):
        text = (
            "C:00000 940C jmp somewhere\n"
            "C:00002 2526 mid:\n"
            "C:00004 9508 ret\n"
        )
        p = parse(text)
        assert p.label_address("mid") == 0x02

    def test_conflicting_continuation_line_keeps_instruction(self):
        # Real pattern from examples/listing_example.asm: a 'lds' is
        # followed by a full instruction line instead of a bare word.
        text = (
            "C:04022 FF07         sbrs r16, 7\n"
            "C:04024 C010         rjmp L1141\n"
            "C:04026 9100         lds r16, 0x500\n"
            "C:04028 0A00\n"
            "C:04040 A701         lds r0, 0x71\n"
            "C:04042 D02D L1141:  rcall L1148\n"
            "C:04044 F041         breq L1142\n"
            "C:04046 9508 L1142:  ret\n"
            "C:04048 9508 L1148:  ret\n"
        )
        p = parse(text)
        # The conflicting line must survive as its own instruction.
        rcall = p.instruction_at(0x4042)
        assert rcall is not None and rcall.mnemonic == "rcall"
        # ... and the rjmp target resolves to it.
        target, inst = p.instr_reference(0x4024)
        assert target == 0x4042
        assert inst is rcall
        assert any("expected continuation word" in w for w in p.warnings)
