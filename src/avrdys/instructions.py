"""AVR instruction model.

Each instruction mnemonic is represented by its own subclass of
:class:`Instruction`, registered in ``_INSTRUCTIONS`` by the
:func:`avrinstruction` decorator.  Instructions are *constructed from
the textual operand representation* used in avrdis listings via their
``from_text`` classmethod; shared shapes (two registers, register +
immediate, ...) are implemented by the intermediate group classes.

The listing already contains decoded mnemonics, so decoding from raw
opcode words is out of scope here (that will be the job of a future
``parse_ihex``).
"""

from __future__ import annotations

from typing import ClassVar

from .arguments import (
    BitIndex,
    IOAddress,
    Immediate,
    InstructionArgument,
    PointerRegister,
    ProgAddress,
    Register,
    RelProgAddr,
    Resolver,
    SRAMAddress,
)

__all__ = [
    "Instruction",
    "avrinstruction",
    "instruction_by_mnemonic",
    "mnemonic_map",
    "operand_error",
]


#: Registry of all known instruction classes, filled by the
#: :func:`avrinstruction` decorator.
_INSTRUCTIONS: list[type["Instruction"]] = []


class operand_error(ValueError):
    """An operand could not be parsed from its textual form.

    The parser turns this into an ``Undecoded`` object plus a warning,
    so a malformed line must not abort parsing of a whole listing.
    """


class Instruction:
    """Base class of all AVR instructions.

    Class attributes describe the static properties of the mnemonic;
    instances hold the parsed operands (``args``) and the raw 16-bit
    words as found in the listing (``words``, filled in by the parser,
    first word first).
    """

    mnemonic: ClassVar[str] = ""
    #: Size in bytes as it appears in a program (2 or 4).
    size: ClassVar[int] = 2
    is_call: ClassVar[bool] = False
    is_jump: ClassVar[bool] = False
    is_branch: ClassVar[bool] = False
    is_returning: ClassVar[bool] = False
    #: True if any of is_call/is_jump/is_branch/is_returning is True.
    #: Derived automatically for subclasses; override only with care.
    is_flow_control: ClassVar[bool] = False

    def __init__(self, *args: InstructionArgument) -> None:
        self.args: tuple[InstructionArgument, ...] = args
        #: Raw 16-bit words, first word first.  Filled in by the parser;
        #: empty when the instruction was constructed directly.
        self.words: list[int] = []

    def __init_subclass__(cls, **kwargs: object) -> None:
        super().__init_subclass__(**kwargs)
        if "is_flow_control" not in cls.__dict__:
            cls.is_flow_control = bool(
                cls.is_call or cls.is_jump or cls.is_branch or cls.is_returning
            )

    def references(self, own_addr: int) -> int | str | None:
        """Return the program address this instruction references.

        * ``int`` -- an absolute byte address that could be resolved
          statically.
        * ``str`` -- the reference is only known at run time; the
          string names the register holding the address (e.g. ``"Z"``
          for ``ijmp``/``icall``).
        * ``None`` -- the instruction does not reference a program
          address.

        ``own_addr`` is the address of this instruction, known to the
        owning :class:`~avrdys.program.Program` but not to the
        instruction itself.
        """
        for arg in self.args:
            if isinstance(arg, ProgAddress) and arg.address is not None:
                return arg.address
            if isinstance(arg, RelProgAddr):
                if arg.target is not None or arg.offset is not None:
                    return arg.resolve(own_addr)
        return None

    def __repr__(self) -> str:
        args = ", ".join(str(a) for a in self.args)
        return f"<{type(self).__name__} {self.mnemonic} {args}>"


def avrinstruction(cls: type[Instruction]) -> type[Instruction]:
    """Class decorator: register an :class:`Instruction` subclass."""
    if not cls.mnemonic:
        raise ValueError(f"{cls.__name__} does not define a mnemonic")
    _INSTRUCTIONS.append(cls)
    return cls


def mnemonic_map() -> dict[str, type[Instruction]]:
    """Map every registered mnemonic to its class.

    Raises ValueError if two registered classes share a mnemonic.
    """
    mapping: dict[str, type[Instruction]] = {}
    for cls in _INSTRUCTIONS:
        key = cls.mnemonic.lower()
        if key in mapping:
            raise ValueError(
                f"duplicate mnemonic {cls.mnemonic!r}: "
                f"{mapping[key].__name__} and {cls.__name__}"
            )
        mapping[key] = cls
    return mapping


def instruction_by_mnemonic(name: str) -> type[Instruction] | None:
    """Look up a registered instruction class by mnemonic (case-insensitive)."""
    return mnemonic_map().get(name.strip().lower())


def _split_operands(text: str, count: int) -> list[str]:
    """Split operand text into exactly *count* comma-separated operands."""
    parts = [p.strip() for p in text.split(",")] if text.strip() else []
    if len(parts) != count:
        raise operand_error(
            f"expected {count} operand(s), got {len(parts)}: {text!r}"
        )
    return parts


# --------------------------------------------------------------------------
# Group base classes: shared operand shapes.
# --------------------------------------------------------------------------


class NoOperand(Instruction):
    """Instructions without operands, e.g. ``nop``, ``ret``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "NoOperand":
        if text.strip():
            raise operand_error(f"{cls.mnemonic} takes no operands: {text!r}")
        return cls()


class RegisterRegister(Instruction):
    """``op rd, rr`` e.g. ``add``, ``mov``, ``cp``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterRegister":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), Register.from_text(b))


class RegisterImmediate(Instruction):
    """``op rd, K`` e.g. ``ldi``, ``subi``, ``ori``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterImmediate":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), Immediate.from_text(b))


class PairImmediate(Instruction):
    """``op Rd+1:Rd, K`` e.g. ``adiw``, ``sbiw``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "PairImmediate":
        a, b = _split_operands(text, 2)
        reg = Register.from_text(a)
        if not reg.is_range:
            raise operand_error(f"{cls.mnemonic} needs a register pair: {a!r}")
        return cls(reg, Immediate.from_text(b))


class SingleRegister(Instruction):
    """``op rd`` e.g. ``tst``, ``inc``, ``push``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "SingleRegister":
        (a,) = _split_operands(text, 1)
        return cls(Register.from_text(a))


class RegisterBit(Instruction):
    """``op rd, b`` e.g. ``bst``, ``sbrs``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterBit":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), BitIndex.from_text(b))


class IOBit(Instruction):
    """``op A, b`` e.g. ``sbi``, ``sbic``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "IOBit":
        a, b = _split_operands(text, 2)
        return cls(IOAddress.from_text(a), BitIndex.from_text(b))


class RegisterIO(Instruction):
    """``in rd, A``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterIO":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), IOAddress.from_text(b))


class IORegister(Instruction):
    """``out A, rr``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "IORegister":
        a, b = _split_operands(text, 2)
        return cls(IOAddress.from_text(a), Register.from_text(b))


class RegisterSRAM(Instruction):
    """``lds rd, k`` (two-word instruction)."""

    size = 4

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterSRAM":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), SRAMAddress.from_text(b))


class SRAMRegister(Instruction):
    """``sts k, rr`` (two-word instruction)."""

    size = 4

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "SRAMRegister":
        a, b = _split_operands(text, 2)
        return cls(SRAMAddress.from_text(a), Register.from_text(b))


class RegisterPointer(Instruction):
    """``op rd, X/-X/X+/Y+q`` e.g. ``ld``, ``ldd``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RegisterPointer":
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), PointerRegister.from_text(b))


class PointerRegisterStore(Instruction):
    """``op X/-X/X+/Y+q, rr`` e.g. ``st``, ``std``."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "PointerRegisterStore":
        a, b = _split_operands(text, 2)
        return cls(PointerRegister.from_text(a), Register.from_text(b))


class RelativeBranch(Instruction):
    """Single relative-address operand: ``rjmp``, ``rcall`` and branches."""

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "RelativeBranch":
        (a,) = _split_operands(text, 1)
        return cls(RelProgAddr.from_text(a, resolver))


class AbsoluteJump(Instruction):
    """``jmp k`` (two-word instruction)."""

    size = 4
    is_jump = True

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "AbsoluteJump":
        (a,) = _split_operands(text, 1)
        return cls(ProgAddress.from_text(a, resolver))


class AbsoluteCall(Instruction):
    """``call k`` (two-word instruction)."""

    size = 4
    is_call = True

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "AbsoluteCall":
        (a,) = _split_operands(text, 1)
        return cls(ProgAddress.from_text(a, resolver))


class ReturnInstruction(NoOperand):
    """``ret`` / ``reti``."""

    is_returning = True


class Indirect(NoOperand):
    """Indirect jumps/calls through the Z pointer (``ijmp`` & friends)."""

    def references(self, own_addr: int) -> str:
        return "Z"


# --------------------------------------------------------------------------
# Concrete instructions.
# --------------------------------------------------------------------------


@avrinstruction
class Jmp(AbsoluteJump):
    mnemonic = "jmp"


@avrinstruction
class Call(AbsoluteCall):
    mnemonic = "call"


@avrinstruction
class RJmp(RelativeBranch):
    mnemonic = "rjmp"
    is_jump = True


@avrinstruction
class RCall(RelativeBranch):
    mnemonic = "rcall"
    is_call = True


@avrinstruction
class IJmp(Indirect):
    mnemonic = "ijmp"
    is_jump = True


@avrinstruction
class ICall(Indirect):
    mnemonic = "icall"
    is_call = True


@avrinstruction
class EIJmp(Indirect):
    mnemonic = "eijmp"
    is_jump = True


@avrinstruction
class EICall(Indirect):
    mnemonic = "eicall"
    is_call = True


@avrinstruction
class Ret(ReturnInstruction):
    mnemonic = "ret"


@avrinstruction
class Reti(ReturnInstruction):
    mnemonic = "reti"


def _register_branches() -> None:
    """Create the ``brbs``/``brbc`` alias classes.

    Every conditional branch is a ``brbs``/``brbc`` with a fixed status
    flag bit; assemblers (and avrdis) always print the alias mnemonic,
    so each alias gets its own class.  The flag bit itself is not
    needed for text-based parsing.
    """
    aliases = {
        0: ("breq", "brne"),  # Z
        1: ("brcs", "brcc"),  # C
        2: ("brmi", "brpl"),  # N
        3: ("brvs", "brvc"),  # V
        4: ("brlt", "brge"),  # S
        5: ("brhs", "brhc"),  # H
        6: ("brts", "brtc"),  # T
        7: ("brie", "brid"),  # I
    }
    for names in aliases.values():
        for name in names:
            cls = type(
                name.capitalize(),
                (RelativeBranch,),
                {
                    "mnemonic": name,
                    "is_branch": True,
                    "__module__": __name__,
                    "__qualname__": name.capitalize(),
                },
            )
            avrinstruction(cls)
            globals()[name.capitalize()] = cls


_register_branches()


@avrinstruction
class Brbs(RelativeBranch):
    mnemonic = "brbs"
    is_branch = True


@avrinstruction
class Brbc(RelativeBranch):
    mnemonic = "brbc"
    is_branch = True


@avrinstruction
class Mov(RegisterRegister):
    mnemonic = "mov"


@avrinstruction
class Movw(RegisterRegister):
    mnemonic = "movw"


@avrinstruction
class Mul(RegisterRegister):
    mnemonic = "mul"


@avrinstruction
class Muls(RegisterRegister):
    mnemonic = "muls"


@avrinstruction
class Mulsu(RegisterRegister):
    mnemonic = "mulsu"


@avrinstruction
class Fmul(RegisterRegister):
    mnemonic = "fmul"


@avrinstruction
class Fmuls(RegisterRegister):
    mnemonic = "fmuls"


@avrinstruction
class Fmulsu(RegisterRegister):
    mnemonic = "fmulsu"


@avrinstruction
class Add(RegisterRegister):
    mnemonic = "add"


@avrinstruction
class Adc(RegisterRegister):
    mnemonic = "adc"


@avrinstruction
class Sub(RegisterRegister):
    mnemonic = "sub"


@avrinstruction
class Sbc(RegisterRegister):
    mnemonic = "sbc"


@avrinstruction
class And(RegisterRegister):
    mnemonic = "and"


@avrinstruction
class Or(RegisterRegister):
    mnemonic = "or"


@avrinstruction
class Eor(RegisterRegister):
    mnemonic = "eor"


@avrinstruction
class Cp(RegisterRegister):
    mnemonic = "cp"


@avrinstruction
class Cpc(RegisterRegister):
    mnemonic = "cpc"


@avrinstruction
class Cpse(RegisterRegister):
    mnemonic = "cpse"


@avrinstruction
class Subi(RegisterImmediate):
    mnemonic = "subi"


@avrinstruction
class Sbci(RegisterImmediate):
    mnemonic = "sbci"


@avrinstruction
class Cpi(RegisterImmediate):
    mnemonic = "cpi"


@avrinstruction
class Andi(RegisterImmediate):
    mnemonic = "andi"


@avrinstruction
class Ori(RegisterImmediate):
    mnemonic = "ori"


@avrinstruction
class Ldi(RegisterImmediate):
    mnemonic = "ldi"


@avrinstruction
class Adiw(PairImmediate):
    mnemonic = "adiw"


@avrinstruction
class Sbiw(PairImmediate):
    mnemonic = "sbiw"


@avrinstruction
class Lds(RegisterSRAM):
    mnemonic = "lds"


@avrinstruction
class Sts(SRAMRegister):
    mnemonic = "sts"


@avrinstruction
class Ld(RegisterPointer):
    mnemonic = "ld"


@avrinstruction
class St(PointerRegisterStore):
    mnemonic = "st"


@avrinstruction
class Ldd(RegisterPointer):
    mnemonic = "ldd"


@avrinstruction
class Std(PointerRegisterStore):
    mnemonic = "std"


@avrinstruction
class Lpm(Instruction):
    """``lpm`` (implicit r0, Z+), ``lpm rd, Z`` or ``lpm rd, Z+``."""

    mnemonic = "lpm"

    @classmethod
    def from_text(cls, text: str, resolver: Resolver) -> "Lpm":
        if not text.strip():
            return cls()
        a, b = _split_operands(text, 2)
        return cls(Register.from_text(a), PointerRegister.from_text(b))


@avrinstruction
class In(RegisterIO):
    mnemonic = "in"


@avrinstruction
class Out(IORegister):
    mnemonic = "out"


@avrinstruction
class Push(SingleRegister):
    mnemonic = "push"


@avrinstruction
class Pop(SingleRegister):
    mnemonic = "pop"


@avrinstruction
class Bst(RegisterBit):
    mnemonic = "bst"


@avrinstruction
class Bld(RegisterBit):
    mnemonic = "bld"


@avrinstruction
class Sbrc(RegisterBit):
    mnemonic = "sbrc"


@avrinstruction
class Sbrs(RegisterBit):
    mnemonic = "sbrs"


@avrinstruction
class Sbi(IOBit):
    mnemonic = "sbi"


@avrinstruction
class Cbi(IOBit):
    mnemonic = "cbi"


@avrinstruction
class Sbic(IOBit):
    mnemonic = "sbic"


@avrinstruction
class Sbis(IOBit):
    mnemonic = "sbis"


def _register_single_register_ops() -> None:
    """Create the one-register arithmetic/logic aliases."""
    for name in (
        "tst", "clr", "lsl", "lsr", "rol", "ror", "asr",
        "dec", "inc", "com", "neg", "swap", "ser",
    ):
        cls = type(
            name.capitalize(),
            (SingleRegister,),
            {
                "mnemonic": name,
                "__module__": __name__,
                "__qualname__": name.capitalize(),
            },
        )
        avrinstruction(cls)
        globals()[name.capitalize()] = cls


_register_single_register_ops()


def _register_flag_ops() -> None:
    """Create the status-flag set/clear instructions (no operands)."""
    for name in (
        "sec", "clc", "sez", "clz", "sen", "cln", "sev", "clv",
        "ses", "cls", "seh", "clh", "set", "clt", "sei", "cli",
    ):
        cls = type(
            name.capitalize(),
            (NoOperand,),
            {
                "mnemonic": name,
                "__module__": __name__,
                "__qualname__": name.capitalize(),
            },
        )
        avrinstruction(cls)
        globals()[name.capitalize()] = cls


_register_flag_ops()


@avrinstruction
class Nop(NoOperand):
    mnemonic = "nop"


@avrinstruction
class Sleep(NoOperand):
    mnemonic = "sleep"


@avrinstruction
class Wdr(NoOperand):
    mnemonic = "wdr"


@avrinstruction
class Break(NoOperand):
    mnemonic = "break"
