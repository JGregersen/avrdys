"""Tests for the instruction model, registry and reference resolution."""

import pytest

from avrdys.arguments import (
    Immediate,
    PointerRegister,
    ProgAddress,
    Register,
    RelProgAddr,
    SRAMAddress,
)
from avrdys.instructions import (
    Instruction,
    _INSTRUCTIONS,
    avrinstruction,
    instruction_by_mnemonic,
    mnemonic_map,
    operand_error,
)

RESOLVE = {"Lreset": 0x00, "L194": 0xB3C, "Sadw": 0x90, "L3": 0xB4}


class TestRegistry:
    def test_registry_not_empty(self):
        assert len(_INSTRUCTIONS) >= 50

    def test_lookup(self):
        assert instruction_by_mnemonic("jmp") is not None
        assert instruction_by_mnemonic("JMP") is instruction_by_mnemonic("jmp")
        assert instruction_by_mnemonic("nosuchmnemonic") is None

    def test_mnemonic_map_unique(self):
        mapping = mnemonic_map()
        assert len(mapping) == len(_INSTRUCTIONS)

    def test_decorator_requires_mnemonic(self):
        with pytest.raises(ValueError):
            avrinstruction(type("Broken", (Instruction,), {}))


class TestStaticProperties:
    def test_categories(self):
        jmp = instruction_by_mnemonic("jmp")
        call = instruction_by_mnemonic("call")
        rcall = instruction_by_mnemonic("rcall")
        brne = instruction_by_mnemonic("brne")
        ret = instruction_by_mnemonic("ret")
        nop = instruction_by_mnemonic("nop")

        assert jmp.is_jump and jmp.is_flow_control
        assert call.is_call and call.is_flow_control
        assert rcall.is_call and rcall.is_flow_control
        assert brne.is_branch and brne.is_flow_control
        assert ret.is_returning and ret.is_flow_control
        assert not nop.is_flow_control
        assert not (nop.is_call or nop.is_jump or nop.is_branch or nop.is_returning)

    def test_sizes(self):
        assert instruction_by_mnemonic("jmp").size == 4
        assert instruction_by_mnemonic("call").size == 4
        assert instruction_by_mnemonic("lds").size == 4
        assert instruction_by_mnemonic("sts").size == 4
        assert instruction_by_mnemonic("rjmp").size == 2
        assert instruction_by_mnemonic("nop").size == 2

    def test_flow_control_derived(self):
        # is_flow_control must not be inherited from the base but derived.
        for cls in _INSTRUCTIONS:
            expected = cls.is_call or cls.is_jump or cls.is_branch or cls.is_returning
            assert cls.is_flow_control == expected, cls.__name__


class TestFromText:
    def test_jmp(self):
        inst = instruction_by_mnemonic("jmp").from_text("Lreset", RESOLVE.get)
        assert inst.args == (ProgAddress(label="Lreset", address=0x00),)

    def test_rcall(self):
        inst = instruction_by_mnemonic("rcall").from_text("L194", RESOLVE.get)
        assert inst.args == (RelProgAddr(label="L194", target=0xB3C),)

    def test_ldi(self):
        inst = instruction_by_mnemonic("ldi").from_text("r16, 250", RESOLVE.get)
        assert inst.args == (Register(low=16), Immediate(value=250))

    def test_lds(self):
        inst = instruction_by_mnemonic("lds").from_text("r16, 0x7A", RESOLVE.get)
        assert inst.args == (Register(low=16), SRAMAddress(address=0x7A))

    def test_ldd(self):
        inst = instruction_by_mnemonic("ldd").from_text("r10, Y+10", RESOLVE.get)
        assert inst.args == (Register(low=10), PointerRegister(reg="Y", q=10))

    def test_st_pre_dec(self):
        inst = instruction_by_mnemonic("st").from_text("-X, r16", RESOLVE.get)
        assert inst.args == (PointerRegister(reg="X", pre_dec=True), Register(low=16))

    def test_movw(self):
        inst = instruction_by_mnemonic("movw").from_text("r17:r16, r1:r0", RESOLVE.get)
        assert inst.args == (
            Register(low=16, high=17),
            Register(low=0, high=1),
        )

    def test_nop(self):
        inst = instruction_by_mnemonic("nop").from_text("", RESOLVE.get)
        assert inst.args == ()

    def test_nop_rejects_operands(self):
        with pytest.raises(operand_error):
            instruction_by_mnemonic("nop").from_text("r16", RESOLVE.get)

    def test_operand_count_mismatch(self):
        with pytest.raises(operand_error):
            instruction_by_mnemonic("ldi").from_text("r16", RESOLVE.get)

    def test_unknown_label_raises_keyerror(self):
        with pytest.raises(KeyError):
            instruction_by_mnemonic("rjmp").from_text("Nope", RESOLVE.get)


class TestReferences:
    def test_static_relative(self):
        rcall = instruction_by_mnemonic("rcall").from_text("L194", RESOLVE.get)
        assert rcall.references(0x144) == 0xB3C

    def test_static_absolute(self):
        jmp = instruction_by_mnemonic("jmp").from_text("Lreset", RESOLVE.get)
        assert jmp.references(0x00) == 0x00

    def test_indirect(self):
        ijmp = instruction_by_mnemonic("ijmp").from_text("", RESOLVE.get)
        assert ijmp.references(0x100) == "Z"
        icall = instruction_by_mnemonic("icall").from_text("", RESOLVE.get)
        assert icall.references(0x100) == "Z"

    def test_no_reference(self):
        ldi = instruction_by_mnemonic("ldi").from_text("r16, 250", RESOLVE.get)
        assert ldi.references(0x100) is None
        ret = instruction_by_mnemonic("ret").from_text("", RESOLVE.get)
        assert ret.references(0x100) is None
