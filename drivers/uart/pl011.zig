const gpios = @import("../gpio.zig");
const utils = @import("lib").utils;
const UARTBuffer = @import("lib").UARTBuffer;

const Reg = @import("../mmio.zig").Reg;
const base = gpios.BASE;
const uart_base = base + 0x00201000;

var UART_DR: Reg = .{ .addr = uart_base + 0x0 };
var UART_FR: Reg = .{ .addr = uart_base + 0x18 };
var UART_IBRD: Reg = .{ .addr = uart_base + 0x24 };
var UART_FBRD: Reg = .{ .addr = uart_base + 0x28 };
var UART_LCRH: Reg = .{ .addr = uart_base + 0x2c };
var UART_CR: Reg = .{ .addr = uart_base + 0x30 };
var UART_IFLS: Reg = .{ .addr = uart_base + 0x34 };
var UART_IMSC: Reg = .{ .addr = uart_base + 0x38 };
var UART_ICR: Reg = .{ .addr = uart_base + 0x44 };

pub var buffer: UARTBuffer = .{
    .head = 0,
    .tail = 0,
    .dropped = 0,
};

pub fn init() void {
    gpios.setGpioFunc(14, gpios.Funcs.ALT0);
    gpios.setGpioFunc(15, gpios.Funcs.ALT0);

    gpios.GPPUD.write(0);
    utils.delay(150);
    gpios.GPPUDCLK0.write(1 << 14 | 1 << 15);
    utils.delay(150);
    gpios.GPPUDCLK0.write(0);

    UART_CR.write(0);
    
    //clear all interrupts
    const clr_int: u32 = 0x7FF; 
    UART_ICR.write(clr_int);

    UART_IBRD.write(26);
    UART_FBRD.write(3);

    //enable FIFO and 8bit-words
    UART_LCRH.write(0b01110000);
   
    //trigger reception interrupts when FIFO
    //is 1/8th full
    UART_IFLS.write(0x0);
    UART_IMSC.write(0b01010000);

    //enable UART, TXE, RXE
    UART_CR.write(0b1100000001);
}

pub fn readAndPush() void {
    const data: u8 = @truncate(UART_DR.read() & 0xFF);
    UART_DR.write(0x0);
    buffer.push(data);
}

pub fn recv() u8 {
    return buffer.pop();
}

pub fn send(ch: u8) void {
     while (true) {
        if ((UART_FR.read() & 0x80) != 0) {
            break;
        }
     } 
    
    UART_DR.write(ch);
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
        send(str[i]);
    }
}
