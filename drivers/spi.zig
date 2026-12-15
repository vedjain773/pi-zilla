const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const BASE = gpios.BASE;
const SPI_BASE = (BASE + 0x204000);

const SPI_CS = (SPI_BASE + 0x0);
const SPI_FIFO = (SPI_BASE + 0x4);
const SPI_CLK = (SPI_BASE + 0x8);
const SPI_DLEN = (SPI_BASE + 0xc);
const SPI_LTOH = (SPI_BASE + 0x10);
const SPI_DC = (SPI_BASE + 0x14);

const CS_CLEAR: u32 = 0x30;
const CS_TA: u32 = 1 << 7;
const CS_DONE: u32 = 1 << 16;
const CS_RXD: u32 = 1 << 17;
const CS_TXD: u32 = 1 << 18;
const CS_MODE_MASK: u32 = 0xF;

fn checkTXD() bool {
    return (utils.read32(SPI_CS) & CS_TXD) != 0;
}

fn checkRXD() bool {
    return (utils.read32(SPI_CS) & CS_RXD) != 0;
}

pub fn init() void {
    gpios.setGpioFunc(8, gpios.Funcs.ALT0);
    gpios.setGpioFunc(9, gpios.Funcs.ALT0);
    gpios.setGpioFunc(10, gpios.Funcs.ALT0);
    gpios.setGpioFunc(11, gpios.Funcs.ALT0);

    utils.write32(SPI_CLK, 512);

    // Mode 0, CE0, everything else off, FIFOs cleared
    utils.write32(SPI_CS, CS_CLEAR);
}

pub fn transfer(tx_buf: []const u8, rx_buf: []u8) void {
    const len = tx_buf.len;

    const base = utils.read32(SPI_CS) & CS_MODE_MASK;
    utils.write32(SPI_CS, base | CS_CLEAR);
    utils.write32(SPI_CS, base | CS_TA);

    var t: usize = 0;
    var r: usize = 0;
    while (r < len) {
        while (t < len and checkTXD()) : (t += 1)
            utils.write32(SPI_FIFO, tx_buf[t]);

        while (r < len and checkRXD()) : (r += 1)
            rx_buf[r] = @truncate(utils.read32(SPI_FIFO));
    }

    while ((utils.read32(SPI_CS) & CS_DONE) == 0) {}
    utils.write32(SPI_CS, base);
}
