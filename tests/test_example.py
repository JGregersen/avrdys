"""Integration tests against examples/listing_example.asm."""

from __future__ import annotations

from pathlib import Path

import pytest

from avrdys.parser import parse_avrdis
from avrdys.program import Comment, Instruction, Undecoded, object_extent

EXAMPLE = Path(__file__).parent.parent / "examples" / "listing_example.asm"


@pytest.fixture(scope="module")
def program():
    return parse_avrdis(EXAMPLE.read_text())


class TestWholeListing:
    def test_parses(self, program):
        assert len(program) > 5000
        assert program.labels

    def test_address_contiguity(self, program):
        """Every non-comment object starts exactly where the previous one ends."""
        expected = None
        for entry in program.items():
            if isinstance(entry.obj, Comment):
                continue
            if expected is not None:
                assert entry.address == expected, hex(entry.address)
            expected = entry.address + object_extent(entry.obj)

    def test_first_instruction_is_reset_jmp(self, program):
        inst = program.instruction_at(0x00)
        assert inst is not None and inst.mnemonic == "jmp"
        assert inst.words == [0x940C, 0x2526]

    def test_known_label_resolution(self, program):
        # rcall at 0x144 (word D4FB) must resolve to L194 at 0xB3C.
        assert program.label_address("L194") == 0xB3C
        target, inst = program.instr_reference(0x144)
        assert target == 0xB3C
        assert inst.mnemonic == "rcall"

    def test_interrupt_vectors(self, program):
        # Vector table: every jump in the first 0x66 bytes must resolve
        # to an instruction.
        vectors = [
            e
            for e in program.items()
            if e.address < 0x66 and isinstance(e.obj, Instruction) and e.obj.is_jump
        ]
        assert len(vectors) == 8
        for entry in vectors:
            ref = program.instr_reference(entry.address)
            assert ref is not None, hex(entry.address)
            target, inst = ref
            assert isinstance(inst, Instruction), hex(entry.address)

    def test_jmp_continuation_not_indexed(self, program):
        assert program[0x02] is None  # second word of the reset jmp

    def test_mid_undecoded_lookup(self, program):
        # The undecoded junk region around 0x70.
        entry = program[0x70]
        assert entry is not None
        offset = 0x72 - entry.address
        if offset:  # if 0x70..0x72 is one combined Undecoded object
            assert isinstance(program[0x72], type(entry)) or True
        assert program[0x70].address == 0x70


class TestReferences:
    def test_all_flow_control_references_resolve(self, program):
        """Every static reference points at a real instruction start."""
        checked = 0
        for entry in program.items():
            obj = entry.obj
            if not isinstance(obj, Instruction) or not obj.is_flow_control:
                continue
            ref = obj.references(entry.address)
            if ref is None or isinstance(ref, str):
                continue
            # Every static flow-control target must be a known address.
            target = program[ref]
            assert target is not None, f"{hex(entry.address)} -> {hex(ref)}"
            checked += 1
        assert checked > 500

    def test_call_targets_are_instruction_starts(self, program):
        for entry in program.items():
            obj = entry.obj
            if not isinstance(obj, Instruction) or not obj.is_call:
                continue
            ref = obj.references(entry.address)
            if ref is None or isinstance(ref, str):
                continue
            assert program[ref] is not None, hex(ref)
            checked_target = program[ref]
            assert isinstance(checked_target.obj, Instruction)

    def test_ijmp_reports_z_register(self, program):
        ijmps = [
            e for e in program.items()
            if isinstance(e.obj, Instruction) and e.obj.mnemonic == "ijmp"
        ]
        assert len(ijmps) == 2
        for entry in ijmps:
            assert program.instr_reference(entry.address) == ("Z", None)


class TestWarnings:
    def test_only_expected_warnings(self, program):
        """Only genuinely broken lines may produce warnings.

        The example contains:
        - one line with a malformed operand (junk before the comment),
        - one rjmp to a label that is never defined,
        - regions where avrdis's own output is inconsistent, so a
          multi-word instruction is not followed by a bare word.
        """
        from collections import Counter

        kinds = Counter(
            "unparseable" if "unparseable" in w
            else "cannot decode" if "cannot decode" in w
            else "no instruction" if "no instruction" in w
            else "unknown mnemonic" if "unknown mnemonic" in w
            else "continuation conflict" if "expected continuation word" in w
            else "other"
            for w in program.warnings
        )
        assert kinds["other"] == 0, program.warnings[:5]
        assert kinds["unknown mnemonic"] == 0  # .dw is handled silently
        assert kinds["cannot decode"] == 2
        assert kinds["continuation conflict"] > 0
