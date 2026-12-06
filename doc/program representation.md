- Handler class name is `Program`.
  - `Program.references(addr:int) -> int|None` returns the address a command at
  address addr references to. None if the instruction doesn't reference
  anything.
  - `Program.references_instruction(addr:int) -> Instruction, int` returns the
  `Instruction` that is referenced to as well as its address.
  - `Program` holds a list of `AddressedObject`s. These are instructions,
  comments or undecoded data.
- `AddressedObject` is a dataclass with attributes `address:int` and
`obj:Instruction|Comment|Undecoded`
- Parser function `parse_avrdis` returns a `Program` instance.
- In the `Program`, labels are represented by a list of `Label` dataclass
objects with attributes `address:int` and `label:string`.
- The `Comment` class has the attributes `string:str`, and `inline:bool`. When
`inline` is true, the comment is at the end of the previous non-comment object.
- `Program` has several iterators:
  - `Program` itself iterates over instructions.
  - In future versions there might be other iterators if needed:
    - `Program.items` iterates over everything in its list of objects
    (instructions, comments and undecoded data).
    - `Program.comments` iterates over all comments
- The `Instruction` base class implements instructions. Each instruction will
be a subclass of this - not necessarily directly.
- `Instruction` implements (at least) these functions/attribues:
  - static `size -> int`. Size in bytes.
  - static `mnemonic -> str`. The mnemonic of the instruction
  - static `is_call`, `is_jump`, `is_branch`, `is_returning`. True when the
  instruction belong to the respective category of instructions.
  - static `is_flow_control -> bool`. True if either of `is_call`, `is_jump`,
  `is_branch`, `is_returning` is True.
  - `Instruction.references(own_addr:int) -> int|str|None` None if the
  instruction does not reference anything. Int, if with base, a absoulte
  address can be generated and str, if the reference is only known at run-time;
  the string then is the name of the register to get the address from. This is
  mainly to be used by the `Program` class.
  - planned but to be implemented later:
    - __str__ to generate the assembler code representation.
    - `bytes` -> bytes. Returns a byte representation of the instruction.
- The arguments of an instruction are represented by classes as well. All of
these are subclasses of `InstructionArgument`. The __str__ method on all these
classes generates the string that represents the argument in assembler code.
  - `Register` representing single registers like "r16" as well as register
  ranges like "r17:r16"
  - `Immediate`
  - `BitIndex`
  - `ProgAddress`
  - `RelProgAddr`
  - `PointerRegister`. Not used to represent something like "r31:r30" but only
  "Z", "-Y", "X+", "Y+q" etc. Has a field `q` to store offset for respective
  variants.
  - `IOAddress`
  - `SRAMAddress`
- The global variable `_INSTRUCTIONS` will hold a list of all instruction
classes. It is filled by using a `@avrinstruction` decorator on `Instruction`
classes.
- `parse_avrdis` will make use of `Instruction.mnemonic` for all instructions
in `_INSTRUCTIONS` to decode instructions. The mnemonic in the listing file can
be extracted with regular expressions.
- `parse_ihex`needs to be more complicated, since there are commands with the
same fixed bytes. Here, it is easiest to just port avrdis' code to python.
- To not loose undecoded words, `Program` can hold `Undecoded` objects in the
list of instructions and comments as well.
- In the future, there might be a `parse_ihex` function for intel hex files.