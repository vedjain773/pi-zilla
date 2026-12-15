const utils = @import("lib").utils;
const Reg = @import("mmio.zig").Reg;

pub const BASE: usize = 0x3F000000;
const GPIO_BASE: usize = BASE + 0x200000;

pub var GPFSEL1: Reg = .{ .addr = GPIO_BASE + 0x04 };
pub var GPSET0: Reg = .{ .addr = GPIO_BASE + 0x1c };
pub var GPSET1: Reg = .{ .addr = GPIO_BASE + 0x20 };
pub var GPCLR0: Reg = .{ .addr = GPIO_BASE + 0x28 };
pub var GPCLR1: Reg = .{ .addr = GPIO_BASE + 0x0c };
pub var GPPUD: Reg = .{ .addr = GPIO_BASE + 0x94 };
pub var GPPUDCLK0: Reg = .{ .addr = GPIO_BASE + 0x98 };

pub const Funcs = enum(u32) {
    INPUT = 0,
    OUTPUT = 1,
    ALT0 = 4,
    ALT1 = 5,
    ALT2 = 6,
    ALT3 = 7,
    ALT4 = 3,
    ALT5 = 2
};

pub const GPIO = struct {
    pin: u6,

    pub fn set(self: *GPIO) void {
        const bit: u5 = switch (self.pin) {
            0...31 => self.pin,
            else => self.pin - 32,
        };

        GPSET0.setBit(bit);
    }

    pub fn clr(self: *GPIO) void {
        const bit: u5 = switch (self.pin) {
            0...31 => self.pin,
            else => self.pin - 32,
        };

        GPCLR0.setBit(bit);   
    }

    pub fn setFunc(self: *GPIO, func: Funcs) void {
        const multiplier: u32 = self.pin / 10;
        const last_digit: u32 = self.pin % 10;

        var FSEL_ADDR: Reg = .{ .addr = BASE + multiplier * 4 };

        const start: u5 = @intCast(last_digit * 3);
        const mask: u32 = @as(u32, @intCast(0b111)) << start;
        const value: u32 = @as(u32, @intFromEnum(func)) << start;

        FSEL_ADDR.modify(mask, value);
    } 
};
