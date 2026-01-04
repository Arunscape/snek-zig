const std = @import("std");

// Import the C header
const c = @cImport({
    @cInclude("raylib.h");
});

const SCREEN_WIDTH = 800;
const SCREEN_HEIGHT = 600;
const GRID_SIZE = 20;

// Helper to match Raylib's C define for colors
const RED = c.Color{ .r = 230, .g = 41, .b = 55, .a = 255 };
const DARKGREEN = c.Color{ .r = 0, .g = 117, .b = 44, .a = 255 };
const RAYWHITE = c.Color{ .r = 245, .g = 245, .b = 245, .a = 255 };
const DARKGRAY = c.Color{ .r = 80, .g = 80, .b = 80, .a = 255 };

const Direction = enum { up, down, left, right };

const Snake = struct {
    body: std.ArrayList(c.Vector2),
    dir: Direction,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) !Snake {
         var body = std.ArrayList(c.Vector2){ .items = &.{}, .capacity = 0 };

        
        try body.append(allocator, c.Vector2{ .x = 10, .y = 10 });
        try body.append(allocator, c.Vector2{ .x = 10, .y = 11 });
        try body.append(allocator, c.Vector2{ .x = 10, .y = 12 });
        
        return Snake{ .body = body, .dir = .up, .allocator = allocator };
    }

    pub fn deinit(self: *Snake) void {
        self.body.deinit(self.allocator);
    }
    
    pub fn move(self: *Snake, grow: bool) !void {
        const head = self.body.items[0];
        var new_head = head;

        switch (self.dir) {
            .up => new_head.y -= 1,
            .down => new_head.y += 1,
            .left => new_head.x -= 1,
            .right => new_head.x += 1,
        }

        try self.body.insert(self.allocator, 0, new_head);

        if (!grow) {
            _ = self.body.pop();
        }
    }

    pub fn checkSelfCollision(self: Snake) bool {
        const head = self.body.items[0];
        // Start loop at 1 to skip the head itself
        for (self.body.items[1..]) |segment| {
            if (head.x == segment.x and head.y == segment.y) return true;
        }
        return false;
    }
};


pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Call C functions directly (PascalCase)
    c.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Zig Snake - C Import");
    defer c.CloseWindow();
    c.SetTargetFPS(10);

    var snake = try Snake.init(allocator);
    defer snake.deinit();
    
    var food = c.Vector2{ .x = 15, .y = 15 };
    var game_over = false;

    while (!c.WindowShouldClose()) {
        if (!game_over) {
            // C constants like KEY_UP are available in the `c` namespace
            if (c.IsKeyPressed(c.KEY_UP) and snake.dir != .down) snake.dir = .up;
            if (c.IsKeyPressed(c.KEY_DOWN) and snake.dir != .up) snake.dir = .down;
            if (c.IsKeyPressed(c.KEY_LEFT) and snake.dir != .right) snake.dir = .left;
            if (c.IsKeyPressed(c.KEY_RIGHT) and snake.dir != .left) snake.dir = .right;

            const head = snake.body.items[0];
            var will_grow = false;

            if (head.x == food.x and head.y == food.y) {
                will_grow = true;
                food.x = @floatFromInt(c.GetRandomValue(0, (SCREEN_WIDTH / GRID_SIZE) - 1));
                food.y = @floatFromInt(c.GetRandomValue(0, (SCREEN_HEIGHT / GRID_SIZE) - 1));
            }

            try snake.move(will_grow);

            const new_head = snake.body.items[0];
            if (new_head.x < 0 or new_head.x >= SCREEN_WIDTH / GRID_SIZE or 
                new_head.y < 0 or new_head.y >= SCREEN_HEIGHT / GRID_SIZE) {
                game_over = true;
            }
            if (snake.checkSelfCollision()) game_over = true;
        } else {
            if (c.IsKeyPressed(c.KEY_R)) {
                snake.deinit();
                snake = try Snake.init(allocator);
                game_over = false;
            }
        }

        c.BeginDrawing();
        defer c.EndDrawing();

        c.ClearBackground(RAYWHITE);

        if (!game_over) {
            // Note: C functions expect C types (c_int), so we often cast
            c.DrawRectangle(
                @as(c_int, @intFromFloat(food.x)) * GRID_SIZE, 
                @as(c_int, @intFromFloat(food.y)) * GRID_SIZE, 
                GRID_SIZE, GRID_SIZE, RED
            );

            for (snake.body.items) |segment| {
                c.DrawRectangle(
                    @as(c_int, @intFromFloat(segment.x)) * GRID_SIZE, 
                    @as(c_int, @intFromFloat(segment.y)) * GRID_SIZE, 
                    GRID_SIZE, GRID_SIZE, DARKGREEN
                );
            }
        } else {
            c.DrawText("GAME OVER", 300, 250, 40, RED);
            c.DrawText("Press 'R' to Restart", 280, 300, 20, DARKGRAY);
        }
    }
}

