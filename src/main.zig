const std = @import("std");
const assert = std.debug.assert;
const Certificate = std.crypto.Certificate;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const url = args[1];
    const now = std.Io.Clock.real.now(io);

    var root_ca: Certificate.Bundle = .empty;
    if (args.len > 2) {
        const ca_path = args[2];
        try root_ca.addCertsFromFilePathAbsolute(gpa, io, now, ca_path);
    } else {
        try root_ca.rescan(gpa, io, now);
    }

    var client = std.http.Client{
        .io = io,
        .allocator = gpa,
        .ca_bundle = root_ca,
        .now = now,
    };
    defer client.deinit();

    const result = try client.fetch(.{
        .location = .{ .url = url },
    });
    assert(result.status == .ok);
}
