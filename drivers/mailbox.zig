const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const Reg = @import("mmio.zig").Reg;
const BASE = gpios.BASE;

const MAILBOX_BASE: usize = (BASE + 0x0000b880);

var MAILBOX_READ: Reg = .{ .addr = MAILBOX_BASE + 0x0 };
var MAILBOX_STATUS: Reg = .{ .addr = MAILBOX_BASE + 0x00000018 };
var MAILBOX_WRITE: Reg = .{ .addr = MAILBOX_BASE + 0x00000020 };

const MAILBOX_EMPTY: usize = 0x40000000;
const MAILBOX_FULL: usize = 0x80000000;

pub const REQUEST_CODE: u32 = 0x00000000;
pub const REQUEST_SUCCEED: u32 = 0x80000000;
pub const REQUEST_FAILED: u32 = 0x80000001;
pub const END_TAG: u32 = 0x00000000;

pub const MAILBOX_CH_POWER: u32 = 0;
pub const MAILBOX_CH_FB: u32 = 1;
pub const MAILBOX_CH_VUART: u32 = 2;
pub const MAILBOX_CH_VCHIQ: u32 = 3;
pub const MAILBOX_CH_LEDS: u32 = 4;
pub const MAILBOX_CH_BTNS: u32 = 5;
pub const MAILBOX_CH_TOUCH: u32 = 6;
pub const MAILBOX_CH_COUNT: u32 = 7;
pub const MAILBOX_CH_PROP: u32 = 8;

pub fn mailboxCall(mb_buf: [*] volatile u32, ch: u32) bool {
    const to_and: u32 = @intCast(0xF);
    const mb_buff_i: u32 = @intCast(@intFromPtr(&mb_buf[0]));

    const r: u32 = ((mb_buff_i & ~to_and) | (ch & to_and));
    
    while ((MAILBOX_STATUS.read() & MAILBOX_FULL) != 0) {}
    MAILBOX_WRITE.write(r);

    while (true) {
        while ((MAILBOX_STATUS.read() & MAILBOX_EMPTY) != 0) {}

        if (r == MAILBOX_READ.read()) {
            return (mb_buf[1] == REQUEST_SUCCEED);
        }
    }

    return false;
}
