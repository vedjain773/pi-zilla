const mailbox = @import("mailbox.zig");

pub const TAG = enum(u32) {
    alloc = 0x40001,
    release = 0x48001,
    blank_screen = 0x40002,
    set_phy_hw = 0x48003,
    set_virt_hw = 0x48004,
    set_depth = 0x48005,
    set_pix_odr = 0x48006,
    get_pitch = 0x40008,
};

var height: u32 = 0;
var width: u32 = 0;
var pitch: u32 = 0;
var isrgb: u32 = 0;
var fb: [*]volatile u32 = undefined; 

pub fn init() void {
    var mb_buf: [30]u32 align(16) = undefined;
    const mb_ptr: *volatile [30]u32 = &mb_buf;

    mb_ptr[0] = 30 * 4;
    mb_ptr[1] = @backingInt(mailbox.RQC.code);

    mb_ptr[2] = @backingInt(TAG.set_phy_hw);
    mb_ptr[3] = 8;
    mb_ptr[4] = 0;
    mb_ptr[5] = 640;
    mb_ptr[6] = 480;

    mb_ptr[7] = @backingInt(TAG.set_virt_hw);
    mb_ptr[8] = 8;
    mb_ptr[9] = 0;
    mb_ptr[10] = 640;
    mb_ptr[11] = 480;

    mb_ptr[12] = @backingInt(TAG.set_depth);
    mb_ptr[13] = 4;
    mb_ptr[14] = 0;
    mb_ptr[15] = 32;

    mb_ptr[16] = @backingInt(TAG.set_pix_odr);
    mb_ptr[17] = 4;
    mb_ptr[18] = 0;
    mb_ptr[19] = 1;

    mb_ptr[20] = @backingInt(TAG.alloc);
    mb_ptr[21] = 8;
    mb_ptr[22] = 0;
    mb_ptr[23] = 4096;
    mb_ptr[24] = 0;

    mb_ptr[25] = @backingInt(TAG.get_pitch);
    mb_ptr[26] = 4;
    mb_ptr[27] = 0;
    mb_ptr[28] = 0;

    mb_ptr[29] = mailbox.END_TAG;

    if (mailbox.mailboxCall(mb_ptr, mailbox.MB_CH.prop)) {
        mb_ptr[23] &= 0x3fffffff;
        width = mb_ptr[5];
        height = mb_ptr[6];
        pitch = mb_ptr[28];
        isrgb = mb_ptr[19];
        fb = @ptrFromInt(mb_ptr[23]);
    }
}

pub fn clrScreen() void {
    @memset(fb[0..307200], 0x0000_0000);
}

pub fn drawBlankPix(x: u32, y: u32) void {
    if (x > width or y > height)
        return;

    const offset: u32 = (y * 640) + x;
    fb[offset] = 0x0000_0000;
}

pub fn drawBlankLineH(x1: u32, x2: u32, y: u32) void {
    for (x1..x2) |i| {
        const i_32: u32 = @intCast(i);
        drawBlankPix(i_32, y);
    }
}

pub fn drawPixel(x: u32, y: u32) void {
    if (x > width or y > height)
        return;

    const offset: u32 = (y * 640) + x;
    fb[offset] = 0xffff_ffff;
}

pub fn drawLineH(x1: u32, x2: u32, y: u32) void {
    for (x1..x2) |i| {
        const i_32: u32 = @intCast(i);
        drawPixel(i_32, y);
    }
}

pub fn drawLineV(y1: u32, y2: u32, x: u32) void {
    for (y1..y2) |j| {
        const j_u32: u32 = @intCast(j);
        drawPixel(x, j_u32);
    }
}

pub fn updateLineH(x1: u32, x2: u32, nx1: u32, nx2: u32, y: u32) void {
    if (nx2 > x2 and nx1 > x1) {
        drawLineH(x2, nx2, y);
        drawBlankLineH(x1, nx1, y);
        return;
    }

    if (nx1 < x1 and nx2 < x2) {
        drawLineH(nx1, x1, y);
        drawBlankLineH(nx2, x2, y);
        return;
    }

    return;
}

pub fn drawRectangle(x1: u32, y1: u32, x2: u32, y2: u32) void {
    drawLineH(x1, x2, y1);
    drawLineH(x1, x2, y2);

    drawLineV(y1, y2, x1);
    drawLineV(y1, y2, x2);
}
