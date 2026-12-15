const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const Reg = @import("mmio.zig").Reg;
const BASE = gpios.BASE;

const SPI_BASE = (BASE + 0x204000);

var SPI_CS: Reg = .{ .addr = SPI_BASE + 0x0 };
var SPI_FIFO : Reg = .{ .addr = SPI_BASE + 0x4 };
var SPI_CLK : Reg = .{ .addr = SPI_BASE + 0x8 };
var SPI_DLEN : Reg = .{ .addr = SPI_BASE + 0xc };
var SPI_LTOH : Reg = .{ .addr = SPI_BASE + 0x10 };
var SPI_DC : Reg = .{ .addr = SPI_BASE + 0x14 };

const CS_CLEAR: u32 = 0x30;
const CS_TA: u32 = 1 << 7;
const CS_DONE: u32 = 1 << 16;
const CS_RXD: u32 = 1 << 17;
const CS_TXD: u32 = 1 << 18;
const CS_MODE_MASK: u32 = 0xF;

fn checkTXD() bool {
    return (SPI_CS.read() & CS_TXD) != 0;
}

fn checkRXD() bool {
    return (SPI_CS.read() & CS_RXD) != 0;
}

pub fn init() void {
    gpios.setGpioFunc(8, gpios.Funcs.ALT0);
    gpios.setGpioFunc(9, gpios.Funcs.ALT0);
    gpios.setGpioFunc(10, gpios.Funcs.ALT0);
    gpios.setGpioFunc(11, gpios.Funcs.ALT0);

    SPI_CLK.write(512);

    // Mode 0, CE0, everything else off, FIFOs cleared
    PI_CS.write(CS_CLEAR);
}

pub fn transfer(tx_buf: []const u8, rx_buf: []u8) void {
    const len = tx_buf.len;

    const base = SPI_CS.read() & CS_MODE_MASK;
    SPI_CS.write(base | CS_CLEAR);
    SPI_CS.write(base | CS_TA);

    var t: usize = 0;
    var r: usize = 0;
    while (r < len) {
        while (t < len and checkTXD()) : (t += 1)
            SPI_FIFO.write(tx_buf[t]);

        while (r < len and checkRXD()) : (r += 1)
            rx_buf[r] = @truncate(SPI_FIFO.read());
    }

    while (SPI_CS.read() & CS_DONE) == 0) {}
    SPI_CS.write(base);
}
