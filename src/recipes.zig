const s = @import("steps.zig");
const art = @import("sprites.zig");
const rgb = art.rgb;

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
    art: art.Sprite,
    steps: []const Course,
};
pub const Course = struct { title: [:0]const u8, step: s.Step };

fn plate(vessel: s.Plate.Vessel, items: []const s.Plate.Item) Course {
    return .{ .title = "Plate it up", .step = .{ .plate = .{ .vessel = vessel, .items = items } } };
}

fn item(food: art.Sprite, x: f32, y: f32, scale: f32, turn: f32) s.Plate.Item {
    return .{ .food = food, .x = x, .y = y, .scale = scale, .turn = turn };
}

pub const book = [_]Recipe{
    .{ .title = "Sashimi", .country = .japan, .kind = .seafood, .art = .sashimi, .steps = &.{
        .{ .title = "Slice the salmon", .step = .{ .chop = .{ .food = art.salmon, .slant = 55 } } },
        plate(.slate, &.{ item(.leaf, -140, 18, 0.8, -20), item(.sashimi, -67, 12, 1, -18), item(.sashimi, 0, 0, 1, -18), item(.sashimi, 67, -12, 1, -18), item(.lemon, 153, 44, 0.5, 12) }),
    } },
    .{ .title = "Tonkatsu Curry", .country = .japan, .kind = .rice, .art = .cutlet, .steps = &.{
        .{ .title = "Bread the pork", .step = .{ .coat = .{ .food = .cutlet, .trays = &.{
            .{ .name = "Flour", .color = rgb(0xffedd1) }, .{ .name = "Egg wash", .color = rgb(0xffce53) }, .{ .name = "Panko", .color = rgb(0xd99244), .crumbs = true },
        } } } },
        .{ .title = "Fry the cutlets", .step = .{ .fry = .{ .look = .oil, .food = .cutlet, .count = 2 } } },
        .{ .title = "Simmer the curry", .step = .{ .heat = .{ .look = .curry } } },
        plate(.plate, &.{ item(.rice, -92, -21, 1.2, 0), item(.curry, 72, 25, 1.2, 0), item(.cutlet, -6, 0, 1.2, -19) }),
    } },
    .{ .title = "Karaage Chicken", .country = .japan, .kind = .chicken, .art = .chicken, .steps = &.{
        .{ .title = "Mix the marinade", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Soy sauce", .color = rgb(0x9e5129), .amount = 0.33 }, .{ .name = "Sake", .color = rgb(0xffdf9d), .amount = 0.27 },
        } } } },
        .{ .title = "Marinate the chicken", .step = .{ .marinate = .{ .food = .chicken, .minutes = 30 } } },
        .{ .title = "Coat in potato starch", .step = .{ .coat = .{ .food = .chicken, .trays = &.{.{ .name = "Potato starch", .color = rgb(0xffeedb) }} } } },
        .{ .title = "Fry the karaage", .step = .{ .fry = .{ .look = .oil, .food = .chicken, .count = 5 } } },
        .{ .title = "Crisp in the air fryer", .step = .{ .bake = .{ .look = .air_fryer, .food = .chicken, .setting = 220, .seconds = 3.5 } } },
        plate(.plate, &.{ item(.leaf, -120, 14, 1, 0), item(.chicken, -47, -20, 0.94, -15), item(.chicken, 26, 27, 1, 12), item(.chicken, 76, -29, 0.95, -21), item(.lemon, 143, 39, 0.6, 15) }),
    } },
    .{ .title = "Bún Bò Huế", .country = .vietnam, .kind = .soup, .art = .spicy_soup, .steps = &.{
        .{ .title = "Cut the lemongrass", .step = .{ .chop = .{ .food = art.lemongrass, .cuts = 4, .slant = -35 } } },
        .{ .title = "Simmer the spicy broth", .step = .{ .heat = .{ .look = .broth } } },
        .{ .title = "Stir in the chili oil", .step = .{ .stir = .{ .look = .pot, .from = rgb(0xf1a257), .to = rgb(0xd75c31) } } },
        plate(.bowl, &.{ item(.spicy_soup, 0, 0, 1.5, 0), item(.beef, -84, 20, 0.8, -18), item(.leaf, 86, -28, 0.7, 30), item(.chili, 104, 29, 0.7, 8) }),
    } },
    .{ .title = "Phở Bò", .country = .vietnam, .kind = .soup, .art = .pho, .steps = &.{
        .{ .title = "Slice the beef", .step = .{ .chop = .{ .food = art.beef, .cuts = 6 } } },
        .{ .title = "Skim the broth", .step = .{ .skim = .{} } },
        .{ .title = "Boil the rice noodles", .step = .{ .heat = .{ .look = .noodles } } },
        plate(.bowl, &.{ item(.pho, 0, 0, 1.5, 0), item(.beef, 44, -27, 0.82, -21), item(.leaf, -75, 24, 0.8, 12), item(.lime, 112, 37, 0.52, 4) }),
    } },
    .{ .title = "Bánh Mì Thịt Nướng", .country = .vietnam, .kind = .breakfast, .art = .banh_mi, .steps = &.{
        .{ .title = "Mix the marinade", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Fish sauce", .color = rgb(0xb8652b), .amount = 0.26 }, .{ .name = "Honey", .color = rgb(0xf5b335), .amount = 0.2 }, .{ .name = "Lemongrass oil", .color = rgb(0xd8d873), .amount = 0.16 },
        } } } },
        .{ .title = "Marinate the pork", .step = .{ .marinate = .{ .food = .pork, .minutes = 45 } } },
        .{ .title = "Slice the carrot and daikon", .step = .{ .chop = .{ .food = art.carrot, .cuts = 6 } } },
        .{ .title = "Grill the pork", .step = .{ .fry = .{ .look = .grill, .food = .pork, .count = 3, .sides = 2, .seconds = 3.5 } } },
        .{ .title = "Toast the baguette", .step = .{ .bake = .{ .look = .toaster, .food = .baguette, .setting = 180 } } },
        plate(.plate, &.{ item(.baguette, 0, 22, 1.6, -6), item(.pork, -74, 14, 0.95, -14), item(.pork, 40, 4, 0.95, -14), item(.pickles, -14, -12, 1.25, -6), item(.leaf, 98, -16, 0.75, -10), item(.chili, -122, 14, 0.6, 0) }),
    } },
    .{ .title = "Seared Salmon", .country = .usa, .kind = .seafood, .art = .fillet, .steps = &.{
        .{ .title = "Portion the fillet", .step = .{ .chop = .{ .food = art.salmon, .cuts = 2 } } },
        .{ .title = "Brush with lemon butter", .step = .{ .brush = .{ .food = .fillet, .glaze = rgb(0xffbf63) } } },
        .{ .title = "Sear both sides", .step = .{ .fry = .{ .look = .pan, .food = .fillet, .count = 2, .sides = 2 } } },
        .{ .title = "Finish in the oven", .step = .{ .bake = .{ .look = .oven, .food = .fillet, .setting = 200 } } },
        plate(.plate, &.{ item(.leaf, -140, -2, 0.9, -30), item(.fillet, -27, 6, 1.25, -12), item(.lemon, 120, 34, 0.7, 10) }),
    } },
    .{ .title = "Japanese Eel Rice", .country = .japan, .kind = .rice, .art = .eel, .steps = &.{
        .{ .title = "Measure the tare sauce", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Soy sauce", .color = rgb(0x834124), .amount = 0.3 }, .{ .name = "Mirin", .color = rgb(0xe4a651), .amount = 0.24 },
        } } } },
        .{ .title = "Glaze the eel", .step = .{ .brush = .{ .food = .eel, .glaze = rgb(0xa44a35) } } },
        .{ .title = "Grill both sides", .step = .{ .fry = .{ .look = .grill, .food = .eel, .count = 2, .sides = 2, .seconds = 3.5 } } },
        plate(.box, &.{ item(.rice, 0, 0, 1.55, 0), item(.eel, -60, -12, 1, -15), item(.eel, 40, 24, 1, -15), item(.leaf, 149, -38, 0.65, 0) }),
    } },
    .{ .title = "Omurice", .country = .japan, .kind = .breakfast, .art = .omelet, .steps = &.{
        .{ .title = "Crack the eggs", .step = .{ .crack = .{} } },
        .{ .title = "Whisk the eggs", .step = .{ .stir = .{ .look = .bowl, .from = rgb(0xffb02e), .to = rgb(0xffdc72), .turns = 5 } } },
        .{ .title = "Stir-fry the rice", .step = .{ .stir = .{ .look = .pan, .from = rgb(0xffdfaa), .to = rgb(0xf69855), .turns = 5 } } },
        .{ .title = "Cook the omelet", .step = .{ .fry = .{ .look = .pan, .food = .omelet, .count = 1, .seconds = 4.5 } } },
        plate(.plate, &.{ item(.rice, 0, 24, 1.3, 0), item(.omelet, -11, 8, 1.45, -8), item(.leaf, 146, -22, 0.65, 18) }),
    } },
    .{ .title = "Carbonara", .country = .italy, .kind = .pasta, .art = .pasta, .steps = &.{
        .{ .title = "Dice the guanciale", .step = .{ .chop = .{ .food = art.guanciale, .cuts = 5 } } },
        .{ .title = "Crack the eggs", .step = .{ .crack = .{ .eggs = 2 } } },
        .{ .title = "Boil the spaghetti", .step = .{ .heat = .{ .look = .noodles } } },
        .{ .title = "Toss pasta with the sauce", .step = .{ .stir = .{ .look = .pan, .from = rgb(0xffc045), .to = rgb(0xffe19b), .turns = 6 } } },
        plate(.plate, &.{ item(.pasta, 0, 5, 1.45, 0), item(.beef, -50, -12, 0.48, 25), item(.beef, 62, 18, 0.46, -28), item(.leaf, 12, -48, 0.5, -22) }),
    } },
    .{ .title = "Avocado Smoothie", .country = .brazil, .kind = .smoothie, .art = .smoothie, .steps = &.{
        .{ .title = "Slice the avocado", .step = .{ .chop = .{ .food = art.avocado, .cuts = 4 } } },
        .{ .title = "Add milk and syrup", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Milk", .color = rgb(0xfff1dd), .amount = 0.53 }, .{ .name = "Syrup", .color = rgb(0xf4ba70), .amount = 0.17 },
        } } } },
        .{ .title = "Blend until creamy", .step = .{ .blend = .{ .from = rgb(0x81ab46), .to = rgb(0xc3e879) } } },
        plate(.glass, &.{ item(.smoothie, 0, 0, 1.3, 0), item(.leaf, 32, -76, 0.55, -30) }),
    } },
    .{ .title = "Agua de Naranja", .country = .mexico, .kind = .juice, .art = .orange_juice, .steps = &.{
        .{ .title = "Halve the oranges", .step = .{ .chop = .{ .food = art.orange, .cuts = 3 } } },
        .{ .title = "Press the oranges", .step = .{ .juice = .{ .fruit = .orange, .color = rgb(0xffa833) } } },
        .{ .title = "Add juice and water", .step = .{ .pour = .{ .liquids = &.{
            .{ .name = "Orange juice", .color = rgb(0xffa833), .amount = 0.47 }, .{ .name = "Cold water", .color = rgb(0xa5e3f6), .amount = 0.27 },
        } } } },
        plate(.glass, &.{ item(.orange_juice, 0, 0, 1.3, 0), item(.orange, 46, -69, 0.49, -12) }),
    } },
    .{ .title = "Mango Juice", .country = .india, .kind = .juice, .art = .mango_juice, .steps = &.{
        .{ .title = "Cut the mango", .step = .{ .chop = .{ .food = art.mango, .cuts = 4 } } },
        .{ .title = "Blend with chilled water", .step = .{ .blend = .{ .from = rgb(0xfa922a), .to = rgb(0xffcd42) } } },
        plate(.glass, &.{ item(.mango_juice, 0, 0, 1.3, 0), item(.lime, 45, -73, 0.54, 5) }),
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
