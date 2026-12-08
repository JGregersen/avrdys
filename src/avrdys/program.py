"""Program representation: the container produced by the parsers.

A :class:`Program` holds an ordered list of :class:`AddressedObject`
(instructions, comments and undecoded data), the labels found in the
source, and provides lookups by address and label
(``program[addr]``, ``program[label]``) as well as reference
resolution for the call-graph use case.
"""

from __future__ import annotations

from bisect import bisect_right
from dataclasses import dataclass

from .instructions import Instruction

__all__ = [
    "Program",
    "AddressedObject",
    "Label",
    "Comment",
    "Undecoded",
    "object_extent",
]


def object_extent(obj: Instruction | Comment | Undecoded) -> int:
    """Number of bytes *obj* occupies in the program.

    For instructions this is the extent implied by the words actually
    collected by the parser (equal to the static ``size`` for intact
    instructions, but smaller when a multi-word instruction was left
    truncated by conflicting listing lines).  Comments occupy no space
    of their own.
    """
    if isinstance(obj, Comment):
        return 0
    if isinstance(obj, Instruction):
        return len(obj.words) * 2 if obj.words else obj.size
    return obj.size  # Undecoded


class Undecoded:
    """Data words that could not be decoded into an instruction.

    ``data`` is little-endian to conform with AVR and hex files.  The
    parser combines adjacent undecoded lines into a single object to
    avoid cluttering the program.
    """

    def __init__(self, data: bytes) -> None:
        if len(data) == 0:
            raise ValueError("Undecoded data must not be empty")
        self.data = bytes(data)

    @property
    def size(self) -> int:
        """Size in bytes."""
        return len(self.data)

    def __repr__(self) -> str:
        return f"<Undecoded {len(self.data)} bytes>"


@dataclass(frozen=True)
class Comment:
    """A comment from the source listing.

    ``inline`` is True when the comment was written at the end of the
    line of the previous non-comment object.
    """

    string: str
    inline: bool = False


@dataclass
class AddressedObject:
    """A program object located at a specific address.

    ``obj`` is an :class:`Instruction`, a :class:`Comment` or an
    :class:`Undecoded`.
    """

    address: int
    obj: Instruction | Comment | Undecoded


@dataclass(frozen=True)
class Label:
    """A label at a program address."""

    address: int
    name: str


class Program:
    """A parsed AVR program.

    * ``Program`` itself iterates over all instructions in document
      order.
    * :meth:`items` iterates over every :class:`AddressedObject`
      (instructions, comments, undecoded data).
    * :meth:`comments` iterates over all comments.
    * ``program[addr]`` returns the :class:`AddressedObject` starting
      at ``addr``; ``None`` for the second word of a two-word
      instruction; the remaining part of an :class:`Undecoded` object
      when ``addr`` points into its middle; raises ``IndexError`` when
      out of scope.
    * ``program[label]`` behaves the same, looked up by label name
      (``KeyError`` for unknown labels).
    """

    def __init__(self) -> None:
        #: Document-ordered list of all objects.
        self.objects: list[AddressedObject] = []
        #: All labels, in document order.
        self.labels: list[Label] = []
        #: Non-fatal problems found while parsing.
        self.warnings: list[str] = []
        self._label_by_name: dict[str, int] = {}
        self._label_by_address: dict[int, str] = {}
        # Lookup index over self.objects: sorted start addresses and
        # the corresponding objects.  Rebuilt lazily on mutation.
        self._index_dirty = True
        self._starts: list[int] = []
        self._indexed: list[AddressedObject] = []

    # -- construction -------------------------------------------------

    def add(
        self, address: int, obj: Instruction | Comment | Undecoded
    ) -> AddressedObject:
        """Append an object at *address* (document order)."""
        entry = AddressedObject(address=address, obj=obj)
        self.objects.append(entry)
        self._index_dirty = True
        return entry

    def add_label(self, label: Label | int, name: str | None = None) -> Label:
        """Add a label; rejects duplicate names and duplicate addresses."""
        if isinstance(label, Label):
            if name is not None:
                raise TypeError("pass either a Label or (address, name), not both")
            addr, label_name = label.address, label.name
        else:
            if name is None:
                raise TypeError("add_label needs a Label or (address, name)")
            addr, label_name = label, name
        if label_name in self._label_by_name:
            raise ValueError(f"duplicate label name: {label_name!r}")
        if addr in self._label_by_address:
            raise ValueError(
                f"address 0x{addr:X} already labelled "
                f"{self._label_by_address[addr]!r}"
            )
        entry = Label(address=addr, name=label_name)
        self.labels.append(entry)
        self._label_by_name[label_name] = addr
        self._label_by_address[addr] = label_name
        return entry

    def label_address(self, name: str) -> int:
        """Return the address of a label; raises KeyError if unknown."""
        return self._label_by_name[name]

    # -- iteration ----------------------------------------------------

    def __iter__(self):
        """Iterate over all instructions in document order."""
        for entry in self.objects:
            if isinstance(entry.obj, Instruction):
                yield entry.obj

    def instructions(self):
        """Alias of iteration; explicit for readability."""
        return iter(self)

    def items(self):
        """Iterate over every :class:`AddressedObject` in document order."""
        return iter(self.objects)

    def comments(self):
        """Iterate over all comments in document order."""
        for entry in self.objects:
            if isinstance(entry.obj, Comment):
                yield entry.obj

    def __len__(self) -> int:
        """Number of instructions in the program."""
        return sum(1 for _ in self)

    # -- lookup ---------------------------------------------------------

    def _rebuild_index(self) -> None:
        self._indexed = [
            e for e in self.objects if isinstance(e.obj, (Instruction, Undecoded))
        ]
        self._starts = [e.address for e in self._indexed]
        self._index_dirty = False

    def __getitem__(self, key: int | str) -> AddressedObject | None:
        """Look up an object by address (int) or label name (str).

        See the class docstring for the exact semantics.
        """
        if isinstance(key, str):
            key = self.label_address(key)  # KeyError for unknown labels
        if self._index_dirty:
            self._rebuild_index()
        pos = bisect_right(self._starts, key) - 1
        if pos < 0:
            raise IndexError(f"address 0x{key:X} is out of scope")
        entry = self._indexed[pos]
        offset = key - entry.address
        if offset == 0:
            return entry
        obj = entry.obj
        if offset < object_extent(obj):
            if isinstance(obj, Undecoded):
                return AddressedObject(address=key, obj=Undecoded(obj.data[offset:]))
            return None  # second word of a multi-word instruction
        raise IndexError(f"address 0x{key:X} is out of scope")

    def instruction_at(self, addr: int) -> Instruction | None:
        """Return the instruction starting at *addr*, or None."""
        entry = self[addr]
        if entry is not None and isinstance(entry.obj, Instruction):
            return entry.obj
        return None

    # -- references -----------------------------------------------------

    def instr_reference(
        self, addr: int
    ) -> tuple[int, Instruction] | tuple[str, None] | None:
        """Resolve the program reference of the instruction at *addr*.

        * ``(target, Instruction)`` -- static reference; the second
          element is the referenced instruction.
        * ``(register, None)`` -- the reference is only known at run
          time; the first element names the register (e.g. ``"Z"``).
        * ``None`` -- the instruction at *addr* does not reference a
          program address (or *addr* holds no instruction).

        ``IndexError`` propagates if *addr* (or the referenced target)
        is out of scope.
        """
        entry = self[addr]
        if entry is None:
            return None
        obj = entry.obj
        if not isinstance(obj, Instruction):
            return None
        ref = obj.references(entry.address)
        if ref is None:
            return None
        if isinstance(ref, str):
            return (ref, None)
        target = self[ref]
        if target is not None and isinstance(target.obj, Instruction):
            return (ref, target.obj)
        return (ref, None)
