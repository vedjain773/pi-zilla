const timer = @import("irq").timer;
const irq = @import("irq").irq;

const console = @import("drivers").console;
const panic_handler = @import("lib").panic;
const heap = @import("mm").heap;

pub const panic = panic_handler;

export fn kernel_main() noreturn {
    console.setUart(console.UartType.full_uart);

    irq.vector_init();
    timer.timerInit();

    irq.enableInterruptController();
    irq.enable();

    const num: ?u32 = null;
    const inv_num = num.?;

    console.print("Number: %d\n", .{inv_num});
}
