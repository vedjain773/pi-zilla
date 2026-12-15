pub const Reg = @import("mmio.zig").Reg;
pub const console = @import("console.zig");
pub const mailbox = @import("mailbox.zig");
pub const framebuffer = @import("framebuffer.zig");
pub const fuart = @import("uart/pl011.zig");
pub const muart = @import("uart/mini.zig");
pub const gpio = @import("gpio.zig");
pub const i2c = @import("i2c.zig");
