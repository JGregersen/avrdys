"""Operand (argument) representation for AVR instructions.

Every operand appearing in an instruction is modelled as a subclass of
:class:`InstructionArgument`.  Each class knows how to

* render itself as the textual representation used in avrdis listings
  (``__str__``), and
* parse such a textual representation back into an instance
  (``from_text``).

Only :class:`ProgAddress` and :class:`RelProgAddr` need a *resolver*
callable (label name -> address) because listings reference program
addresses by label, and labels may be defined after their use.
"""

from __future__ import annotations

import re
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import Callable

__all__ = [
    "InstructionArgument",
    "Register",
    "Immediate",
    "BitIndex",
    "ProgAddress",
    "RelProgAddr",
    "PointerRegister",
    "IOAddress",
    "SRAMAddress",
]

Resolver = Callable[[str], int]


class InstructionArgument(ABC):
    """Base class of all instruction operands."""

    @abstractmethod
    def __str__(self) -> str:
        """Return the assembler representation of this argument."""


@dataclass(frozen=True)
class Register(InstructionArgument):
    """A single register (``r16``) or a register pair range (``r17:r16``).

    Ranges are always stored as ``high:low`` matching the assembler
    notation, e.g. ``r25:r24`` is ``Register(low=24, high=25)``.
    """

    low: int
    high: int | None = None

    def __post_init__(self) -> None:
        if not 0 <= self.low <= 31:
            raise ValueError(f"invalid register number: r{self.low}")
        if self.high is not None and not self.low < self.high <= 31:
            raise ValueError(f"invalid register range: r{self.high}:r{self.low}")

    @property
    def is_range(self) -> bool:
        return self.high is not None

    def __str__(self) -> str:
        if self.high is None:
            return f"r{self.low}"
        return f"r{self.high}:r{self.low}"

    @classmethod
    def from_text(cls, text: str) -> "Register":
        m = re.fullmatch(r"r(\d+)(?::r(\d+))?", text.strip().lower())
        if m is None:
            raise ValueError(f"not a valid register: {text!r}")
        if m.group(2) is not None:
            # Notation is high:low, e.g. "r25:r24".
            return cls(low=int(m.group(2)), high=int(m.group(1)))
        return cls(low=int(m.group(1)))


@dataclass(frozen=True)
class Immediate(InstructionArgument):
    """An immediate constant.

    ``radix`` records how the constant was written in the source
    listing (10 or 16) so that ``__str__`` reproduces it faithfully;
    values parsed from binary default to decimal.
    """

    value: int
    radix: int = 10

    def __post_init__(self) -> None:
        if self.radix not in (10, 16):
            raise ValueError(f"unsupported radix: {self.radix}")

    def __str__(self) -> str:
        if self.radix == 16:
            return f"0x{self.value:X}"
        return str(self.value)

    @classmethod
    def from_text(cls, text: str) -> "Immediate":
        t = text.strip()
        if t.lower().startswith("0x"):
            return cls(value=int(t, 16), radix=16)
        if re.fullmatch(r"-?\d+", t):
            return cls(value=int(t, 10), radix=10)
        raise ValueError(f"not a valid immediate: {text!r}")


@dataclass(frozen=True)
class BitIndex(InstructionArgument):
    """A bit number, as used by ``sbrs``, ``bst``, ``sbi`` and friends."""

    index: int

    def __post_init__(self) -> None:
        if not 0 <= self.index <= 7:
            raise ValueError(f"bit index out of range: {self.index}")

    def __str__(self) -> str:
        return str(self.index)

    @classmethod
    def from_text(cls, text: str) -> "BitIndex":
        t = text.strip()
        if not re.fullmatch(r"\d+", t):
            raise ValueError(f"not a valid bit index: {text!r}")
        return cls(index=int(t))


@dataclass(frozen=True)
class ProgAddress(InstructionArgument):
    """An absolute program (flash) address, e.g. the target of ``jmp``.

    Listings reference addresses by label; ``address`` is filled in by
    the parser once the label is known.  Exactly one of ``address`` /
    ``label`` is normally set; if both are set they must agree.
    """

    address: int | None = None
    label: str | None = None

    def __post_init__(self) -> None:
        if self.address is None and self.label is None:
            raise ValueError("ProgAddress needs an address or a label")
        if self.address is not None and self.address < 0:
            raise ValueError(f"negative address: {self.address}")

    def __str__(self) -> str:
        if self.label is not None:
            return self.label
        assert self.address is not None
        return f"0x{self.address:X}"

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "ProgAddress":
        t = text.strip()
        if t.lower().startswith("0x"):
            return cls(address=int(t, 16))
        address = resolver(t)
        if address is None:
            raise KeyError(t)
        return cls(label=t, address=address)


@dataclass(frozen=True)
class RelProgAddr(InstructionArgument):
    """A relative program address, e.g. the target of ``rjmp``/``rcall``.

    ``target`` is the absolute byte address of the referenced
    instruction (as printed via labels in listings).  ``offset`` is the
    raw signed word offset as encoded in the instruction; the relation
    is ``target == own_addr + 2 + offset * 2``.  At most one of
    ``target``/``offset`` needs to be set; :meth:`resolve` completes
    the missing one.
    """

    label: str | None = None
    target: int | None = None
    offset: int | None = None

    def __post_init__(self) -> None:
        if self.label is None and self.target is None and self.offset is None:
            raise ValueError("RelProgAddr needs a label, target or offset")

    def __str__(self) -> str:
        if self.label is not None:
            return self.label
        if self.target is not None:
            return f"0x{self.target:X}"
        return f".{self.offset * 2 + 2}"  # PC-relative notation

    def resolve(self, own_addr: int) -> int:
        """Return the absolute target address of this reference."""
        if self.target is not None:
            return self.target
        assert self.offset is not None
        return own_addr + 2 + self.offset * 2

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RelProgAddr":
        t = text.strip()
        if t.lower().startswith("0x"):
            return cls(target=int(t, 16))
        target = resolver(t)
        if target is None:
            raise KeyError(t)
        return cls(label=t, target=target)


@dataclass(frozen=True)
class PointerRegister(InstructionArgument):
    """An indirect addressing operand such as ``X``, ``-Y``, ``Z+``, ``Y+q``.

    This never denotes a register *pair* like ``r31:r30`` -- it is the
    addressing-mode notation only.  ``q`` is the displacement used by
    ``ldd``/``std`` (``Y+q``, ``Z+q``).
    """

    reg: str  # "X", "Y" or "Z"
    pre_dec: bool = False  # -X
    post_inc: bool = False  # X+
    q: int | None = None  # Y+q / Z+q

    def __post_init__(self) -> None:
        if self.reg not in ("X", "Y", "Z"):
            raise ValueError(f"invalid pointer register: {self.reg!r}")
        if self.pre_dec and (self.post_inc or self.q is not None):
            raise ValueError(f"conflicting addressing modes in {self!r}")
        if self.post_inc and self.q is not None:
            raise ValueError(f"conflicting addressing modes in {self!r}")
        if self.q is not None:
            if self.reg == "X":
                raise ValueError("X does not support displacement (q)")
            if not 0 <= self.q <= 63:
                raise ValueError(f"displacement out of range: {self.q}")

    def __str__(self) -> str:
        if self.pre_dec:
            return f"-{self.reg}"
        if self.q is not None:
            return f"{self.reg}+{self.q}"
        if self.post_inc:
            return f"{self.reg}+"
        return self.reg

    @classmethod
    def from_text(cls, text: str) -> "PointerRegister":
        t = text.strip()
        m = re.fullmatch(r"-([XYZ])|([XYZ])(\+)?(?:\+(\d+))?", t)
        if m is None:
            raise ValueError(f"not a valid pointer register: {text!r}")
        if m.group(1) is not None:
            return cls(reg=m.group(1), pre_dec=True)
        reg = m.group(2)
        post_inc = m.group(3) is not None
        q = int(m.group(4)) if m.group(4) is not None else None
        return cls(reg=reg, post_inc=post_inc, q=q)


@dataclass(frozen=True)
class IOAddress(InstructionArgument):
    """An I/O register address, as used by ``in``, ``out``, ``sbi``."""

    address: int

    def __post_init__(self) -> None:
        if not 0 <= self.address <= 0x3F:
            raise ValueError(f"I/O address out of range: {self.address}")

    def __str__(self) -> str:
        return f"0x{self.address:X}"

    @classmethod
    def from_text(cls, text: str) -> "IOAddress":
        t = text.strip()
        value = int(t, 16) if t.lower().startswith("0x") else int(t, 10)
        return cls(address=value)


@dataclass(frozen=True)
class SRAMAddress(InstructionArgument):
    """A data-space (SRAM) address, as used by ``lds``/``sts``."""

    address: int

    def __post_init__(self) -> None:
        if not 0 <= self.address <= 0xFFFF:
            raise ValueError(f"SRAM address out of range: {self.address}")

    def __str__(self) -> str:
        return f"0x{self.address:X}"

    @classmethod
    def from_text(cls, text: str) -> "SRAMAddress":
        t = text.strip()
        value = int(t, 16) if t.lower().startswith("0x") else int(t, 10)
        return cls(address=value)
