"""Draws the icons of the basic-attack powers, the newer combined powers, the grafts, the rust and its faults.

    python tools/make_power_icons.py

Writes assets/ui/icon_<name>.svg. Same hand as the older icons: ink outline, flat fill, one shade, one shine.
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"
INK, BONE, WOOD, WOOD_D = "#141210", "#F4EEDC", "#8A5C36", "#5E3B20"
STEEL, STEEL_D = "#C9D1BC", "#7A856D"
THORN, THORN_D, SLUDGE, SLUDGE_D = "#FF9FBE", "#C4567E", "#D8E04A", "#8E9A22"
SAP, SAP_D, SPORE, SPORE_D = "#FFD27D", "#D98E35", "#C79BFF", "#7C4DC4"
ROOT, ROOT_D, LEAF, LEAF_D = "#66FFF0", "#1F9C94", "#8CE05A", "#4E8F2E"
GRAFT, GRAFT_D, GOLD, CANE = "#FFA05C", "#B8602C", "#E5B526", "#C4D05E"


def fill(d, color, w=3):
    return f'<path d="{d}" fill="{color}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'


def shade(d, color):
    return f'<path d="{d}" fill="{color}"/>'


def line(d, color, w=4.0, ink=5.5):
    s = ""
    for c, width in ((INK, w + ink), (color, w)):
        s += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
    return s


def thin(d, color, w=2.4, o=0.85):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'


def dot(x, y, r, color, w=2.6):
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{color}" stroke="{INK}" stroke-width="{w}"/>'


def at(body, x=0.0, y=0.0, s=1.0, r=0.0):
    return f'<g transform="translate({x} {y}) rotate({r}) scale({s})">{body}</g>'


def spike(x, y, deg, length=13.0, half=5.0):
    """A thorn growing from (x, y); 0 degrees points up."""
    a = math.radians(deg)
    ux, uy, sx, sy = math.sin(a), -math.cos(a), math.cos(a), math.sin(a)
    tip = (x + ux * length, y + uy * length)
    l, r = (x - sx * half, y - sy * half), (x + sx * half, y + sy * half)
    d = lambda p, q, t: f"M{p[0]:.1f} {p[1]:.1f}L{t[0]:.1f} {t[1]:.1f}L{q[0]:.1f} {q[1]:.1f}Z"
    return fill(d(l, r, tip), THORN) + shade(d((x, y), r, tip), THORN_D)


def drop(x, y, r, color=SAP, dark=SAP_D):
    d = f"M{x} {y - r * 1.9}C{x + r * .5} {y - r} {x + r} {y - r * .5} {x + r} {y}A{r} {r} 0 0 1 {x - r} {y}C{x - r} {y - r * .5} {x - r * .5} {y - r} {x} {y - r * 1.9}Z"
    s = fill(d, color) + shade(f"M{x + r * .74} {y - r * .25}A{r * .8} {r * .8} 0 0 1 {x - r * .3} {y + r * .72}C{x + r * .3} {y + r * .55} {x + r * .6} {y + r * .25} {x + r * .74} {y - r * .25}Z", dark)
    return s + thin(f"M{x - r * .5} {y}q0 {r * .4} {r * .3} {r * .5}", BONE)


def spore(x, y, r, ring=6):
    s = ""
    for i in range(ring):
        a = math.tau * i / ring + 0.5
        s += dot(x + math.cos(a) * r * 1.6, y + math.sin(a) * r * 1.6, r * .42, SPORE if i % 2 else BONE, 2.4)
    return s + dot(x, y, r, SPORE, 3) + shade(f"M{x + r * .7} {y - r * .3}A{r * .8} {r * .8} 0 0 1 {x - r * .4} {y + r * .7}A{r * .9} {r * .9} 0 0 0 {x + r * .7} {y - r * .3}Z", SPORE_D)


def leaf(x, y, s=1.0, r=0.0, color=LEAF, dark=LEAF_D):
    return at(fill("M0 0C-10 -8 -9 -20 0 -28C9 -20 10 -8 0 0Z", color, 3 / s) + shade("M0 -3C6 -9 6 -18 1 -24Z", dark), x, y, s, r)


def puddle(y=50, color=SLUDGE, dark=SLUDGE_D):
    return at(fill("M6 50C6 43 18 44 24 41C32 38 40 44 48 43C58 42 61 50 56 54C48 59 16 59 9 55C7 54 6 52 6 50Z", color)
              + shade("M10 53C20 58 46 58 55 52C48 54 20 55 10 53Z", dark) + thin("M16 48q6 -4 12 -3", BONE), 0, y - 50)


def blade(edge=STEEL, dark=STEEL_D):
    """A short sword from the lower left to the upper right."""
    return at(fill("M-5 14V-24L0 -33L5 -24V14Z", edge) + shade("M0.5 -29L3.6 -23V12H0.5Z", dark)
              + fill("M-11 13H11V19H-11Z", GOLD) + fill("M-3.5 19H3.5V30H-3.5Z", WOOD), 32, 32, 1.0, 40)


def hammer(x, y, r, s=1.0):
    return at(fill("M-3.5 -4H3.5V28H-3.5Z", WOOD, 3 / s) + fill("M-18 -18H18V0H-18Z", STEEL, 3 / s) + shade("M-16 -7H16V-2H-16Z", STEEL_D)
              + thin("M-12 -13H2", BONE), x, y, s, r)


def spear(x, y, r, s=1.0, tip=SAP, dark=SAP_D):
    return at(line("M0 30V-10", CANE, 4.5) + thin("M-3.5 16H3.5M-3.5 4H3.5", INK, 2, 1)
              + fill("M0 -32L7.5 -14L0 -8L-7.5 -14Z", tip, 3 / s) + shade("M0.8 -28L5.4 -14L0.8 -11Z", dark), x, y, s, r)


def rose(x, y, r):
    s = ""
    for i in range(5):
        a = math.tau * i / 5 - math.pi / 2
        s += dot(x + math.cos(a) * r * .62, y + math.sin(a) * r * .62, r * .58, THORN, 2.8)
    return s + dot(x, y, r * .5, THORN_D, 2.4) + thin(f"M{x - r * .2} {y}a{r * .2} {r * .2} 0 1 1 {r * .2} {r * .2}", BONE, 2)


def root_arm(d, w=4.6):
    return line(d, ROOT, w)


ICONS = {
    # --- basic attack
    "barbed_edge": blade() + spike(25, 29, -50, 12) + spike(35, 17, -50, 12) + spike(40, 36, 130, 12) + spike(50, 24, 130, 12),
    "tar_touch": blade() + fill("M30 27C36 17 46 7 56 5C58 12 54 22 47 29C47 36 45 41 43 41C41 41 41 36 40 35C38 39 37 46 35 46C32 46 33 37 30 27Z", SLUDGE)
        + thin("M42 17q5 -5 9 -7", BONE) + drop(50, 52, 5, SLUDGE, SLUDGE_D),
    "sweet_sting": drop(23, 42, 14) + fill("M34 32L58 6L42 38Z", STEEL) + shade("M37 33L56 10L42 36Z", STEEL_D)
        + line("M48 44V56M42 50L48 44L54 50", BONE, 3.4),
    "ripe_spores": spore(24, 26, 10) + "".join(dot(10 + 11 * i, 55, 4.2, BONE if i < 4 else SPORE) for i in range(5)) + line("M46 14L56 8M49 26H59M46 37L55 42", GOLD, 3.2),
    "grasping_blows": root_arm("M32 60V44M32 50C20 48 14 40 14 24M32 50C44 48 50 40 50 24M32 44V30")
        + fill("M19 10H45V29C45 35 40 38 32 38C24 38 19 35 19 29Z", GRAFT) + thin("M27 12V24M32 12V24M38 12V24", INK, 2.4, 1) + root_arm("M14 24C18 32 24 33 28 31M50 24C46 32 40 33 36 31", 4),
    # --- combined
    "seed_thorns": "".join(spike(32 + math.sin(math.radians(a)) * 13, 32 - math.cos(math.radians(a)) * 13, a, 15, 6) for a in range(0, 360, 45)) + dot(32, 32, 14, SPORE, 3)
        + shade("M42 28A11 11 0 0 1 27 41.500A13 13 0 0 0 42 28Z", SPORE_D) + thin("M24 29q2 -5 7 -6", BONE),
    "briar_cage": root_arm("M12 58C8 36 14 16 32 8M52 58C56 36 50 16 32 8M32 58V8") + dot(32, 38, 9, "#3B4036", 3) + thin("M28 36H29M35 36H36", "#E2574C", 4, 1)
        + spike(11, 36, 90, 12) + spike(53, 30, 270, 12) + spike(14, 50, 90, 11) + spike(51, 46, 270, 11) + line("M6 58H58", ROOT, 4.2),
    "honeyed_tar": puddle(50) + drop(32, 27, 12) + line("M14 16V26M9 21H19", LEAF, 3.4) + line("M50 24V34M45 29H55", LEAF, 3.4),
    "rank_bloom": puddle(52) + line("M32 46C32 38 30 34 32 28", SLUDGE, 4) + spore(32, 20, 9.5) + dot(12, 34, 4, SLUDGE) + dot(52, 36, 3.4, SLUDGE),
    "quicksand": puddle(46) + root_arm("M18 50C16 40 18 30 14 20M32 52C34 40 30 30 33 16M47 50C47 40 51 32 50 22")
        + fill("M26 56L32 62L38 56Z", BONE, 2.6),
    "pollen_gift": spore(25, 38, 11) + fill("M46 30C40 22 34 18 38 11C41 6 45 9 46 12C47 9 51 6 54 11C58 18 52 22 46 30Z", LEAF) + line("M46 13V21M42 17H50", BONE, 2.6, 0) + dot(50, 46, 4, SPORE) + dot(56, 36, 2.8, BONE, 2.2),
    "deep_sap": fill("M32 5L56 13V31C56 45 45 55 32 60C19 55 8 45 8 31V13Z", ROOT_D) + shade("M32 9L52 16V31C52 42 43 51 32 55Z", "#15726C")
        + drop(32, 31, 9) + root_arm("M32 41V52M32 45C28 46 25 48 23 51M32 45C36 46 39 48 41 51", 2.8),
    # --- powers of the rare trees
    "needle_fan": "".join(at(fill("M-2.600 0L0 -44L2.600 0Z", THORN, 2.6) + shade("M.4 -2L.2 -36L2 -2Z", THORN_D), 32, 58, 1, r) for r in (-52, 52, -26, 26, 0)) + dot(32, 56, 5, LEAF),
    "root_thread": line("M17 40C22 54 42 54 47 40", ROOT, 4) + "".join(dot(x, 26, 10, STEEL) + line(f"M{x - 11} 38q11 8 22 0", ROOT, 4) for x in (17, 47)),
    "overflow": drop(32, 26, 9) + fill("M8 34H56L50 58H14Z", LEAF) + shade("M44 36H54L49 56H40Z", LEAF_D) + line("M8 34C14 28 20 40 27 34C34 28 40 40 47 34C51 31 54 32 56 34", SAP, 4) + drop(7, 50, 4) + drop(58, 48, 4),
    "drifting_spore": line("M6 54C14 34 20 52 28 38", SPORE_D, 3) + spore(42, 24, 12) + dot(16, 30, 3, SPORE) + dot(50, 50, 3.4, SPORE),
    "tar_grave": puddle() + fill("M20 48V26C20 10 44 10 44 26V48Z", STEEL) + shade("M37 16C43 20 42 28 42 47H37Z", STEEL_D) + line("M26 26L32 32M32 26L26 32", SLUDGE, 3),
    "undertow": line("M32 54C10 54 8 24 30 20C48 18 52 40 36 42C28 42 28 34 33 33", SLUDGE, 5) + fill("M24 20L36 10L37 29Z", SLUDGE) + dot(54, 14, 5, STEEL) + dot(56, 52, 5, STEEL),
    # --- grafts
    "graft": line("M14 60C16 48 22 42 30 34", WOOD, 7) + line("M30 34C38 28 42 20 42 10", LEAF_D, 6) + leaf(44, 24, .75, 62) + leaf(38, 16, .7, -48)
        + at(fill("M-9 -5H9V5H-9Z", GRAFT) + thin("M-4 -5V5M1 -5V5M6 -5V5", INK, 2, 1), 29, 35, 1.1, 42),
    "flung_maul": line("M8 40C10 56 34 62 50 48", GRAFT, 3.6) + fill("M58 40L53 55L43 44Z", GRAFT) + hammer(30, 26, -48, 1.05) + thin("M52 10L58 6M56 20H61", BONE, 3, 1),
    "root_hedge": line("M4 56H60", WOOD, 5) + "".join(at(fill("M-5.500 0C-6 -14 -2 -24 2 -34C5 -22 7 -12 5.500 0Z", GRAFT) + shade("M1 -2C2 -14 3 -22 2 -30C5 -20 6 -10 4.500 -2Z", GRAFT_D), x, 55, s, r)
        for x, s, r in ((12, 1.0, -8), (26, 1.3, 4), (40, 1.15, -4), (53, .95, 10))),
    "one_great_swing": fill("M6 48C4 22 26 4 52 10C34 14 20 26 18 50Z", GRAFT) + shade("M9 46C9 26 24 12 42 11C26 17 16 30 15 48Z", GRAFT_D) + hammer(39, 30, 28, 1.0) + line("M30 60H58", GOLD, 3.2),
    "second_thrust": at(spear(0, 0, 0, .85, GRAFT, GRAFT_D), 23, 41, 1, 45) + "".join(at(fill("M0 -12L9 4L0 0L-9 4Z", c, 2.8), x, y, 1, 45) for x, y, c in ((51, 12, BONE),)) + thin("M30 54L40 44M42 58L54 46", BONE, 3.2, 1),
    "planted_pole": line("M32 58V8", CANE, 8) + thin("M27 20H37M27 34H37M27 47H37", INK, 2.6, 1) + leaf(36, 20, .6, 70) + leaf(28, 34, .6, -70) + line("M8 46C8 24 18 12 26 12", GRAFT, 3.6) + fill("M33 12L22 5L23 19Z", GRAFT) + line("M14 59H50", WOOD, 4),
    "evergreen": "".join(line(f"M{x} 56V{y}", CANE, 6) + thin(f"M{x - 3.5} {y + 14}H{x + 3.5}M{x - 3.5} {y + 26}H{x + 3.5}", INK, 2.2, 1) for x, y in ((13, 24), (51, 22), (32, 12)))
        + leaf(36, 20, .55, 62) + leaf(28, 24, .55, -62) + line("M21 50C21 40 43 40 43 50C43 60 21 60 21 50M21 50L17 45M21 50L26 46", GRAFT, 3),
    "self_bloom": rose(32, 34, 17) + "".join(dot(32 + math.cos(a) * 26, 34 + math.sin(a) * 25, 4, GRAFT) for a in [math.tau * i / 5 + math.pi / 2 for i in range(5)]),
    "third_petal": "".join(at(fill("M0 4C-12 -4 -11 -20 0 -30C11 -20 12 -4 0 4Z", c) + thin("M-4 -8C-5 -14 -3 -19 0 -22", BONE), 32, 38, 1, r) for r, c in ((-62, THORN), (62, THORN), (0, GRAFT)))
        + line("M20 50H44M26 58H38", BONE, 3.2),
    "second_lance": line("M6 20H40", THORN, 4) + fill("M60 20L40 11V29Z", THORN) + line("M58 44H24", GRAFT, 4) + fill("M4 44L24 35V53Z", GRAFT) + rose(50, 32, 6),
}

RUST, RUST_D = "#E07A3A", "#8C3B2B"
OTHERS = {
    "rust": "".join(at(fill("M-6 -30H6L8 -18H-8Z", RUST), 32, 32, 1, a) for a in range(0, 360, 45)) + dot(32, 32, 20, RUST, 3)
        + shade("M48 26A17 17 0 0 1 22 46A20 20 0 0 0 48 26Z", RUST_D) + dot(32, 32, 7.5, "#3B2A20", 3) + dot(20, 25, 2.6, RUST_D, 0) + dot(41, 20, 2, RUST_D, 0) + thin("M19 30q2 -8 9 -10", BONE),
    "fault_blackout": fill("M4 32C14 14 50 14 60 32C50 50 14 50 4 32Z", BONE) + dot(32, 32, 11, SPORE_D, 3) + dot(32, 32, 4.5, INK, 0) + line("M10 54L54 10", RUST, 5),
    "fault_leaks": fill("M6 8H58V22H6Z", STEEL) + shade("M8 16H56V20H8Z", STEEL_D) + fill("M24 20H40V28H24Z", STEEL) + drop(32, 43, 7.5, SLUDGE, SLUDGE_D) + line("M8 59H56", SLUDGE, 4) + dot(14, 46, 3, SLUDGE, 2.4) + dot(50, 42, 3, SLUDGE, 2.4),
    "fault_alarm": fill("M16 44C16 22 22 14 32 14C42 14 48 22 48 44Z", "#FF5A3C") + shade("M36 17C44 22 45 32 45 42H38C39 32 39 24 36 17Z", "#A82E22") + fill("M10 44H54V55H10Z", STEEL) + line("M32 3V5M10 12L13 15M54 12L51 15", GOLD, 3.4) + thin("M22 36q0 -10 5 -15", BONE),
}

for name, body in [(f"power_{k}", v) for k, v in ICONS.items()] + list(OTHERS.items()):
    (OUT / f"icon_{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">{body}</svg>\n', encoding="utf-8", newline="\n")
print(len(ICONS) + len(OTHERS), "icons")
