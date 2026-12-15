const gpios = @import("drivers").gpio;
const utils = @import("lib").utils;
const scheduler = @import("sched").scheduler;

const Reg = @import("drivers").Reg;
const BASE: usize = gpios.BASE;

pub var TIMER_CS: Reg = .{ .addr = BASE + 0x00003000 };
pub var TIMER_CLO: Reg = .{ .addr = BASE + 0x00003004 };
pub var TIMER_CHI: Reg = .{ .addr = BASE + 0x00003008 };
pub var TIMER_C1: Reg = .{ .addr = BASE + 0x00003010 };

pub const TIMER_CS_M0: u32 = (1 << 0);
pub const TIMER_CS_M1: u32 = (1 << 1);
pub const TIMER_CS_M2: u32 = (1 << 2);
pub const TIMER_CS_M3: u32 = (1 << 3);

const interval: u32 = 200000;
var curr_val: u32 = 0;

pub fn getTimerVal() u32 {
    return TIMER_CLO.read();
}

pub fn timerInit() void {
    //Read current free-timer value
    curr_val = TIMER_CLO.read();

    //Add interval to the curerent value to make sure that the next Interrupt
    //fires at after that interval
    curr_val += interval;

    //write this value to the first compare register
    TIMER_C1.write(curr_val);
}

pub fn handleTimerIrq() void {
    //Increase the current value by the interval to make sure another Interrupt
    //fires after said interval and write this value to the first compare reg
    curr_val += interval;
    TIMER_C1.write(curr_val);

    //Acknowledge the interrupt
    TIMER_CS.write(TIMER_CS_M1);

    scheduler.timerTick();
}
