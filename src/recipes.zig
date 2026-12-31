const s = @import("steps.zig");
const Sprite = @import("sprites.zig").Sprite;
const rgb = @import("art.zig").rgb;

pub const Country = enum {
    japan,
    vietnam,
    italy,
    usa,
    brazil,
    mexico,
    india,

    pub fn name(self: Country) [:0]const u8 {
        return switch (self) {
            .japan => "Japan",
            .vietnam => "Vietnam",
            .italy => "Italy",
            .usa => "United States",
            .brazil => "Brazil",
            .mexico => "Mexico",
            .india => "India",
        };
    }
};

pub const Kind = enum {
    seafood,
    rice,
    chicken,
    soup,
    breakfast,
    pasta,
    smoothie,
    juice,

    pub fn name(self: Kind) [:0]const u8 {
        return switch (self) {
            .seafood => "Seafood",
            .rice => "Rice dishes",
            .chicken => "Chicken",
            .soup => "Noodle soups",
            .breakfast => "Breakfast",
            .pasta => "Pasta",
            .smoothie => "Smoothies",
            .juice => "Juices",
        };
    }
};

pub const Recipe = struct {
    title: [:0]const u8,
    country: Country,
    kind: Kind,
    steps: []const Course,
};
pub const Course = struct { title: [:0]const u8, step: s.Step };

fn plate(vessel: s.Plate.Vessel, items: []const s.Plate.Item) Course {
    return .{ .title = "Plate it up", .step = .{ .plate = .{ .vessel = vessel, .items = items } } };
}

fn item(food: Sprite, x: f32, y: f32, scale: f32, turn: f32) s.Plate.Item {
    return .{ .food = food, .x = x, .y = y, .scale = scale, .turn = turn };
}

pub const book = [_]Recipe{
    .{ .title = "Sashimi", .country = .japan, .kind = .seafood, .steps = &.{
        .{ .title = "Slice the salmon", .step = .{ .chop = .{ .food = .salmon, .slant = 55 } } },
        plate(.slate, &.{ item(.shiso, -150, 14, 1.15, -24), item(.sashimi, -70, 14, 1.1, -18), item(.sashimi, 0, 0, 1.1, -18), item(.sashimi, 70, -14, 1.1, -18), item(.lemon, 164, 50, 0.8, 12) }),
    } },
    .{ .title = "Tonkatsu Curry", .country = .japan, .kind = .rice, .steps = &.{
        .{ .title = "Bread the pork", .step = .{ .coat = .{ .food = .cutlet, .trays = &.{
            .{ .name = "Flour", .color = rgb(0xffedd1) }, .{ .name = "Egg wash", .color = rgb(0xffce53) }, .{ .name = "Panko", .color = rgb(0xd99244), .crumbs = true },
        } } } },
        .{ .title = "Fry the cutlets", .step = .{ .fry = .{ .look = .oil, .food = .cutlet, .count = 2 } } },
        .{ .title = "Simmer the curry", .step = .{ .heat = .{ .look = .curry, .food = .curry } } },
        plate(.plate, &.{ item(.rice, -84, -18, 1.25, 0), item(.curry, 84, 26, 1.25, 0), item(.tonkatsu, -4, -2, 1.25, -14) }),
    } },
    .{ .title = "Karaage Chicken", .country = .japan, .kind = .chicken, .steps = &.{
        .{ .title = "Mix the marinade", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Soy sauce", .color = rgb(0x9e5129), .amount = 0.33 }, .{ .name = "Sake", .color = rgb(0xffdf9d), .amount = 0.27 },
        } } } },
        .{ .title = "Marinate the chicken", .step = .{ .marinate = .{ .food = .chicken, .minutes = 30 } } },
        .{ .title = "Coat in potato starch", .step = .{ .coat = .{ .food = .chicken, .trays = &.{.{ .name = "Potato starch", .color = rgb(0xffeedb) }} } } },
        .{ .title = "Fry the karaage", .step = .{ .fry = .{ .look = .oil, .food = .chicken, .count = 5 } } },
        .{ .title = "Crisp in the air fryer", .step = .{ .bake = .{ .look = .air_fryer, .food = .chicken, .setting = 220, .seconds = 3.5 } } },
        plate(.plate, &.{ item(.lettuce, -112, 4, 1.25, -8), item(.chicken, -44, -28, 1.05, -15), item(.chicken, 34, 30, 1.1, 12), item(.chicken, 82, -34, 1.05, -21), item(.lemon, 152, 32, 0.85, 15) }),
    } },
    .{ .title = "Bún Bò Huế", .country = .vietnam, .kind = .soup, .steps = &.{
        .{ .title = "Cut the lemongrass", .step = .{ .chop = .{ .food = .lemongrass, .cuts = 4, .slant = -35 } } },
        .{ .title = "Simmer the spicy broth", .step = .{ .heat = .{ .look = .broth } } },
        .{ .title = "Stir in the chili oil", .step = .{ .stir = .{ .look = .pot, .from = rgb(0xf1a257), .to = rgb(0xd75c31) } } },
        plate(.spicy_bowl, &.{ item(.noodles, 0, 6, 1.75, 0), item(.shank, -78, 14, 1.1, -10), item(.basil, 74, -40, 1.05, 12), item(.chili, 104, 34, 0.95, 8) }),
    } },
    .{ .title = "Phở Bò", .country = .vietnam, .kind = .soup, .steps = &.{
        .{ .title = "Slice the beef", .step = .{ .chop = .{ .food = .beef, .cuts = 6 } } },
        .{ .title = "Skim the broth", .step = .{ .skim = .{} } },
        .{ .title = "Boil the rice noodles", .step = .{ .heat = .{ .look = .noodles, .food = .noodles } } },
        plate(.pho_bowl, &.{ item(.noodles, 0, 6, 1.75, 0), item(.beef, 34, -26, 1.15, -8), item(.coriander, -92, 4, 1.05, -8), item(.lime, 124, 40, 0.8, 4) }),
    } },
    .{ .title = "Bánh Mì Thịt Nướng", .country = .vietnam, .kind = .breakfast, .steps = &.{
        .{ .title = "Mix the marinade", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Fish sauce", .color = rgb(0xb8652b), .amount = 0.26 }, .{ .name = "Honey", .color = rgb(0xf5b335), .amount = 0.2 }, .{ .name = "Lemongrass oil", .color = rgb(0xd8d873), .amount = 0.16 },
        } } } },
        .{ .title = "Marinate the pork", .step = .{ .marinate = .{ .food = .pork, .minutes = 45 } } },
        .{ .title = "Slice the carrot and daikon", .step = .{ .chop = .{ .food = .carrot_daikon, .cuts = 6 } } },
        .{ .title = "Grill the pork", .step = .{ .fry = .{ .look = .grill, .food = .pork, .count = 3, .sides = 2, .seconds = 3.5 } } },
        .{ .title = "Toast the baguette", .step = .{ .bake = .{ .look = .toaster, .food = .baguette, .setting = 180 } } },
        plate(.plate, &.{ item(.baguette, 0, 22, 1.65, -6), item(.pork, -78, 14, 1.05, -14), item(.pork, 42, 2, 1.05, -14), item(.pickles, -16, -16, 1.35, -6), item(.coriander, 108, -36, 0.95, 14), item(.chili, -122, 26, 0.75, -10) }),
    } },
    .{ .title = "Seared Salmon", .country = .usa, .kind = .seafood, .steps = &.{
        .{ .title = "Portion the fillet", .step = .{ .chop = .{ .food = .salmon, .cuts = 2 } } },
        .{ .title = "Brush with lemon butter", .step = .{ .brush = .{ .food = .fillet, .glaze = rgb(0xffbf63) } } },
        .{ .title = "Sear both sides", .step = .{ .fry = .{ .look = .pan, .food = .fillet, .count = 2, .sides = 2 } } },
        .{ .title = "Finish in the oven", .step = .{ .bake = .{ .look = .oven, .food = .fillet, .setting = 200 } } },
        plate(.plate, &.{ item(.lettuce, -124, -12, 1.25, -20), item(.fillet, -10, 4, 1.35, -12), item(.lemon, 140, 34, 0.95, 10) }),
    } },
    .{ .title = "Japanese Eel Rice", .country = .japan, .kind = .rice, .steps = &.{
        .{ .title = "Measure the tare sauce", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Soy sauce", .color = rgb(0x834124), .amount = 0.3 }, .{ .name = "Mirin", .color = rgb(0xe4a651), .amount = 0.24 },
        } } } },
        .{ .title = "Glaze the eel", .step = .{ .brush = .{ .food = .eel, .glaze = rgb(0xa44a35) } } },
        .{ .title = "Grill both sides", .step = .{ .fry = .{ .look = .grill, .food = .eel, .count = 2, .sides = 2, .seconds = 3.5 } } },
        plate(.box, &.{ item(.rice, 0, 2, 1.95, 0), item(.eel, -46, -28, 1.15, -12), item(.eel, 40, 36, 1.15, -12), item(.shiso, 168, -58, 0.8, -20) }),
    } },
    .{ .title = "Omurice", .country = .japan, .kind = .breakfast, .steps = &.{
        .{ .title = "Crack the eggs", .step = .{ .crack = .{} } },
        .{ .title = "Whisk the eggs", .step = .{ .stir = .{ .look = .bowl, .from = rgb(0xffb02e), .to = rgb(0xffdc72), .turns = 5 } } },
        .{ .title = "Stir-fry the rice", .step = .{ .stir = .{ .look = .pan, .from = rgb(0x6b4a2f), .to = rgb(0xe8541f), .turns = 5, .food = .rice } } },
        .{ .title = "Cook the omelet", .step = .{ .fry = .{ .look = .pan, .food = .omelet, .count = 1, .seconds = 4.5 } } },
        plate(.plate, &.{ item(.rice, 0, 20, 1.35, 0), item(.ketchup_omelet, -8, 0, 1.5, -8), item(.parsley, 156, 6, 0.95, 10) }),
    } },
    .{ .title = "Carbonara", .country = .italy, .kind = .pasta, .steps = &.{
        .{ .title = "Dice the guanciale", .step = .{ .chop = .{ .food = .guanciale, .cuts = 5 } } },
        .{ .title = "Crack the eggs", .step = .{ .crack = .{ .eggs = 2 } } },
        .{ .title = "Boil the spaghetti", .step = .{ .heat = .{ .look = .noodles, .food = .spaghetti } } },
        .{ .title = "Toss pasta with the sauce", .step = .{ .stir = .{ .look = .pan, .from = rgb(0x6b4a2f), .to = rgb(0xffdf8a), .turns = 6, .food = .spaghetti } } },
        plate(.plate, &.{ item(.spaghetti, 0, 5, 1.75, 0), item(.guanciale, -72, -12, 0.95, 12), item(.guanciale, 72, 22, 0.95, -20), item(.yolk, 2, -16, 1.05, 0) }),
    } },
    .{ .title = "Avocado Smoothie", .country = .brazil, .kind = .smoothie, .steps = &.{
        .{ .title = "Slice the avocado", .step = .{ .chop = .{ .food = .avocado, .cuts = 4 } } },
        .{ .title = "Add milk and syrup", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Milk", .color = rgb(0xfff1dd), .amount = 0.53 }, .{ .name = "Syrup", .color = rgb(0xf4ba70), .amount = 0.17 },
        } } } },
        .{ .title = "Blend until creamy", .step = .{ .blend = .{ .from = rgb(0x81ab46), .to = rgb(0xc3e879) } } },
        plate(.glass, &.{ item(.smoothie, 0, 0, 1.4, 0), item(.mint, -46, -84, 0.85, -14) }),
    } },
    .{ .title = "Agua de Naranja", .country = .mexico, .kind = .juice, .steps = &.{
        .{ .title = "Halve the oranges", .step = .{ .chop = .{ .food = .oranges, .cuts = 3 } } },
        .{ .title = "Press the oranges", .step = .{ .juice = .{ .fruit = .orange, .color = rgb(0xffa833) } } },
        .{ .title = "Add juice and water", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Orange juice", .color = rgb(0xffa833), .amount = 0.47 }, .{ .name = "Cold water", .color = rgb(0xa5e3f6), .amount = 0.27 },
        } } } },
        plate(.glass, &.{ item(.orange_juice, 0, 0, 1.4, 0), item(.orange, -62, -76, 0.85, -12) }),
    } },
    .{ .title = "Mango Juice", .country = .india, .kind = .juice, .steps = &.{
        .{ .title = "Cut the mango", .step = .{ .chop = .{ .food = .mango, .cuts = 4 } } },
        .{ .title = "Blend with chilled water", .step = .{ .blend = .{ .from = rgb(0xfa922a), .to = rgb(0xffcd42) } } },
        plate(.glass, &.{ item(.mango_juice, 0, 0, 1.4, 0), item(.lime, -62, -76, 0.85, 5) }),
    } },
};

comptime {
    for (book) |recipe| {
        if (recipe.steps.len == 0 or recipe.steps[recipe.steps.len - 1].step != .plate) @compileError("Recipes must end with plating");
        for (recipe.steps) |course| switch (course.step) {
            .pour => |p| {
                if (p.liquids.len == 0 or p.liquids.len > p.tops.len) @compileError("Invalid liquid count");
                var max_fill: f32 = 0;
                for (p.liquids) |l| {
                    if (l.amount <= 0) @compileError("Pour amounts must be positive");
                    max_fill += l.amount;
                }
                if (max_fill > 1) @compileError("Pour targets overflow the jug");
            },
            .fry => |f| if (f.count == 0 or f.count > f.pieces.len or f.sides == 0 or f.seconds <= 0) @compileError("Invalid fry settings"),
            .bake => |b| {
                const stop = (b.setting - s.Bake.lowest) / s.Bake.notch(b.look);
                if (stop < 1 or b.setting > s.Bake.highest or stop != @round(stop)) @compileError("The dial cannot stop at this setting");
            },
            .juice => |j| if (j.count == 0) @compileError("Nothing to juice"),
            .crack => |c| if (c.eggs == 0 or c.eggs > c.results.len) @compileError("Invalid egg count"),
            .plate => |p| if (p.items.len == 0 or p.items.len > s.Plate.max_items) @compileError("Invalid plate item count"),
            .coat => |c| if (c.trays.len < 1 or c.trays.len > 3) @compileError("Invalid tray count"),
            else => {},
        };
    }
}
