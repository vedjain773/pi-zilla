const mm = @import("mm.zig");

const HeapHdr = struct {
    start: usize,
    size: usize,
    free: bool,
    next: ?*HeapHdr,
};

const hdr_size = @sizeOf(HeapHdr);
const min_block_size = 32;
var heap: ?*HeapHdr = null;

fn align16(size: usize) usize {
    const align_const: usize = 15;
    return (size + align_const) & ~align_const;
}

pub fn init() void {
    const addr = mm.allocPage();
    heap = @ptrFromInt(addr);

    heap.?.* = .{
        .start = addr,
        .size = 1 << 12,
        .free = true,
        .next = null,
    };
}

fn addNewPage() usize {
    const addr = mm.allocPage();
    var last_block: ?*HeapHdr = heap;

    while (last_block.?.next != null) : (last_block = last_block.?.next) {}

    const new_block: *HeapHdr = @ptrFromInt(addr);
    last_block.?.next = new_block;

    new_block.* = .{
        .start = addr,
        .size = 1 << 12,
        .free = true,
        .next = null,
    };

    return addr; 
}

pub fn kMalloc(size: usize) usize {
    var heap_chunk: ?*HeapHdr = heap;
    const total_size = align16(size + hdr_size);
        
    //Find a heap chunk atleast 'total_size' bytes wide
    while (heap_chunk != null) {
        if (heap_chunk.?.size >= total_size and heap_chunk.?.free) {
            break;
        } else {
            heap_chunk = heap_chunk.?.next;
        }
    }

    var chunk: *HeapHdr = heap_chunk orelse @ptrFromInt(addNewPage());

    //Split the chunk into suitable sections
    const chunk_size = chunk.size;
    const next_chunk: ?*HeapHdr = chunk.next;

    const start_addr = chunk.start;
    const split_addr = start_addr + total_size;

    chunk.free = false;
    const rem_space = chunk_size - total_size;

    if (rem_space > min_block_size) {
        chunk.size = total_size;

        const new_chunk: *HeapHdr = @ptrFromInt(split_addr);
        chunk.next = new_chunk;

        new_chunk.* = .{
            .start = split_addr,
            .size = chunk_size - total_size,
            .free = true,
            .next = next_chunk,
        };
    }

    return start_addr + hdr_size;
}

pub fn kFree(addr: usize) void {
    var heap_chunk: ?*HeapHdr = heap;
    const off_addr = addr - hdr_size;

    //Find a heap chunk with start addr = addr
    while (heap_chunk != null) {
        if (heap_chunk.?.start == off_addr) {
            break;
        } else {
            heap_chunk = heap_chunk.?.next;
        }
    }

    //Free the chunk
    const chunk = heap_chunk.?;
    chunk.free = true;
    const next_chunk = chunk.next;

    //Check if the next chunk is free, if so, merge it
    //with the current block
    if (next_chunk != null) {
        if (next_chunk.?.free) {
            const next_next_chunk = next_chunk.?.next;
            const next_size = next_chunk.?.size;

            heap_chunk.?.size += next_size;
            heap_chunk.?.next = next_next_chunk;
        }
    }
}
