"""Tests for the operand (argument) classes."""

import pytest

from avrdys.arguments import (
    BitIndex,
    Immediate,
    IOAddress,
    PointerRegister,
    ProgAddress,
    Register,
    RelProgAddr,
    SRAMAddress,
)


class TestRegister:
    def test_single(self):
        assert str(Register(low=16)) == "r16"

    def test_range(self):
        assert str(Register(low=16, high=17)) == "r17:r16"
        assert Register(low=16, high=17).is_range

    def test_parse_single(self):
        assert Register.from_text("r4") == Register(low=4)

    def test_parse_range(self):
        assert Register.from_text("r25:r24") == Register(low=24, high=25)

    def test_parse_rejects_garbage(self):
        with pytest.raises(ValueError):
            Register.from_text("X+")
        with pytest.raises(ValueError):
            Register.from_text("r32")

    def test_invalid_range_order(self):
        with pytest.raises(ValueError):
            Register(low=17, high=16)


class TestImmediate:
    def test_decimal(self):
        assert str(Immediate(value=250)) == "250"

    def test_hex(self):
        assert str(Immediate(value=0x7A, radix=16)) == "0x7A"

    def test_parse_decimal(self):
        assert Immediate.from_text("250") == Immediate(value=250)

    def test_parse_hex(self):
        assert Immediate.from_text("0x1F") == Immediate(value=0x1F, radix=16)

    def test_parse_negative(self):
        assert Immediate.from_text("-5").value == -5

    def test_parse_rejects_junk(self):
        with pytest.raises(ValueError):
            Immediate.from_text("16 0b(0001 0000)")


class TestBitIndex:
    def test_str_and_parse(self):
        assert str(BitIndex.from_text("4")) == "4"
        assert BitIndex.from_text("7") == BitIndex(index=7)

    def test_range_check(self):
        with pytest.raises(ValueError):
            BitIndex(index=8)
        with pytest.raises(ValueError):
            BitIndex.from_text("9")


class TestProgAddress:
    def test_label_str(self):
        assert str(ProgAddress(label="Lreset")) == "Lreset"

    def test_address_str(self):
        assert str(ProgAddress(address=0x86)) == "0x86"

    def test_parse_label_uses_resolver(self):
        pa = ProgAddress.from_text("Lreset", lambda name: 0x42)
        assert pa == ProgAddress(label="Lreset", address=0x42)

    def test_parse_hex(self):
        assert ProgAddress.from_text("0x86", lambda name: 0) == ProgAddress(
            address=0x86
        )

    def test_needs_something(self):
        with pytest.raises(ValueError):
            ProgAddress()


class TestRelProgAddr:
    def test_resolve_from_target(self):
        assert RelProgAddr(target=0xB3C).resolve(0x144) == 0xB3C

    def test_resolve_from_offset(self):
        # rcall at 0x144 with word D4FB: offset 0x4FB -> target 0xB3C
        assert RelProgAddr(offset=0x4FB).resolve(0x144) == 0xB3C

    def test_negative_offset(self):
        # offset -1 (one word backwards from the next instruction) jumps
        # to the instruction itself.
        assert RelProgAddr(offset=-1).resolve(0x96) == 0x96

    def test_str_prefers_label(self):
        assert str(RelProgAddr(label="L3", target=0xB4)) == "L3"

    def test_str_from_target(self):
        assert str(RelProgAddr(target=0xB4)) == "0xB4"

    def test_parse_label(self):
        ra = RelProgAddr.from_text("Sadw", lambda name: 0x90)
        assert ra.label == "Sadw" and ra.target == 0x90


class TestPointerRegister:
    @pytest.mark.parametrize(
        "text,expected",
        [
            ("X", PointerRegister(reg="X")),
            ("-X", PointerRegister(reg="X", pre_dec=True)),
            ("X+", PointerRegister(reg="X", post_inc=True)),
            ("Y", PointerRegister(reg="Y")),
            ("Y+", PointerRegister(reg="Y", post_inc=True)),
            ("-Y", PointerRegister(reg="Y", pre_dec=True)),
            ("Z+", PointerRegister(reg="Z", post_inc=True)),
            ("Y+10", PointerRegister(reg="Y", q=10)),
            ("Z+63", PointerRegister(reg="Z", q=63)),
        ],
    )
    def test_roundtrip(self, text, expected):
        assert PointerRegister.from_text(text) == expected
        assert str(expected) == text

    def test_x_rejects_displacement(self):
        with pytest.raises(ValueError):
            PointerRegister(reg="X", q=4)
        with pytest.raises(ValueError):
            PointerRegister.from_text("X+4")

    def test_conflicting_modes(self):
        with pytest.raises(ValueError):
            PointerRegister(reg="Y", pre_dec=True, post_inc=True)

    def test_q_range(self):
        with pytest.raises(ValueError):
            PointerRegister(reg="Y", q=64)


class TestIOAndSRAM:
    def test_io(self):
        assert str(IOAddress(address=0x3F)) == "0x3F"
        assert IOAddress.from_text("0x3F") == IOAddress(address=0x3F)

    def test_io_range(self):
        with pytest.raises(ValueError):
            IOAddress(address=0x40)

    def test_sram(self):
        assert str(SRAMAddress(address=0x7A)) == "0x7A"
        assert SRAMAddress.from_text("0x7A") == SRAMAddress(address=0x7A)

    def test_sram_range(self):
        with pytest.raises(ValueError):
            SRAMAddress(address=0x10000)
