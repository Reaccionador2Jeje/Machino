package main
import "core:fmt"
import "core:os"
import "core:strconv"

CPU :: struct {
    regs: [8]u16,
    ip: u16,
    flags: u16,
    halted: bool,
    memory: []u8,
}
fetch :: proc(c: ^CPU) -> u8 {
    v := c.memory[int(c.ip)]
    c.ip += 1
    return v
}
word :: proc(c: ^CPU) -> u16 {
    lo := fetch(c)
    hi := fetch(c)
    return u16(lo) | (u16(hi) << 8)
}
step :: proc(c: ^CPU) -> bool {
    op := fetch(c)
    switch {
    case op >= 0xb8 && op <= 0xbf:
        c.regs[int(op-0xb8)] = word(c)
    case op >= 0x40 && op <= 0x47:
        c.regs[int(op-0x40)] += 1
    case op >= 0x48 && op <= 0x4f:
        c.regs[int(op-0x48)] -= 1
    case op == 0x05:
        c.regs[0] += word(c)
    case op == 0x2d:
        c.regs[0] -= word(c)
    case op == 0x90:
    case op == 0xf4:
        c.halted = true
    case op == 0xeb:
        offset := cast(i8) fetch(c)
        c.ip = cast(u16)(i32(c.ip)+i32(offset))
    case op == 0xe6:
        port := fetch(c)
        if port == 0xe9 {
            fmt.printf("%c", rune(c.regs[0] & 255))
        } else {
            return false
        }
    case:
        fmt.eprintf("Unsupported opcode %02x at %04x\n", op, c.ip-1)
        return false
    }
    return true
}
run :: proc(program: []u8, budget: int) -> bool {
    if len(program) > 65536 || len(program) == 0 { return false }
    mem := make([]u8, 65536)
    defer delete(mem)
    copy(mem, program)
    c := CPU{memory=mem}
    for i in 0..<budget {
        if !step(&c) { return false }
        if c.halted {
            fmt.printf("\nHalted: AX=%04x IP=%04x\n", c.regs[0], c.ip)
            return true
        }
    }
    fmt.eprintln("Instruction budget exhausted")
    return false
}
main :: proc() {
    args := os.args
    if len(args) < 2 {
        fmt.println("Machino 0.1.0-dev | version, selftest, run-flat FILE")
        return
    }
    switch args[1] {
    case "version": fmt.println("Machino 0.1.0-dev")
    case "selftest":
        p := [?]u8{0xb8, 65, 0, 0xe6, 0xe9, 0xf4}
        if !run(p[:], 100) { os.exit(1) }
    case "run-flat":
        if len(args) != 3 { os.exit(2) }
        data, ok := os.read_entire_file(args[2])
        if !ok { os.exit(1) }
        defer delete(data)
        if !run(data, 1000000) { os.exit(1) }
    case:
        fmt.eprintln("Unknown command")
        os.exit(2)
    }
}
