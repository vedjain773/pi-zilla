const gpios = @import("drivers").gpio;
const console = @import("drivers").console;
const fuart = @import("drivers").fuart;
const muart = @import("drivers").muart;
const utils = @import("lib").utils;
const timer = @import("timer.zig");

const Reg = @import("drivers").Reg;
const BASE: usize = gpios.BASE;

pub var IRQ_PENDING_1: Reg = .{ .addr = BASE + 0x0000B204 };
pub var IRQ_PENDING_2: Reg = .{ .addr = BASE + 0x0000B208 };
pub var ENABLE_IRQS_1: Reg = .{ .addr = BASE + 0x0000B210 };
pub var ENABLE_IRQS_2: Reg = .{ .addr = BASE + 0x0000B214 };

const SYSTEM_TIMER_IRQ_0: u32 = @intCast(1 << 0);
const SYSTEM_TIMER_IRQ_1: u32 = @intCast(1 << 1);
const SYSTEM_TIMER_IRQ_2: u32 = @intCast(1 << 2);
const SYSTEM_TIMER_IRQ_4: u32 = @intCast(1 << 3);

const MUART_INTR: u32 = @intCast(1 << 29);
const UART_INTR: u32 = @intCast(1 << 25);

const error_msgs = [16][] const u8 {
    "SYNC_INVALID_EL1t",
    "IRQ_INVALID_EL1t",
    "FIQ_INVALID_EL1t",
    "ERROR_INVALID_EL1T",

    "SYNC_INVALID_EL1h",
    "IRQ_INVALID_EL1h",
    "FIQ_INVALID_EL1h",
    "ERROR_INVALID_EL1h",

    "SYNC_INVALID_EL0_64",
    "IRQ_INVALID_EL0_64",
    "FIQ_INVALID_EL0_64",
    "ERROR_INVALID_EL0_64",

    "SYNC_INVALID_EL0_32",
    "IRQ_INVALID_EL0_32",
    "FIQ_INVALID_EL0_32",
    "ERROR_INVALID_EL0_32"
};

pub extern fn vector_init() callconv(.c) void;
pub extern fn enable() callconv(.c) void;
pub extern fn disable() callconv(.c) void;

pub extern fn save_and_disable() callconv(.c) usize;
pub extern fn restore(prev_state: usize) callconv(.c) void;

pub export fn show_invalid_entry_message(ty: u32, esr: usize, addr: usize) void {
    console.print("[Invalid entry message] %s, ESR: %x, address: %x\r\n", 
        .{error_msgs[ty], esr, addr});
}

pub fn enableInterruptController() void {
    var irq_1_cfg: u32 = SYSTEM_TIMER_IRQ_1;

    switch (console.getUart()) {
        console.UartType.mini_uart => irq_1_cfg |= MUART_INTR,
        console.UartType.full_uart => ENABLE_IRQS_2.write(UART_INTR),
    }

    ENABLE_IRQS_1.write(irq_1_cfg);
}

pub export fn handle_irq() void {
    const irq_1: u32 = IRQ_PENDING_1.read();
    const irq_2: u32 = IRQ_PENDING_2.read();
        
    switch (irq_1) {
        0 => {},
        SYSTEM_TIMER_IRQ_1 => timer.handleTimerIrq(),
        MUART_INTR => muart.readAndPush(),
        else => console.print("Unknown pending irq 1: %x", .{irq_1}),
    }

    switch (irq_2) {
        0 => {},
        UART_INTR => fuart.readAndPush(),
        else => console.print("Unknown pending irq 2: %x", .{irq_2}),
    }
}
