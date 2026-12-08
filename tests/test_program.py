"""Tests for the Program container."""

from __future__ import annotations

import pytest

from avrdys.instructions import instruction_by_mnemonic
from avrdys.program import (
    AddressedObject,
    Comment,
    Instruction,
    Label,
    Program,
    Undecoded,
)


def make_inst(mnemonic: str, *operand_text: str, words: list[int] | None = None):
    text = ", ".join(operand_text)
    inst = instruction_by_mnemonic(mnemonic).from_text(text, lambda name: 0)
    inst.words = words if words is not None else [0]
    return inst


@pytest.fixture()
def program() -> Program:
    p = Program()
    p.add(0x00, make_inst("ldi", "r16", "250"))
    p.add(0x02, make_inst("rjmp", "0x00", words=[0xC0FD]))
    p.add(0x04, make_inst("nop"))
    p.add(0x06, Undecoded(bytes([0x0A, 0x00, 0x72, 0x1F])))
    return p


class TestLabels:
    def test_add_and_lookup(self):
        p = Program()
        p.add_label(0x86, "Fadcr")
        assert p.label_address("Fadcr") == 0x86
        assert p.labels == [Label(address=0x86, name="Fadcr")]

    def test_add_label_object(self):
        p = Program()
        p.add_label(Label(address=0x10, name="x"))
        assert p.label_address("x") == 0x10

    def test_duplicate_name_rejected(self):
        p = Program()
        p.add_label(0x10, "x")
        with pytest.raises(ValueError, match="duplicate label name"):
            p.add_label(0x20, "x")

    def test_duplicate_address_rejected(self):
        p = Program()
        p.add_label(0x10, "x")
        with pytest.raises(ValueError, match="already labelled"):
            p.add_label(0x10, "y")

    def test_unknown_label_raises(self):
        with pytest.raises(KeyError):
            Program().label_address("nope")


class TestLookup:
    def test_by_address(self, program):
        entry = program[0x00]
        assert isinstance(entry, AddressedObject)
        assert isinstance(entry.obj, Instruction)

    def test_out_of_scope_raises(self, program):
        with pytest.raises(IndexError):
            program[0x1000]
        with pytest.raises(IndexError):
            program[-1]

    def test_multiword_second_word_is_none(self):
        p = Program()
        p.add(0x00, make_inst("jmp", "0x86", words=[0x940C, 0x0043]))
        assert p[0x00].obj.size == 4
        assert p[0x02] is None  # second word

    def test_mid_undecoded_returns_rest(self, program):
        entry = program[0x08]  # middle of the 4-byte Undecoded at 0x06
        assert entry.address == 0x08
        assert isinstance(entry.obj, Undecoded)
        assert entry.obj.data == bytes([0x72, 0x1F])
        assert entry.obj.size == 2

    def test_by_label(self, program):
        program.add_label(0x04, "L3")
        entry = program["L3"]
        assert entry.address == 0x04

    def test_by_unknown_label_raises(self, program):
        with pytest.raises(KeyError):
            program["nope"]

    def test_instruction_at(self, program):
        assert isinstance(program.instruction_at(0x00), Instruction)
        assert program.instruction_at(0x03) is None


class TestIteration:
    def test_iter_yields_instructions_only(self, program):
        objs = list(program)
        assert len(objs) == 3  # ldi, rjmp, nop; not the Undecoded
        assert all(isinstance(o, Instruction) for o in objs)

    def test_items_yields_everything(self, program):
        assert len(list(program.items())) == 4

    def test_comments_iterator(self):
        p = Program()
        p.add(0x00, make_inst("nop"))
        p.add(0x00, Comment(string="hi", inline=True))
        p.add(0x02, Comment(string="there", inline=False))
        assert [c.string for c in p.comments()] == ["hi", "there"]
        assert [c.inline for c in p.comments()] == [True, False]

    def test_len_counts_instructions(self, program):
        assert len(program) == 3


class TestInstrReference:
    def test_static_reference(self):
        p = Program()
        p.add(0x00, make_inst("nop"))
        p.add(0x02, make_inst("rjmp", "0x00", words=[0xC0FD]))
        target, inst = p.instr_reference(0x02)
        assert target == 0x00
        assert isinstance(inst, Instruction)
        assert inst.mnemonic == "nop"

    def test_indirect_reference(self):
        p = Program()
        p.add(0x00, make_inst("ijmp"))
        assert p.instr_reference(0x00) == ("Z", None)

    def test_no_reference(self):
        p = Program()
        p.add(0x00, make_inst("ldi", "r16", "1"))
        assert p.instr_reference(0x00) is None

    def test_non_instruction_address(self):
        p = Program()
        p.add(0x00, Undecoded(b"\x00\x00"))
        assert p.instr_reference(0x00) is None

    def test_reference_to_undecoded_has_no_instruction(self):
        p = Program()
        p.add(0x00, Undecoded(b"\x00\x00"))
        p.add(0x02, make_inst("rjmp", "0x00", words=[0xC0FD]))
        target, inst = p.instr_reference(0x02)
        assert target == 0x00
        assert inst is None

    def test_dangling_reference_propagates(self):
        p = Program()
        p.add(0x00, make_inst("rjmp", "0x1234", words=[0xC000]))
        with pytest.raises(IndexError):
            p.instr_reference(0x00)
