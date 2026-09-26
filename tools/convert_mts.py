import sys, json
sys.path.insert(0, "/tmp/mts")
from mts import parse_mts

FACEDIR = {"south": 0, "east": 1, "north": 2, "west": 3}
WALLMOUNT = {"east": 2, "west": 3, "south": 4, "north": 5}

NAME_FIXUP = {"mesecons_pressureplates:pressure_plate_oak_on": "mcl_pressureplates:pressure_plate_oak_on",
              "mesecons_pressureplates:pressure_plate_oak_off": "mcl_pressureplates:pressure_plate_oak_off"}

SIMPLE = {
    "mcl_core:cobble": "C", "mcl_trees:wood_oak": "P", "mcl_panes:pane_natural": "W",
    "mcl_torches:torch": "T", "mcl_books:bookshelf": "R", "mcl_core:stone_smooth": "N",
    "mcl_walls:cobble": "Q", "mcl_farming:hay_block": "H", "mcl_fences:oak_fence": "F",
    "mcl_core:water_source": "~", "mcl_core:grass_path": "p",
    "mcl_trees:tree_oak": "L",
}
KEEP_P2 = {"mcl_core:ladder", "mcl_panes:bar_flat", "mcl_panes:pane_natural_flat", "mcl_core:water_source", "mcl_fences:oak_fence_gate"}
PERBUILD_STRINGS = {
    "mcl_core:dirt": '"mcl_core:dirt"',
    "mcl_core:dirt_with_grass": '"mcl_core:dirt_with_grass"',
    "mcl_core:gravel": '"mcl_core:gravel"',
    "mcl_core:glass": '"mcl_core:glass"',
    "mcl_core:stonebrick": '"mcl_core:stonebrick"',
    "mcl_core:stonebrickcarved": '"mcl_core:stonebrickcarved"',
    "mcl_core:brick_block": '"mcl_core:brick_block"',
    "mcl_core:ladder": '"mcl_core:ladder"',
    "mcl_core:andesite_smooth": '"mcl_core:andesite_smooth"',
    "mcl_colorblocks:hardened_clay": '"mcl_colorblocks:hardened_clay"',
    "mcl_colorblocks:hardened_clay_white": '"mcl_colorblocks:hardened_clay_white"',
    "mcl_trees:stripped_oak": '"mcl_trees:stripped_oak"',
    "mcl_trees:bark_stripped_oak": '"mcl_trees:bark_stripped_oak"',
    "mcl_stairs:slab_stone": '"mcl_stairs:slab_stone"',
    "mcl_stairs:slab_stone_double": '"mcl_stairs:slab_stone_double"',
    "mcl_panes:bar": '"mcl_panes:bar"', "mcl_panes:bar_flat": '"mcl_panes:bar_flat"',
    "mcl_panes:pane_natural_flat": '"mcl_panes:pane_natural_flat"',
    "mcl_pressureplates:pressure_plate_oak_on": '"mcl_pressureplates:pressure_plate_oak_on"',
    "mcl_pressureplates:pressure_plate_oak_off": '"mcl_pressureplates:pressure_plate_oak_off"',
    "mcl_itemframes:frame": '"mcl_itemframes:frame"',
    "mcl_armor_stand:armor_stand": '"mcl_armor_stand:armor_stand"',
    "mcl_crafting_table:crafting_table": '"mcl_crafting_table:crafting_table"',
    "mcl_lanterns:lantern_floor": '"mcl_lanterns:lantern_floor"',
    "mcl_lanterns:lantern_ceiling": '"mcl_lanterns:lantern_ceiling"',
    "mcl_fences:oak_fence_gate": '"mcl_fences:oak_fence_gate"',
    "mcl_doors:trapdoor_oak_open": '"mcl_doors:trapdoor_oak_open"',
}
LOG_NODES = {"mcl_trees:tree_oak": "mcl_trees:tree_oak",
             "mcl_trees:stripped_oak": "mcl_trees:stripped_oak",
             "mcl_trees:wood_oak": "mcl_trees:wood_oak",
             "mcl_trees:bark_oak": "mcl_trees:bark_oak"}
DIR_EXACT = {"mcl_torches:torch_wall": "wallmounted", "mcl_lanterns:lantern_ceiling": "wallmounted"}
DIR_SUBSTR = ["stair_", "_bottom", "_top", "door_oak", "trapdoor", "chest", "furnace",
              "smoker", "grindstone", "lectern", "anvil", "bed_", "bell"]
SKIP_NAMES = {"mcl_villages:no_paths", "mcl_villages:path_endpoint"}

class Bldg:
    def __init__(self):
        self.overrides = {}
        self.alias = {}
        self.taken = set(" CPWTRNQHF~.^v<>XGMKEpL ")
        self.grid = {}

    def char_for(self, want, entry):
        if want in self.alias:
            return self.alias[want]
        for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789":
            if c not in self.taken:
                self.taken.add(c)
                self.overrides[c] = entry
                self.alias[want] = c
                return c
        raise RuntimeError("out of chars")

def convert(path, log):
    s = parse_mts(path)
    sx, sy, sz = s["size"]
    B = Bldg()
    for (x, y, z), (name, prob, p2) in sorted(s["grid"].items(), key=lambda t: (t[0][2], t[0][1], t[0][0])):
        name = NAME_FIXUP.get(name, name)
        if prob == 0 or name in SKIP_NAMES:
            c = "."
        elif name == "air":
            c = " " if z > 0 and z < sz - 1 else "."
        elif name in SIMPLE:
            c = SIMPLE[name]
        elif name == "dirt_path":
            c = "p"
        elif name in PERBUILD_STRINGS:
            if name in KEEP_P2:
                c = B.char_for("s:" + name,
                    '{{name="%s", p2=%d, keep_p2=true}}' % (name, p2))
            else:
                c = B.char_for("s:" + name, PERBUILD_STRINGS[name])
        elif name in LOG_NODES:
            c = B.char_for("log:" + name, '"%s"' % LOG_NODES[name])
        elif "stair_" in name:
            rot = 'rot="wallmounted"' if False else ""
            c = B.char_for("st:" + name, '{name="%s", p2=%d}' % (name, p2))
        elif name.startswith("mcl_torches:torch_wall") or name == "mcl_lanterns:lantern_ceiling":
            c = B.char_for("wt:" + name + ":" + str(p2),
                '{name="%s", p2=%d, rot="wallmounted"}' % (name, p2))
        elif name.endswith(("_bottom", "_top")) and "bed" in name or name.startswith("mcl_beds:"):
            c = B.char_for("bed:" + name, '{name="%s", p2=%d}' % (name, p2))
        elif name.startswith("mcl_doors:"):
            c = B.char_for("door:" + name, '{name="%s", p2=%d}' % (name, p2))
        elif name in ("mcl_chests:chest", "mcl_chests:chest_small", "mcl_furnaces:furnace",
                      "mcl_smoker:smoker", "mcl_grindstone:grindstone", "mcl_lectern:lectern",
                      "mcl_anvils:anvil", "mcl_bells:bell"):
            c = B.char_for("furn:" + name, '{name="%s", p2=%d}' % (name, p2))
        elif p2 != 0:
            c = B.char_for("p2:" + name + ":" + str(p2), '{name="%s", p2=%d}' % (name, p2))
        elif name in BASE if False else False:
            pass
        else:
            c = B.char_for("s:" + name, '"%s"' % name)
        B.grid[(y, z, x)] = c
    return B, s["size"]

def key_lua(c):
    return '["%s"]' % c if (c.isdigit() or c.isupper()) else c

def emit(B):
    ov = ", ".join("%s = %s" % (key_lua(c), e) for c, e in sorted(B.overrides.items()))
    lines = ['\tpalette = mpal({%s}),' % ov, '\tlayers = {']
    maxz = max(zz for (_, zz, _) in B.grid) + 1
    maxx = max(xx for (_, _, xx) in B.grid) + 1
    for y in sorted(set(yy for (yy, _, _) in B.grid)):
        lines.append("\t\t{y=%d, rows={" % y)
        for z in range(maxz):
            row = "".join(B.grid.get((y, z, x), ".") for x in range(maxx))
            lines.append('\t\t\t"%s",' % row)
        lines.append("\t\t}},")
    lines.append("\t},")
    return "\n".join(lines)

if __name__ == "__main__":
    out = []
    sizes = {}
    for key, fname in [
        ("small_house_1", "house_1_bed"), ("small_house_2", "house_2_bed"),
        ("medium_house", "house_4_bed"), ("butcher_shop", "butcher"),
        ("library", "library"), ("weaponsmith", "weaponsmith"),
        ("well", "well"), ("lamp_post", "lamp_1"),
    ]:
        B, size = convert(f"/tmp/mts/villages/{fname}.mts", print)
        xs, ys, zs = size
        sizes[key] = [xs, zs]
        print(f"== {key}: {xs}x{zs} y0..{ys-1}")
        out.append(f'blueprints.register("village/{key}", {{\n{emit(B)}\n}})')
    open("/tmp/mts/village_blueprints.lua", "w").write(
        "\n\n----------------------------------------------------------------------\n\n".join(out) + "\n")
    json.dump(sizes, open("/tmp/mts/sizes.json", "w"))
