const timer = @import("irq").timer;
const irq = @import("irq").irq;

const console = @import("drivers").console;
const muart = @import("drivers").muart;

const utils = @import("lib").utils;
const panic_handler = @import("lib").panic;

const fork = @import("sched").fork;
const scheduler = @import("sched").scheduler;

pub const panic = panic_handler;

export fn kernel_main() noreturn {
    console.setUart(console.UartType.mini_uart);
    irq.vector_init();

    irq.enableInterruptController();
    irq.enable();
    
    // Echo characters
    while (true) {
        const ch = muart.recv();

        if (ch != 0) {
            muart.send(ch);
        } else {
            asm volatile ("wfi");
        }
    }
}
