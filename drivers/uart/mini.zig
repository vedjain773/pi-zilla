const gpios = @import("../gpio.zig");
const utils = @import("lib").utils;
const UARTBuffer = @import("lib").UARTBuffer;

const Reg = @import("../mmio.zig").Reg;
const GPIO = gpios.GPIO;
const BASE = gpios.BASE + 0x215000;

var AUX_ENABLES: Reg = .{ .addr = BASE + 0x04 };
var AUX_MU_IO: Reg = .{ .addr = BASE + 0x40 };
var AUX_MU_IER: Reg = .{ .addr = BASE + 0x44 };
var AUX_MU_IIR: Reg = .{ .addr = BASE + 0x48 };
var AUX_MU_LCR: Reg = .{ .addr = BASE + 0x4C };
var AUX_MU_MCR: Reg = .{ .addr = BASE + 0x50 };
var AUX_MU_LSR: Reg = .{ .addr = BASE + 0x54 };
var AUX_MU_CNTL: Reg = .{ .addr = BASE + 0x60 };
var AUX_MU_BAUD: Reg = .{ .addr = BASE + 0x68 };

pub var buffer: UARTBuffer = .{
    .head = 0,
    .tail = 0,
    .dropped = 0,
};

pub fn init() void {
    for (14..16) |i| {
        var gpio: GPIO = .{.pin = @intCast(i)};
        gpio.setFunc(gpios.Funcs.ALT5);
    }

    gpios.GPPUD.write(0);
    utils.delay(150);
    gpios.GPPUDCLK0.write(1 << 14 | 1 << 15);
    utils.delay(150);
    gpios.GPPUDCLK0.write(0);

    AUX_ENABLES.write(1);
    AUX_MU_CNTL.write(0);
    AUX_MU_IER.write(0b1101);
    AUX_MU_LCR.write(0b11);
    AUX_MU_MCR.write(0);
    AUX_MU_BAUD.write(270);

    AUX_MU_CNTL.write(0b11);
}

pub fn readAndPush() void {
    const data: u8 = @truncate(AUX_MU_IO.read() & 0xFF);
    AUX_MU_IIR.write(0b010);
    buffer.push(data);
}

pub fn recv() u8 {
    return buffer.pop();
}

pub fn send(c: u8) void {
    while (true) {
        // if the transmitter is empty, break from the loop
        if ((AUX_MU_LSR.read() & 0x20) != 0) {
            break;
        }
    }

    AUX_MU_IO.write(c);
}

pub fn sendInt(num: u32) void {
    var no_of_digits: usize = 0;
    var no: u32 = num;
    
    if (no == 0) {
        send('0');
        return;
    }

    while (no != 0) {
        no = @divFloor(no, 10);
        no_of_digits += 1;
    }

    var digits: [20]u32 = undefined;

    var i: usize = 0;
    no = num;
    while (i < no_of_digits): (i += 1) {
        const last_digit: u32 = @rem(no, 10);
        digits[i] = last_digit;
        no = @divFloor(no, 10);
    }

    i = 0;
    while (i < no_of_digits): (i += 1) {
        const ch: c_char = @intCast('0' + digits[no_of_digits - 1 - i]);
        send(ch);
    }
}

pub fn sendHex(num: u32) void {
    const selector: u32 = 0b1111;
    var no: u32 = num;
    var i: usize = 0;

    var digits: [8]u32 = .{0, 0, 0, 0, 0, 0, 0, 0};

    while (i < 8): (i += 1) {
        const digit: u32 = no & selector;
        no = no >> 4;
        digits[7 - i] = digit;
    }
    
    i = 0;
    while (i < 8): (i += 1) {
        if (digits[i] < 10) {
            sendInt(digits[i]);
        } else {
            const diff: u32 = digits[i] - 10;
            const ch: u8 = @intCast('A' + diff);
            send(ch);
        }
    }
}

pub fn sendStr(str: []const u8) void {
    var i: usize = 0;

    while (i < str.len) : (i += 1) {
        const ch: u8 = @intCast(str[i]);
        send(ch);
    }
}
