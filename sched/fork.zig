const scheduler = @import("scheduler.zig");
const task = @import("task.zig");

const mm = @import("mm").mm;
const entry = @import("boot").entry;

const Task = task.Task;
const State = task.State;

const err = error.NullAssignment;

pub fn copyProcess(func: usize, arg: usize) !void {
    scheduler.preemptDisable();
    const proc: ?*Task = @as(?*Task, @ptrFromInt(mm.allocPage()));

    const proc_ptr: *Task = proc orelse return err;
    
    proc_ptr.*.priority = 1;
    proc_ptr.*.state = State.TASK_RUNNING;
    proc_ptr.*.counter = proc_ptr.*.priority;

    proc_ptr.*.preempt_count = 1;

    proc_ptr.*.cpu_cxt.x19 = func;
    proc_ptr.*.cpu_cxt.x20 = arg;
    proc_ptr.*.cpu_cxt.pc = @intFromPtr(&entry.ret_from_fork);
    proc_ptr.*.cpu_cxt.sp = @intFromPtr(proc_ptr) + scheduler.THREAD_SIZE;

    const pid: usize = scheduler.num_tasks;
    scheduler.num_tasks += 1;
    scheduler.tasks[pid] = proc_ptr;

    scheduler.preemptEnable();
}
