//256 byte ring buffer
pub const UARTBuffer = struct {
    buf: [256]u8 = undefined,
    head: usize = 0, 
    tail: usize = 0,
    dropped: usize = 0,

    pub fn push(self: *UARTBuffer, ch: u8) void {
        var next = self.head + 1;
        if (next > 255) {
            next = 0;
        }

        const tail = @atomicLoad(usize, &self.tail, .acquire);
        if (next == tail) {
            self.dropped += 1;
        }
        
        self.buf[self.head] = ch;
        @atomicStore(usize, &self.head, next, .release);
    }

    pub fn pop(self: *UARTBuffer) u8 {
        var next: usize = undefined;

        const head = @atomicLoad(usize, &self.head, .acquire);
        if (head == self.tail) {
            return 0;
        }

        next = self.tail + 1;
        if (next > 255) {
            next = 0;
        }

        const popped = self.buf[self.tail];
        @atomicStore(usize, &self.tail, next, .release);

        return popped;
    }
};
