const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const Reg = @import("mmio.zig").Reg;
const MB_BASE: usize = (gpios.BASE + 0xb880);

var MB_READ: Reg = .{ .addr = MB_BASE + 0x00 };
var MB_STATUS: Reg = .{ .addr = MB_BASE + 0x18 };
var MB_WRITE: Reg = .{ .addr = MB_BASE + 0x20 };

const MB_EMPTY: usize = 0x40000000;
const MB_FULL: usize = 0x80000000;

pub const RQC = enum(u32) {
    code = 0,
    succeed = 0x80000000,
    failed = 0x80000001,
};

pub const END_TAG: u32 = 0;

pub const MB_CH = enum(u32) {
    power,
    fb,
    vuart,
    vchiq,
    leds,
    btns,
    touch,
    count,
    prop,
};

pub fn mailboxCall(mb_buf: [*] volatile u32, ch: MB_CH) bool {
    const to_and: u32 = @intCast(0xF);
    const mb_buff_i: u32 = @intCast(@intFromPtr(&mb_buf[0]));

    const r: u32 = (mb_buff_i & ~to_and) | (@backingInt(ch) & to_and);
    
    while ((MB_STATUS.read() & MB_FULL) != 0) {}
    MB_WRITE.write(r);

    while (true) {
        while ((MB_STATUS.read() & MB_EMPTY) != 0) {}

        if (r == MB_READ.read()) {
            return (mb_buf[1] == @backingInt(RQC.succeed));
        }
    }

    return false;
}
