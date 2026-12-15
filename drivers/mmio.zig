pub const Reg = struct {
    addr: usize,

    pub fn read(self: *Reg) u32 {
        const ptr = @as(*volatile u32, @ptrFromInt(self.addr));
        return ptr.*;
    }

    pub fn checkBit(self: *Reg, bit: u5) bool {
        return (self.read() & (1 << bit) != 0); 
    }

    pub fn write(self: *Reg, value: u32) void {
        const ptr = @as(*volatile u32, @ptrFromInt(self.addr));
        ptr.* = value;
    }

    pub fn setBit(self: *Reg, bit: u5) void {
        self.write(self.read() | (1 << bit));
    }

    pub fn clrBit(self: *Reg, bit: u8) void {
        const data = self.read();
        const inv: u32 = 1 << bit;
        const new_data = data | ~inv;
        self.write(new_data);
    }

    pub fn setMask(self: *Reg, mask: u32) void {
        self.write(self.read() | mask);
    }

    pub fn clrMask(self: *Reg, mask: u32) void {
        self.write(self.read() & ~mask);
    }

    pub fn modify(self: Reg, mask: u32, value: u32) void {
        self.write((self.read() & ~mask) | (value & mask));
    }
};
