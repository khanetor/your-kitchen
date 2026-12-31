# Your Kitchen

A cozy, illustrated cooking game built in Zig with [raylib-zig](https://github.com/raylib-zig/raylib-zig). Pick a recipe, work through its cooking stations, and serve the finished dish for up to three stars.

## Play

Download a desktop or web build from [GitHub Releases](https://github.com/khanetor/your-kitchen/releases).

- **Windows (x86-64):** extract the ZIP and open `your-kitchen.exe`.
- **macOS (Apple silicon) / Linux (x86-64):** extract the archive and run `./your-kitchen` from its folder. The macOS binary is not notarized. The Linux build targets Ubuntu 24.04 and needs a graphical session with X11 or XWayland and OpenGL.
- **Browser:** extract `your-kitchen-web.zip`. From that folder, run `python3 -m http.server 8000` and open <http://localhost:8000>. The game needs WebGL and must be served over HTTP rather than opened as a local file. A static web host works too.

Every step starts in the kitchen: pick the tool it asks for, from the knife rack to the cooktop, oven, air fryer, toaster, blender or slow juicer. Then tap, hold, draw circles, or drag as prompted. In the browser you can use a mouse or touch; on a phone, turn it sideways. Use the **Country** and **Type** buttons to cycle filters, and the page arrows to see more dishes. The book records your best star rating until you close or reload the game. Cooking times and temperatures are gameplay, not food-safety guidance.

## Recipe book

| Country | Recipes and types |
| --- | --- |
| Japan | Sashimi (seafood), Tonkatsu Curry (rice), Karaage Chicken (chicken), Japanese Eel Rice (rice), Omurice (breakfast) |
| Vietnam | Bún Bò Huế and Phở Bò (noodle soups), Bánh Mì Thịt Nướng (breakfast) |
| United States | Seared Salmon (seafood) |
| Italy | Carbonara (pasta) |
| Brazil | Avocado Smoothie (smoothies) |
| Mexico | Agua de Naranja (juices) |
| India | Mango Juice (juices) |

## Build from source

Use Zig **0.17.1**. On Ubuntu, install `libgl1-mesa-dev libx11-dev libxcursor-dev libxi-dev libxinerama-dev libxrandr-dev` first.

```sh
zig build run
zig build test --summary all
```

The tests exercise every recipe from its first station through plating, plus scoring and recovery cases. To build for the browser on macOS or Linux (Python 3 required):

```sh
zig build -Dtarget=wasm32-emscripten -Doptimize=ReleaseFast
python3 -m http.server 8000 --directory zig-out/web
```

The first web build downloads Emscripten. CI builds and tests all three desktop targets and packages WASM. Pushing a `v*` tag publishes all four archives in a GitHub Release after the builds pass.

Game code is licensed under GPLv3. The bundled [Baloo 2 font](src/assets/Baloo2-OFL.txt) is licensed under the SIL Open Font License.
