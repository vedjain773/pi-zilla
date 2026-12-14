const gpios = @import("gpio.zig");
const utils = @import("lib").utils;

const BASE = gpios.BASE;

const BSC0: usize = (BASE + 0x205000);
const BSC1: usize = (BASE + 0x804000);
const BSC2: usize = (BASE + 0x805000);

const BSC_C: usize = (BSC1 + 0x0);
const BSC_S: usize = (BSC1 + 0x4);
const BSC_DLEN: usize = (BSC1 + 0x8);
const BSC_A: usize = (BSC1 + 0xc);
const BSC_FIFO: usize = (BSC1 + 0x10);
const BSC_DIV: usize = (BSC1 + 0x14);
const BSC_DEL: usize = (BSC1 + 0x18);
const BSC_CLKT: usize = (BSC1 + 0x1c);

pub const I2CError = error {
    Clk_stretch,
    Nack,
};

fn clrFIFO() void {
    utils.write32(BSC_C, 0);
    const c_data: u32 = (1 << 15 | 1 << 4);
    utils.write32(BSC_C, c_data); 
}

fn clrStatusFlags() void {
    const clr_flags: u32 = (1 << 9 | 1 << 8 | 1 << 1);
    utils.write32(BSC_S, clr_flags);
}

fn finish() I2CError!void {
    while (true) {
        const s = utils.read32(BSC_S);
        if (s & 0x100 != 0) return I2CError.Nack;
        if (s & 0x200 != 0) return I2CError.Clk_stretch;
        if (s & 0b10  != 0) return;
    }
}

pub fn init() void {
    gpios.setGpioFunc(2, gpios.Funcs.ALT0);
    gpios.setGpioFunc(3, gpios.Funcs.ALT0);

    utils.delay(150);
    clrFIFO(); 
    clrStatusFlags(); 
}

pub fn write(addr: u7, tx_buf: []const u8) I2CError!void {
    defer clrStatusFlags();

    utils.write32(BSC_A, addr);
    utils.write32(BSC_DLEN, tx_buf.len);

    clrFIFO();

    for (tx_buf) |data| {
        utils.write32(BSC_FIFO, data);
    }

    const start: u32 = (1 << 15 | 1 << 7); 
    utils.write32(BSC_C, start);

    try finish(); 
}

pub fn read(addr: u7, rx_buf: [*]u8, dlen: u16) I2CError!void {
    defer clrStatusFlags();

    utils.write32(BSC_A, addr);
    utils.write32(BSC_DLEN, dlen);

    clrFIFO(); 

    const start: u32 = (1 << 15 | 1 << 7 | 1 << 0); 
    utils.write32(BSC_C, start);

    for (0..dlen) |i| {
        while (true) {
            const s = utils.read32(BSC_S);
            if (s & 0x100 != 0) return I2CError.Nack;
            if (s & 0x200 != 0) return I2CError.Clk_stretch;
            if (s & 0x20 != 0)  break;      
        }

        rx_buf[i] = @truncate(utils.read32(BSC_FIFO));
    }

    try finish(); 
}
