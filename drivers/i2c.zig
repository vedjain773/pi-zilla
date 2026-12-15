const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const Reg = @import("mmio.zig").Reg;
const BASE = gpios.BASE;
const GPIO = gpios.GPIO;

const BSC0: usize = BASE + 0x205000;
const BSC1: usize = BASE + 0x804000;
const BSC2: usize = BASE + 0x805000;

var BSC_C: Reg = .{ .addr = BSC1 + 0x0 };
var BSC_S: Reg = .{ .addr = BSC1 + 0x4 };
var BSC_DLEN: Reg = .{ .addr = BSC1 + 0x8 };
var BSC_A: Reg = .{ .addr = BSC1 + 0xc };
var BSC_FIFO: Reg = .{ .addr = BSC1 + 0x10 };
var BSC_DIV: Reg = .{ .addr = BSC1 + 0x14 };
var BSC_DEL: Reg = .{ .addr = BSC1 + 0x18 };
var BSC_CLKT: Reg = .{ .addr = BSC1 + 0x1c };

pub const I2CError = error {
    Clk_stretch,
    Nack,
};

fn clrFIFO() void {
    BSC_C.write(0);
    BSC_C.write(1 << 15 | 1 << 4); 
}

fn clrStatusFlags() void {
    BSC_S.write(1 << 9 | 1 << 8 | 1 << 1);
}

fn finish() I2CError!void {
    while (true) {
        const s = BSC_S.read();
        if (s & 0x100 != 0) return I2CError.Nack;
        if (s & 0x200 != 0) return I2CError.Clk_stretch;
        if (s & 0b10  != 0) return;
    }
}

pub fn init() void {
    for (2..4) |i| {
        var gpio: GPIO = .{.pin = @intCast(i)};
        gpio.setFunc(gpios.Funcs.ALT0);
    }

    utils.delay(150);
    clrFIFO(); 
    clrStatusFlags(); 
}

pub fn write(addr: u7, tx_buf: []const u8) I2CError!void {
    defer clrStatusFlags();

    BSC_A.write(addr);
    BSC_DLEN.write(tx_buf.len);
    clrFIFO();

    for (tx_buf) |data| {
        BSC_FIFO.write(data);
    }

    BSC_C.write(1 << 15 | 1 << 7);

    try finish(); 
}

pub fn read(addr: u7, rx_buf: [*]u8, dlen: u16) I2CError!void {
    defer clrStatusFlags();

    BSC_A.write(addr);
    BSC_DLEN.write(dlen);
    clrFIFO();

    BSC_C.write(1 << 15 | 1 << 7 | 1 << 0);

    for (0..dlen) |i| {
        while (true) {
            const s = BSC_S.read();
            if (s & 0x100 != 0) return I2CError.Nack;
            if (s & 0x200 != 0) return I2CError.Clk_stretch;
            if (s & 0x20 != 0)  break;      
        }

        rx_buf[i] = @truncate(BSC_FIFO.read());
    }

    try finish(); 
}
