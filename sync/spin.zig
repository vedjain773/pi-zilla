const irq = @import("irq").irq;

//locked = 0 -> unlocked
//locked = 1 -> locked
pub const SpinLock = struct {
    locked: usize,

    pub fn init() SpinLock {
        return SpinLock {
            .locked = 0
        };
    }

    pub fn lock(self: *SpinLock) usize {
        const state = irq.save_and_disable();
        while (@cmpxchgStrong(usize, &self.locked, 0, 1, .release, .acquire) != null) {}
        return state;
    }

    pub fn tryLock(self: *SpinLock) ?usize {
        const state = irq.save_and_disable();
        if (@cmpxchgStrong(usize, &self.locked, 0, 1, .release, .acquire) != null) { 
            irq.restore(state);
            return null; 
        }
        return state;
    }

    pub fn unlock(self: *SpinLock, prev_state: usize) void {
        @atomicStore(usize, &self.locked, 0, .release);
        irq.restore(prev_state);
    } 
};
