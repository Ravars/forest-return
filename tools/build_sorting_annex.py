#!/usr/bin/env python3
"""
Builds scenes/rooms/floor1/room_chamber_sorting_annex.tscn, the big room of Floor 1.

The walls and the floor come from its blueprint through room_builder.py. This file adds what makes it a
DungeonChamber: zones with their robots, fuses, the gate, the two secrets, the clue, props and lights.
Running it again replaces the scene, so change the numbers here and not in the scene.

Usage:
    python tools/build_sorting_annex.py
"""

from __future__ import annotations

from pathlib import Path
from typing import List, Sequence, Tuple

from room_builder import TscnWriter, build_tscn, fmt, load_blueprint, transform_rot_y

NAME = "room_chamber_sorting_annex"
ENEMY = "res://scenes/enemies/{0}/{0}.tscn"
KIT = "res://scripts/rooms/dungeon/{}.gd"
F1 = "res://assets/environment/floor1/{}.glb"
PROP = "res://scenes/environment/floor1/{}.tscn"

# One of the lists is picked when the zone wakes: (enemy, fewest, most).
Fight = Sequence[Tuple[str, int, int]]
BAY_FIGHTS: List[Fight] = [
    [("compactor", 2, 3)],
    [("mulch_spitter", 1, 1), ("compactor", 1, 2)],
    [("scrap_isopod", 2, 2)],
]
PLANT_FIGHTS: List[Fight] = [
    [("sprinkler_spire", 1, 1), ("compactor", 2, 2)],
    [("mulch_spitter", 1, 1), ("scrap_isopod", 2, 2)],
    [("junk_hermit", 1, 1), ("compactor", 2, 2)],
]
SCRAP_FIGHTS: List[Fight] = [
    [("weed_wacker", 1, 1), ("compactor", 1, 2)],
    [("thumper_pylon", 1, 1), ("scrap_isopod", 1, 2)],
    [("scrap_magpie", 2, 2), ("compactor", 1, 1)],
]
OFFICE_FIGHTS: List[Fight] = [
    [("weed_wacker", 1, 1), ("mulch_spitter", 1, 1), ("compactor", 2, 2)],
    [("thumper_pylon", 1, 1), ("scrap_isopod", 1, 1), ("compactor", 2, 2)],
    [("weed_wacker", 2, 2), ("sprinkler_spire", 1, 1)],
]


def add_annex(w: TscnWriter) -> None:
    def at(x: float, z: float, rot: int = 0, y: float = 0.0) -> str:
        return f"transform = {transform_rot_y(rot, x, y, z)}"

    def place(name: str, parent: str, scene: str, x: float, z: float, rot: int = 0, y: float = 0.0) -> None:
        w.add_node(name, parent=parent, instance_ext_id=w.add_ext("PackedScene", scene), props=[at(x, z, rot, y)])

    def part(name: str, script: str, x: float, z: float, props: Sequence[str] = (), rot: int = 0) -> None:
        script_id = w.add_ext("Script", KIT.format(script))
        kind = {"dungeon_gate": "StaticBody3D", "dungeon_fuse": "StaticBody3D", "dungeon_cracked_wall": "StaticBody3D"}
        w.add_node(
            name, node_type=kind.get(script, "Node3D"), parent="Chamber",
            props=[at(x, z, rot), f'script = ExtResource("{script_id}")', *props],
        )

    entry_script = w.add_ext("Script", "res://scripts/rooms/resources/enemy_wave_entry.gd")
    wave_script = w.add_ext("Script", "res://scripts/rooms/resources/enemy_wave_config.gd")

    def wave(fight: Fight) -> str:
        entries = []
        for enemy, fewest, most in fight:
            scene = w.add_ext("PackedScene", ENEMY.format(enemy))
            entries.append(w.add_sub("Resource", [
                f'script = ExtResource("{entry_script}")',
                f'enemy_scene = ExtResource("{scene}")',
                f"min_count = {fewest}", f"max_count = {most}",
                "stagger_delay = 0.25", "telegraph_duration = 0.65",
            ]))
        listed = ", ".join(f'SubResource("{e}")' for e in entries)
        return w.add_sub("Resource", [
            f'script = ExtResource("{wave_script}")',
            f'entries = Array[ExtResource("{entry_script}")]([{listed}])',
        ])

    def zone(name: str, zone_id: str, title: str, x: float, z: float, width: float, depth: float,
             fights: List[Fight], openings: Sequence[Tuple[float, float, float, int]],
             spots: Sequence[Tuple[float, float]]) -> None:
        """`openings` and `spots` are given in room coordinates."""
        waves = ", ".join(f'SubResource("{wave(f)}")' for f in fights)
        ways = ", ".join(f"Vector4({fmt(ox - x)}, {fmt(oz - z)}, {fmt(ow)}, {along})" for ox, oz, ow, along in openings)
        part(name, "dungeon_zone", x, z, [
            f'zone_id = &"{zone_id}"', f'title = "{title}"', f"size = Vector2({fmt(width)}, {fmt(depth)})",
            f'fights = Array[ExtResource("{wave_script}")]([{waves}])',
            f"openings = Array[Vector4]([{ways}])",
        ])
        for i, (sx, sz) in enumerate(spots, start=1):
            w.add_node(f"Spot_{i}", node_type="Marker3D", parent=f"Chamber/{name}", props=[at(sx - x, sz - z)])

    # -- The rules --------------------------------------------------------------------------------------------
    chamber = w.add_ext("Script", KIT.format("dungeon_chamber"))
    w.add_node("Chamber", node_type="Node3D", parent=".", props=[
        f'script = ExtResource("{chamber}")',
        'title = "Sorting Annex"', 'about = "Plants to one side, scrap to the other"', 'goal_zone = &"office"',
    ])
    zone("Bay", "bay", "THE BAY", 0, 4, 12, 16, BAY_FIGHTS,
         [(-6, 2, 4, 1), (6, 2, 4, 1), (0, -4, 4, 0)], [(-3.5, 0), (3.5, 0), (0, -1.6), (0, 4)])
    zone("PlantWing", "plants", "THE PLANT WING", -16, 4, 12, 16, PLANT_FIGHTS,
         [(-10, 2, 4, 1), (-16, -4, 4, 0)], [(-20, 1), (-19, 9), (-13, 9), (-14.5, -1.2)])
    zone("ScrapWing", "scrap", "THE SCRAP WING", 16, 4, 12, 16, SCRAP_FIGHTS,
         [(10, 2, 4, 1)], [(20, 1), (19, 9), (13, 9), (14.5, -1.2)])
    zone("Office", "office", "THE OFFICE", 0, -12, 20, 8, OFFICE_FIGHTS,
         [(0, -8, 4, 0)], [(-7, -11.5), (-3.2, -12.8), (3.2, -12.8), (7, -11.5)])
    part("FusePlants", "dungeon_fuse", -20.2, -3.2, ['zone_id = &"plants"'])
    part("FuseScrap", "dungeon_fuse", 20.2, -3.2, ['zone_id = &"scrap"'])
    part("Gate", "dungeon_gate", 0, -4)
    part("CrackedWall", "dungeon_cracked_wall", -16, -4)
    part("CrawlGrate", "dungeon_crawl_grate", -4.75, -3.75)
    # Turned round, so that its front looks into the office.
    w.add_node("FarSide", node_type="Marker3D", parent="Chamber/CrawlGrate", props=[at(0, -4.45, 180)])
    part("Clue", "dungeon_clue", 0, -14.7, [
        'fact = &"clue_plants_inside"', 'title = "A plant inside"',
        'text = "It was not broken. It was fed. The plant is what made it move"',
    ])

    # -- Posts beside the openings, so that no wall ends in the air -------------------------------------------
    post = w.add_sub("BoxShape3D", ["size = Vector3(1.9, 4.4, 1.9)"], cache_key="post_col")
    for i, (x, z) in enumerate([(-2.55, -4.4), (2.55, -4.4), (-18.4, -4.6), (-13.6, -4.6)], start=1):
        place(f"Post_{i}", "Walls", F1.format("F1_Wall_CornerPillar_2x2"), x, z)
        w.add_node(f"PostCol_{i}", node_type="CollisionShape3D", parent="Collision/WallBody",
                   props=[at(x, z, 0, 2.2), f'shape = SubResource("{post}")'])

    # -- The line on the floor the robots do not cross --------------------------------------------------------
    for i, (x, z, rot) in enumerate([(-10, 2, 90), (10, 2, 90), (-6, 2, 90), (6, 2, 90), (0, -8, 0)], start=1):
        place(f"Line_{i}", "FloorMeshes", F1.format("F1_Floor_HazardTrim_4x1"), x, z, rot)

    # -- Plants to one side, scrap to the other ---------------------------------------------------------------
    clutter = {
        "terrarium": [(-12, -2.6), (-21, 4.6), (-11.2, 10.9), (-17, 10.9), (-15.2, -6.6), (5, 13)],
        "scrap_pile": [(12.3, -2.4), (21, 11), (11.5, 11), (21, 5)],
        "scrap_crate": [(17, -2.8), (21, 3.2), (15.6, 11), (14.5, 11), (-5, 9.5), (-5, 10.6), (4.9, -2.9), (8.9, -9.2)],
        "oil_barrel": [(11.2, 6.4), (17.2, 11), (5, 9.6), (8.9, -10.6)],
    }
    for kind, spots in clutter.items():
        for i, (x, z) in enumerate(spots, start=1):
            place(f"{kind.title().replace('_', '')}_{i:02d}", "Props", PROP.format(kind), x, z, (i * 37) % 90)
    place("HiddenGarden", "Props", "res://scenes/environment/experiments/sprout_garden.tscn", -17, -6.3)
    w.add_node("GardenSlots", node_type="Node3D", parent="InteriorSlots")
    for i, (x, z) in enumerate([(-21, 8), (-12, 6), (-21, -0.6), (4.6, -14.8)], start=1):
        w.add_node(f"Garden_{i}", node_type="Marker3D", parent="InteriorSlots/GardenSlots", props=[at(x, z)])

    # Where the door to a trapped rat goes, when there is one. Without it, it would stand on the clue.
    w.add_node("NarrowVent_Marker", node_type="Marker3D", parent="Doors", props=[at(-4.4, -14.9)])

    w.add_node("Dressing", node_type="Node3D", parent=".")
    dressing = [
        ("F1_Dress_DeadVineMat", -21.75, 1.5, 90, 3.9), ("F1_Dress_DeadVineMat", -21.75, 7.5, 90, 3.6),
        ("F1_Dress_DeadVineMat", -12.2, -3.75, 0, 3.8), ("F1_Dress_DeadVineMat", 2.8, -15.75, 0, 3.8),
        ("F1_Dress_Sprout_Tall", -18.3, 2.2, 20, 0), ("F1_Dress_Sprout_Medium", -13.6, 3.1, 70, 0),
        ("F1_Dress_Sprout_Tall", -14.2, 7.6, 140, 0), ("F1_Dress_Sprout_Medium", -1.6, -14.2, 10, 0),
        ("F1_Dress_Sprout_Tall", 1.7, -14.5, 200, 0), ("F1_Dress_Sprout_Medium", 1.2, -13.5, 90, 0),
        ("F1_Dress_Rubble_Large", 13, 11.2, 30, 0), ("F1_Dress_Rubble_Medium", 21.2, 7.6, 75, 0),
        ("F1_Dress_Rubble_Medium", -13.9, -5.5, 15, 0), ("F1_Dress_Rubble_Medium", -5.2, 14.9, 50, 0),
        ("F1_Dress_ScrapRobotWreck", 21, -0.6, -60, 0), ("F1_Dress_ScrapRobotWreck", 13.6, 4.9, 130, 0),
        ("F1_Dress_HangingCables_8m", 16, -3.7, 0, 4.2), ("F1_Dress_HangingCables_8m", -5, -15.7, 0, 4.3),
        ("F1_Light_CagedWorklamp", -3.2, -3.9, 0, 3.4), ("F1_Light_CagedWorklamp", 3.2, -3.9, 0, 3.4),
        ("F1_Light_CagedWorklamp", -4, -15.9, 0, 3.4), ("F1_Light_CagedWorklamp", 4, -15.9, 0, 3.4),
        ("F1_Light_CagedWorklamp", 12, -3.9, 0, 3.4), ("F1_Light_CagedWorklamp", -21.9, 4.5, 90, 3.4),
    ]
    for i, (model, x, z, rot, y) in enumerate(dressing, start=1):
        place(f"{model.removeprefix('F1_').replace('Dress_', '')}_{i:02d}", "Dressing", F1.format(model), x, z, rot, y)

    for name, x, y, z, color, energy, reach in [
        ("Entry", 0, 3.4, 12, (1.0, 0.82, 0.55), 1.3, 10),
        ("Bay", 0, 3.6, 1, (1.0, 0.72, 0.42), 1.5, 11),
        ("Plants", -16, 3.4, 4, (0.45, 1.0, 0.62), 1.6, 12),
        ("Hidden", -16, 2.6, -6, (0.35, 1.0, 0.75), 1.8, 5),
        ("Scrap", 16, 3.4, 4, (1.0, 0.52, 0.3), 1.6, 12),
        ("OfficeWest", -6, 3.2, -12, (0.72, 0.62, 1.0), 1.3, 9),
        ("OfficeEast", 6, 3.2, -12, (0.72, 0.62, 1.0), 1.3, 9),
    ]:
        w.add_node(name, node_type="OmniLight3D", parent="Lighting", props=[
            at(x, z, 0, y), f"light_color = Color({color[0]}, {color[1]}, {color[2]}, 1)",
            f"light_energy = {energy}", f"omni_range = {fmt(reach)}",
        ])


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    blueprint = load_blueprint(root / "tools/room_sketcher/blueprints" / f"{NAME}.room.json", None, None)
    out = root / "scenes/rooms/floor1" / f"{NAME}.tscn"
    out.write_text(build_tscn(blueprint, "full", add_annex), encoding="utf-8", newline="\n")
    print(f"Wrote {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
