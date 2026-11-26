const timer = @import("irq").timer;
const irq = @import("irq").irq;

const console = @import("drivers").console;
const panic_handler = @import("lib").panic;
const heap = @import("mm").heap;

const fork = @import("sched").fork;
const scheduler = @import("sched").scheduler;

pub const panic = panic_handler.PanicHandler;

fn task1(arr: usize) callconv(.c) noreturn {
    while (true) {
        const str: *const [5:0]u8 = @ptrFromInt(arr);
        console.print("Running: %s\n", .{str});
        scheduler.sleep(5);
    }
}

export fn kernel_main() noreturn {
    console.setUart(console.UartType.mini_uart);

    irq.vector_init();
    timer.timerInit();

    irq.enableInterruptController();
    irq.enable();

    heap.init();
    const dyna = heap.kMalloc(256);
    const dynb = heap.kMalloc(512);

    console.print("dyna: %x, dynb: %x\n", .{ dyna, dynb });
    const ptr_a: *u32 = @ptrFromInt(dyna);
    const ptr_b: *u32 = @ptrFromInt(dynb);

    ptr_a.* = 5;
    ptr_b.* = 47;

    heap.kFree(dynb);
    heap.kFree(dyna);

    scheduler.initTasks();

    fork.copyProcess(@intFromPtr(&task1), @intFromPtr("task1")) 
        catch console.print("Failed to create task 1\n", .{});

    while (true) {
        scheduler.schedule();
    }
}
