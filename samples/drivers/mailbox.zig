const timer = @import("irq").timer;
const irq = @import("irq").irq;

const console = @import("drivers").console;
const mailbox = @import("drivers").mailbox;

const utils = @import("lib").utils;
const panic_handler = @import("lib").panic;

const fork = @import("sched").fork;
const scheduler = @import("sched").scheduler;

pub const panic = panic_handler;

const FIRM_REV: u32 = 0x00000001;
const BOARD_MODEL: u32 = 0x00010001;
const BOARD_REV: u32 = 0x00010002;
const ARM_MEM: u32 = 0x00010005;

var data: [5]u32 = undefined;

export fn kernel_main() noreturn {
    console.setUart(console.UartType.full_uart);
    irq.vector_init();

    irq.enableInterruptController();
    irq.enable();
    
    var mb_buf: [30]u32 align(16) = undefined;
    const mb_ptr: *volatile [30]u32 = &mb_buf;

    mb_ptr[0] = 20 * 4;
    mb_ptr[1] = mailbox.REQUEST_CODE;

    mb_ptr[2] = FIRM_REV;
    mb_ptr[3] = 4;
    mb_ptr[4] = 0;
    mb_ptr[5] = 0;

    mb_ptr[6] = BOARD_MODEL;
    mb_ptr[7] = 4;
    mb_ptr[8] = 0;
    mb_ptr[9] = 0;

    mb_ptr[10] = BOARD_REV;
    mb_ptr[11] = 4;
    mb_ptr[12] = 0;
    mb_ptr[13] = 0;

    mb_ptr[14] = ARM_MEM;
    mb_ptr[15] = 8;
    mb_ptr[16] = 0;
    mb_ptr[17] = 0;
    mb_ptr[18] = 0;

    mb_ptr[19] = mailbox.END_TAG;

    if (mailbox.mailboxCall(mb_ptr, mailbox.MAILBOX_CH_PROP)) {
        data[0] = mb_ptr[5];
        data[1] = mb_ptr[9];
        data[2] = mb_ptr[13];
        data[3] = mb_ptr[17];
        data[4] = mb_ptr[18];
    }

    console.print("Mailbox data: \n", .{});
    console.print("Firmware revision: %d\n", .{data[0]});
    console.print("Board Model: %d\n", .{data[1]});
    console.print("Board Revision: %x\n", .{data[2]});
    console.print("Arm Memory base address: %d\n", .{data[3]});
    console.print("Arm Memory size: %x\n", .{data[4]});

    while (true) {}
}
