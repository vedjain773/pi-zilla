const utils = @import("lib").utils;
const Reg = @import("mmio.zig").Reg;

pub const BASE: usize = 0x3F000000;

pub var GPFSEL1: Reg = .{ .addr = BASE + 0x00200004 };
pub var GPSET0: Reg = .{ .addr = BASE + 0x0020001C };
pub var GPSET1: Reg = .{ .addr = BASE + 0x00200020 };
pub var GPCLR0: Reg = .{ .addr = BASE + 0x00200028 };
pub var GPCLR1: Reg = .{ .addr = BASE + 0x002000C };
pub var GPPUD: Reg = .{ .addr = BASE + 0x00200094 };
pub var GPPUDCLK0: Reg = .{ .addr = BASE + 0x00200098 };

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

pub fn setGpioFunc(gpio_pin: u32, func: Funcs) void {

    if (gpio_pin > 53) {
        return;
    }

    const multiplier: u32 = gpio_pin / 10;
    const last_digit: u32 = gpio_pin % 10;

    var FSEL_ADDR: Reg = .{ .addr = BASE + multiplier * 4 };
    const start: u5 = @intCast(last_digit * 3);

    var selector: u32 = FSEL_ADDR.read();
    const shift_val: u32 = @intFromEnum(func);

    const sev: usize = 7;
    selector &= ~@as(u32, @intCast(sev << start));
    selector |= (shift_val << start);

    FSEL_ADDR.write(selector);
}

pub fn setGpio(gpio_pin: u32) void {
    if (gpio_pin > 53) {
        return;
    }

    const one: usize = 1;
    if (gpio_pin < 32) {
        const shift_amt: u6 = @intCast(gpio_pin);

        var selector: u32 = GPSET0.read();
        selector |= @as(u32, @intCast(one << shift_amt));
        GPSET0.write(selector);
    } else {
        const shift_amt: u6 = @intCast(gpio_pin - 31);
        
        var selector: u32 = GPSET1.read();
        selector |= @as(u32, @intCast(one << shift_amt)); 
        GPSET1.write(selector);
    }
}

pub fn clrGpio(gpio_pin: u32) void {
    if (gpio_pin > 53) {
        return;
    }

    const one: usize = 1;

    if (gpio_pin < 32) {
        const shift_amt: u6 = @intCast(gpio_pin);

        var selector: u32 = GPCLR0.read();
        selector |= @as(u32, @intCast(one << shift_amt));
        GPCLR0.write(selector);
    } else {
        const shift_amt: u6 = @intCast(gpio_pin - 31);

        var selector: u32 = GPCLR1.read();
        selector |= @as(u32, @intCast(one << shift_amt));
        GPCLR1.write(selector);
    }

}
