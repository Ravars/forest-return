#!/usr/bin/env python3
"""
Forest Return — Two-Stage Modular Room Builder

Converts a 4m-grid .room.json (or plain .txt ASCII) blueprint into a playable
Godot 4 .tscn room scene.

Stage 1 (--stage ground):
    Generates ONLY the ground (merged floor slabs, metal runners, floor
    collision, EntryPoint, lighting, and optional pits/story spots) so you can
    open it in Godot or walk around it in-game via DevConsole before committing.

Stage 2 (--stage full):
    Adds tall North/West perimeter walls, camera-safe South/East low curbs,
    wall collisions, exit doorways + gates, cover pillars, and enemy spawn
    markers.

Usage:
    python tools/room_builder.py tools/room_sketcher/blueprints/sample_courtyard.room.json --stage ground
    python tools/room_builder.py tools/room_sketcher/blueprints/sample_courtyard.room.json --stage full
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Callable, Dict, List, Optional, Set, Tuple

WALKABLE_TILES: Set[str] = {"#", "=", "E", "D", "P", "X", "T", "S"}

FLOOR_THEMES: Dict[int, Dict[str, object]] = {
    1: {
        "script": "res://scripts/environment/floor1_room.gd",
        "stone_tex": "res://assets/environment/floor1/kit/T_F1_Stone.png",
        "stone_norm": "res://assets/environment/floor1/kit/T_F1_StoneN.png",
        "metal_tex": "res://assets/environment/floor1/kit/T_F1_Metal.png",
        "metal_norm": "res://assets/environment/floor1/kit/T_F1_MetalN.png",
        "stone_color": (0.56, 0.53, 0.45, 1.0),
        "metal_color": (0.45, 0.42, 0.38, 1.0),
        "wall_color": (0.46, 0.43, 0.38, 1.0),
        "light_color": (1.0, 0.95, 0.87, 1.0),
        "light_energy": 1.25,
        "use_f1_glbs": True,
        "gate_scene": "res://assets/environment/floor1/kit/F1P_CompactorGate.glb",
        "pit_scene": "res://scenes/environment/floor1/crusher_pit.tscn",
    },
    2: {
        "script": "res://scripts/environment/floor2_room.gd",
        "stone_tex": "res://assets/environment/floor2/kit/T_F2_Stone.png",
        "stone_norm": "res://assets/environment/floor2/kit/T_F2_StoneN.png",
        "metal_tex": "res://assets/environment/floor2/kit/T_F2_Metal.png",
        "metal_norm": "res://assets/environment/floor2/kit/T_F2_MetalN.png",
        "stone_color": (0.58, 0.64, 0.62, 1.0),
        "metal_color": (0.42, 0.49, 0.48, 1.0),
        "wall_color": (0.48, 0.55, 0.53, 1.0),
        "light_color": (0.93, 0.98, 1.0, 1.0),
        "light_energy": 1.3,
        "use_f1_glbs": False,
        "gate_scene": "res://assets/environment/floor2/kit/F2P_AirlockGate.glb",
        "pit_scene": None,
    },
    3: {
        "script": "res://scripts/environment/floor3_room.gd",
        "stone_tex": "res://assets/environment/floor3/kit/T_F3_Ceramic.png",
        "stone_norm": "res://assets/environment/floor3/kit/T_F3_CeramicN.png",
        "metal_tex": "res://assets/environment/floor3/kit/T_F3_Metal.png",
        "metal_norm": "res://assets/environment/floor3/kit/T_F3_MetalN.png",
        "stone_color": (0.72, 0.70, 0.62, 1.0),
        "metal_color": (0.52, 0.50, 0.44, 1.0),
        "wall_color": (0.62, 0.60, 0.54, 1.0),
        "light_color": (1.0, 0.97, 0.88, 1.0),
        "light_energy": 1.35,
        "use_f1_glbs": False,
        "gate_scene": None,
        "pit_scene": None,
    },
    4: {
        "script": "res://scripts/environment/floor4_room.gd",
        "stone_tex": "res://assets/environment/floor4/kit/T_F4_Adobe.png",
        "stone_norm": "res://assets/environment/floor4/kit/T_F4_AdobeN.png",
        "metal_tex": "res://assets/environment/floor4/kit/T_F4_Steel.png",
        "metal_norm": "res://assets/environment/floor4/kit/T_F4_SteelN.png",
        "stone_color": (0.74, 0.61, 0.46, 1.0),
        "metal_color": (0.48, 0.45, 0.42, 1.0),
        "wall_color": (0.66, 0.53, 0.39, 1.0),
        "light_color": (1.0, 0.93, 0.80, 1.0),
        "light_energy": 1.35,
        "use_f1_glbs": False,
        "gate_scene": None,
        "pit_scene": None,
    },
}

F1_MODULAR_SCENES = {
    "wall_bay": "res://assets/environment/floor1/F1_Wall_BrutalistBay_4m.glb",
    "wall_pipe": "res://assets/environment/floor1/F1_Wall_PipeRack_4m.glb",
    "wall_chute": "res://assets/environment/floor1/F1_Wall_TrashChute_4m.glb",
    "curb": "res://assets/environment/floor1/F1_Wall_LowCurb_4m.glb",
    "corner": "res://assets/environment/floor1/F1_Wall_CornerPillar_2x2.glb",
    "pillar": "res://assets/environment/floor1/F1_Cover_ReinforcedPillar_2x2.glb",
}


def fmt(val: float) -> str:
    if abs(val) < 1e-6:
        return "0"
    s = f"{val:.3f}".rstrip("0").rstrip(".")
    return s if s else "0"


def transform_rot_y(deg: int, x: float, y: float, z: float) -> str:
    rad = math.radians(deg)
    c = round(math.cos(rad), 6)
    s = round(math.sin(rad), 6)
    # Basis rotated around Y: X'=(c,0,-s), Y'=(0,1,0), Z'=(s,0,c)
    return f"Transform3D({fmt(c)}, 0, {fmt(s)}, 0, 1, 0, {fmt(-s)}, 0, {fmt(c)}, {fmt(x)}, {fmt(y)}, {fmt(z)})"


def to_pascal(name: str) -> str:
    parts = [p for p in name.replace("-", "_").split("_") if p]
    return "".join(p[:1].upper() + p[1:] for p in parts) or "CustomRoom"


def load_blueprint(path: Path, name_override: Optional[str], floor_override: Optional[int]) -> dict:
    raw = path.read_text(encoding="utf-8")
    if path.suffix.lower() == ".json":
        data = json.loads(raw)
        grid = [str(line) for line in data.get("grid", [])]
        name = name_override or str(data.get("name") or path.stem.replace(".room", ""))
        floor = int(floor_override if floor_override is not None else data.get("floor", 1))
        tile_size = float(data.get("tile_size", 4.0))
    else:
        grid = [line.rstrip("\r\n") for line in raw.splitlines() if line.strip()]
        name = name_override or path.stem
        floor = int(floor_override if floor_override is not None else 1)
        tile_size = 4.0

    if not grid:
        raise ValueError(f"Blueprint '{path}' has an empty grid.")
    width = max(len(r) for r in grid)
    norm_grid = [r.ljust(width, ".") for r in grid]
    return {
        "name": name,
        "floor": max(1, min(4, floor)),
        "tile_size": tile_size,
        "grid": norm_grid,
        "cols": width,
        "rows": len(norm_grid),
    }


class TscnWriter:
    def __init__(self) -> None:
        self.ext_resources: List[Tuple[str, str, str]] = []  # (id, type, path)
        self._ext_map: Dict[Tuple[str, str], str] = {}
        self.sub_resources: List[Tuple[str, str, List[str]]] = []  # (id, type, lines)
        self._sub_cache: Dict[str, str] = {}
        self.nodes: List[str] = []

    def add_ext(self, res_type: str, res_path: str) -> str:
        key = (res_type, res_path)
        if key in self._ext_map:
            return self._ext_map[key]
        ext_id = f"{len(self.ext_resources) + 1}"
        self.ext_resources.append((ext_id, res_type, res_path))
        self._ext_map[key] = ext_id
        return ext_id

    def add_sub(self, res_type: str, body_lines: List[str], cache_key: Optional[str] = None) -> str:
        if cache_key and cache_key in self._sub_cache:
            return self._sub_cache[cache_key]
        sub_id = f"S{len(self.sub_resources) + 1}"
        self.sub_resources.append((sub_id, res_type, body_lines))
        if cache_key:
            self._sub_cache[cache_key] = sub_id
        return sub_id

    def add_node(
        self,
        name: str,
        node_type: Optional[str] = None,
        parent: Optional[str] = None,
        instance_ext_id: Optional[str] = None,
        groups: Optional[List[str]] = None,
        props: Optional[List[str]] = None,
    ) -> None:
        header = f'[node name="{name}"'
        if node_type:
            header += f' type="{node_type}"'
        if parent is not None:
            header += f' parent="{parent}"'
        if instance_ext_id:
            header += f' instance=ExtResource("{instance_ext_id}")'
        if groups:
            g_str = ", ".join(f'"{g}"' for g in groups)
            header += f" groups=[{g_str}]"
        header += "]"
        block = [header] + (props or [])
        self.nodes.append("\n".join(block))

    def render(self) -> str:
        load_steps = len(self.ext_resources) + len(self.sub_resources) + 1
        out: List[str] = [f"[gd_scene load_steps={load_steps} format=3]", ""]
        for ext_id, rtype, rpath in self.ext_resources:
            out.append(f'[ext_resource type="{rtype}" path="{rpath}" id="{ext_id}"]')
        if self.ext_resources:
            out.append("")
        for sub_id, rtype, lines in self.sub_resources:
            out.append(f'[sub_resource type="{rtype}" id="{sub_id}"]')
            out.extend(lines)
            out.append("")
        out.append("\n\n".join(self.nodes))
        out.append("")
        return "\n".join(out)


def build_tscn(bp: dict, stage: str, add_more: Optional[Callable[[TscnWriter], None]] = None) -> str:
    """`add_more` can put further nodes into a full room before it is written."""
    floor_num: int = bp["floor"]
    theme = FLOOR_THEMES[floor_num]
    grid: List[str] = bp["grid"]
    cols: int = bp["cols"]
    rows: int = bp["rows"]
    ts: float = bp["tile_size"]
    half: float = ts * 0.5
    full_stage = stage == "full"

    w = TscnWriter()

    # Core external resources
    script_ext = w.add_ext("Script", str(theme["script"]))
    stone_tex = w.add_ext("Texture2D", str(theme["stone_tex"]))
    stone_norm = w.add_ext("Texture2D", str(theme["stone_norm"]))
    metal_tex = w.add_ext("Texture2D", str(theme["metal_tex"]))
    metal_norm = w.add_ext("Texture2D", str(theme["metal_norm"]))

    # Materials
    sc = theme["stone_color"]
    stone_mat = w.add_sub(
        "StandardMaterial3D",
        [
            f"albedo_color = Color({sc[0]}, {sc[1]}, {sc[2]}, {sc[3]})",
            f'albedo_texture = ExtResource("{stone_tex}")',
            "metallic_specular = 0.25",
            "roughness = 0.88",
            "normal_enabled = true",
            "normal_scale = 0.8",
            f'normal_texture = ExtResource("{stone_norm}")',
            "uv1_scale = Vector3(0.25, 0.25, 0.25)",
            "uv1_triplanar = true",
            "uv1_world_triplanar = true",
        ],
        cache_key="stone_mat",
    )

    mc = theme["metal_color"]
    metal_mat = w.add_sub(
        "StandardMaterial3D",
        [
            f"albedo_color = Color({mc[0]}, {mc[1]}, {mc[2]}, {mc[3]})",
            f'albedo_texture = ExtResource("{metal_tex}")',
            "metallic = 0.45",
            "roughness = 0.72",
            "normal_enabled = true",
            "normal_scale = 0.7",
            f'normal_texture = ExtResource("{metal_norm}")',
            "uv1_scale = Vector3(0.35, 0.35, 0.35)",
            "uv1_triplanar = true",
            "uv1_world_triplanar = true",
        ],
        cache_key="metal_mat",
    )

    wc = theme["wall_color"]
    wall_mat = w.add_sub(
        "StandardMaterial3D",
        [
            f"albedo_color = Color({wc[0]}, {wc[1]}, {wc[2]}, {wc[3]})",
            f'albedo_texture = ExtResource("{stone_tex}")',
            "roughness = 0.85",
            "normal_enabled = true",
            f'normal_texture = ExtResource("{stone_norm}")',
            "uv1_scale = Vector3(0.25, 0.25, 0.25)",
            "uv1_triplanar = true",
            "uv1_world_triplanar = true",
        ],
        cache_key="wall_mat",
    )

    def cell_center(col: int, row: int) -> Tuple[float, float]:
        return (
            (col - (cols - 1) * 0.5) * ts,
            (row - (rows - 1) * 0.5) * ts,
        )

    def tile_at(col: int, row: int) -> str:
        if 0 <= col < cols and 0 <= row < rows:
            return grid[row][col]
        return "."

    def is_walkable(col: int, row: int) -> bool:
        return tile_at(col, row) in WALKABLE_TILES

    # Root node
    root_name = to_pascal(bp["name"])
    lc = theme["light_color"]
    w.add_node(
        root_name,
        node_type="Node3D",
        props=[
            f'script = ExtResource("{script_ext}")',
            f"room_size = Vector2({fmt(cols * ts)}, {fmt(rows * ts)})",
        ],
    )

    w.add_node(
        "DirectionalLight3D",
        node_type="DirectionalLight3D",
        parent=".",
        props=[
            "transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 18, 0)",
            f"light_color = Color({lc[0]}, {lc[1]}, {lc[2]}, {lc[3]})",
            f'light_energy = {theme["light_energy"]}',
            "shadow_enabled = true",
            "directional_shadow_mode = 0",
            f"directional_shadow_max_distance = {fmt(max(48.0, max(cols, rows) * ts * 2.5))}",
        ],
    )

    # ── STAGE 1: FLOOR MESHES & FLOOR COLLISION ─────────────────────────────
    w.add_node("FloorMeshes", node_type="Node3D", parent=".")
    floor_runs: List[Tuple[int, int, int]] = []  # (row, start_col, length)
    runner_runs: List[Tuple[int, int, int]] = []

    for r in range(rows):
        c = 0
        while c < cols:
            if is_walkable(c, r):
                start = c
                while c < cols and is_walkable(c, r):
                    c += 1
                floor_runs.append((r, start, c - start))
            else:
                c += 1

        c = 0
        while c < cols:
            if tile_at(c, r) == "=":
                start = c
                while c < cols and tile_at(c, r) == "=":
                    c += 1
                runner_runs.append((r, start, c - start))
            else:
                c += 1

    for idx, (r, start, length) in enumerate(floor_runs, start=1):
        width_m = length * ts
        x0, cz = cell_center(start, r)
        x1, _ = cell_center(start + length - 1, r)
        cx = (x0 + x1) * 0.5
        mesh_id = w.add_sub(
            "BoxMesh",
            [f'material = SubResource("{stone_mat}")', f"size = Vector3({fmt(width_m)}, 0.5, {fmt(ts)})"],
            cache_key=f"floor_mesh_{length}",
        )
        w.add_node(
            f"FloorSlab_{idx:02d}",
            node_type="MeshInstance3D",
            parent="FloorMeshes",
            props=[
                f"transform = {transform_rot_y(0, cx, -0.25, cz)}",
                f'mesh = SubResource("{mesh_id}")',
            ],
        )

    for idx, (r, start, length) in enumerate(runner_runs, start=1):
        width_m = length * ts
        x0, cz = cell_center(start, r)
        x1, _ = cell_center(start + length - 1, r)
        cx = (x0 + x1) * 0.5
        mesh_id = w.add_sub(
            "BoxMesh",
            [f'material = SubResource("{metal_mat}")', f"size = Vector3({fmt(width_m)}, 0.016, 2.2)"],
            cache_key=f"runner_mesh_{length}",
        )
        w.add_node(
            f"Runner_{idx:02d}",
            node_type="MeshInstance3D",
            parent="FloorMeshes",
            props=[
                f"transform = {transform_rot_y(0, cx, 0.008, cz)}",
                f'mesh = SubResource("{mesh_id}")',
            ],
        )

    # Standard room hierarchy containers
    w.add_node("Walls", node_type="Node3D", parent=".")
    w.add_node("Lighting", node_type="Node3D", parent=".")
    w.add_node("Animated", node_type="Node3D", parent=".")
    w.add_node("Props", node_type="Node3D", parent=".")
    w.add_node("Hazards", node_type="Node3D", parent=".")
    w.add_node("StorySpots", node_type="Node3D", parent=".")
    w.add_node("Collision", node_type="Node3D", parent=".")
    w.add_node("FloorBody", node_type="StaticBody3D", parent="Collision", props=["collision_mask = 0"])
    w.add_node("WallBody", node_type="StaticBody3D", parent="Collision", props=["collision_mask = 0"])
    w.add_node("CoverBody", node_type="StaticBody3D", parent="Collision", groups=["cover"], props=["collision_mask = 0"])

    for idx, (r, start, length) in enumerate(floor_runs, start=1):
        width_m = length * ts
        x0, cz = cell_center(start, r)
        x1, _ = cell_center(start + length - 1, r)
        cx = (x0 + x1) * 0.5
        shape_id = w.add_sub(
            "BoxShape3D",
            [f"size = Vector3({fmt(width_m)}, 1, {fmt(ts)})"],
            cache_key=f"floor_col_{length}",
        )
        w.add_node(
            f"FloorCol_{idx:02d}",
            node_type="CollisionShape3D",
            parent="Collision/FloorBody",
            props=[
                f"transform = {transform_rot_y(0, cx, -0.5, cz)}",
                f'shape = SubResource("{shape_id}")',
            ],
        )

    # EntryPoint + StorySpots + Pits (active in both Stage 1 and Stage 2)
    entry_pos: Optional[Tuple[float, float]] = None
    story_idx = 0
    pit_idx = 0
    pit_scene_path = theme["pit_scene"]
    pit_ext = w.add_ext("PackedScene", str(pit_scene_path)) if pit_scene_path else None

    for r in range(rows):
        for c in range(cols):
            ch = tile_at(c, r)
            cx, cz = cell_center(c, r)
            if ch == "E" and entry_pos is None:
                entry_pos = (cx, cz)
            elif ch == "S":
                story_idx += 1
                w.add_node(
                    f"StorySpot_{story_idx:02d}",
                    node_type="Marker3D",
                    parent="StorySpots",
                    props=[f"transform = {transform_rot_y(0, cx, 0.0, cz)}"],
                )
            elif ch == "O" and pit_ext is not None:
                pit_idx += 1
                w.add_node(
                    f"CrusherPit_{pit_idx:02d}",
                    parent="Hazards",
                    instance_ext_id=pit_ext,
                    props=[f"transform = {transform_rot_y(0, cx, 0.0, cz)}"],
                )

    if entry_pos is None:
        # Fallback: pick walkable tile closest to South center
        best_dist = 1e9
        for r in range(rows - 1, -1, -1):
            for c in range(cols):
                if is_walkable(c, r):
                    cx, cz = cell_center(c, r)
                    dist = abs(cx) + (rows - 1 - r) * ts * 2.0
                    if dist < best_dist:
                        best_dist = dist
                        entry_pos = (cx, cz)
        if entry_pos is None:
            entry_pos = (0.0, 0.0)

    w.add_node("InteriorSlots", node_type="Node3D", parent=".")
    w.add_node(
        "EntryPoint",
        node_type="Marker3D",
        parent="InteriorSlots",
        props=[f"transform = {transform_rot_y(0, entry_pos[0], 0.0, entry_pos[1])}"],
    )
    w.add_node("EnemySpawns", node_type="Node3D", parent="InteriorSlots")
    w.add_node("TrapSlots", node_type="Node3D", parent="InteriorSlots")
    w.add_node("BreakableSlots", node_type="Node3D", parent="InteriorSlots")
    w.add_node("Doors", node_type="Node3D", parent=".")

    trap_idx = 0
    for r in range(rows):
        for c in range(cols):
            if tile_at(c, r) == "T":
                trap_idx += 1
                cx, cz = cell_center(c, r)
                w.add_node(
                    f"TrapSlot_{trap_idx:02d}",
                    node_type="Marker3D",
                    parent="InteriorSlots/TrapSlots",
                    props=[f"transform = {transform_rot_y(0, cx, 0.0, cz)}"],
                )

    if not full_stage:
        return w.render()

    # ── STAGE 2: WALLS, LOW CURBS, DOORS, COVER & SPAWNS ────────────────────
    use_f1_glbs = bool(theme["use_f1_glbs"])
    f1_exts: Dict[str, str] = {}
    if use_f1_glbs:
        for key, path in F1_MODULAR_SCENES.items():
            f1_exts[key] = w.add_ext("PackedScene", path)

    gate_scene_path = theme["gate_scene"]
    gate_ext = w.add_ext("PackedScene", str(gate_scene_path)) if gate_scene_path else None

    wall_col_ns = w.add_sub("BoxShape3D", [f"size = Vector3({fmt(ts)}, 4.4, 1)"], cache_key="wcol_ns")
    wall_col_ew = w.add_sub("BoxShape3D", [f"size = Vector3(1, 4.4, {fmt(ts)})"], cache_key="wcol_ew")
    hole_col = w.add_sub("BoxShape3D", [f"size = Vector3({fmt(ts)}, 4.4, {fmt(ts)})"], cache_key="hole_col")
    lintel_mesh = w.add_sub(
        "BoxMesh",
        [f'material = SubResource("{metal_mat}")', "size = Vector3(4.2, 1.4, 0.9)"],
        cache_key="lintel_mesh",
    )

    # Parametric fallback meshes for Floors 2-4
    tall_wall_mesh = None
    curb_mesh = None
    pillar_mesh = None
    if not use_f1_glbs:
        tall_wall_mesh = w.add_sub(
            "BoxMesh",
            [f'material = SubResource("{wall_mat}")', f"size = Vector3({fmt(ts)}, 4.4, 0.8)"],
            cache_key="param_tall_wall",
        )
        curb_mesh = w.add_sub(
            "BoxMesh",
            [f'material = SubResource("{wall_mat}")', f"size = Vector3({fmt(ts)}, 0.85, 0.55)"],
            cache_key="param_curb",
        )
        pillar_mesh = w.add_sub(
            "BoxMesh",
            [f'material = SubResource("{wall_mat}")', "size = Vector3(1.9, 3.4, 1.9)"],
            cache_key="param_pillar",
        )

    cover_cyl = w.add_sub("CylinderShape3D", ["height = 3.4", "radius = 0.98"], cache_key="cover_cyl")

    # Identify exterior edge for each 'D' tile (prefer North -> West -> East -> South)
    door_edges: Dict[Tuple[int, int], str] = {}
    door_letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    door_count = 0

    for r in range(rows):
        for c in range(cols):
            if tile_at(c, r) != "D":
                continue
            for d_name, (dc, dr) in [("N", (0, -1)), ("W", (-1, 0)), ("E", (1, 0)), ("S", (0, 1))]:
                if tile_at(c + dc, r + dr) == ".":
                    door_edges[(c, r)] = d_name
                    break

    # Place perimeter walls, curbs, and doors
    f1_tall_cycle = ["wall_bay", "wall_pipe", "wall_chute"]
    for r in range(rows):
        for c in range(cols):
            if not is_walkable(c, r):
                continue
            cx, cz = cell_center(c, r)

            edges = [
                ("N", 0, -1, cx, cz - half, cx, cz - half - 0.5, 0, True, wall_col_ns),
                ("S", 0, 1, cx, cz + half, cx, cz + half + 0.5, 180, False, wall_col_ns),
                ("W", -1, 0, cx - half, cz, cx - half - 0.5, cz, 90, True, wall_col_ew),
                ("E", 1, 0, cx + half, cz, cx + half + 0.5, cz, -90, False, wall_col_ew),
            ]
            for d_name, dc, dr, wx, wz, colx, colz, rot, is_tall, col_shape in edges:
                # Only build perimeter walls against exterior void '.', not interior pits 'O'
                if tile_at(c + dc, r + dr) != ".":
                    continue

                if door_edges.get((c, r)) == d_name:
                    letter = door_letters[door_count % len(door_letters)]
                    door_count += 1
                    _place_door(
                        w, letter, d_name, cx, cz, half, rot,
                        use_f1_glbs, f1_exts, gate_ext, lintel_mesh,
                    )
                    continue

                if use_f1_glbs:
                    if is_tall:
                        pick = f1_tall_cycle[(c * 3 + r * 5) % len(f1_tall_cycle)]
                        w.add_node(
                            f"Wall_{d_name}_{c}_{r}",
                            parent="Walls",
                            instance_ext_id=f1_exts[pick],
                            props=[f"transform = {transform_rot_y(rot, wx, 0.0, wz)}"],
                        )
                    else:
                        w.add_node(
                            f"Curb_{d_name}_{c}_{r}",
                            parent="Walls",
                            instance_ext_id=f1_exts["curb"],
                            props=[f"transform = {transform_rot_y(rot, wx, 0.0, wz)}"],
                        )
                else:
                    if is_tall:
                        w.add_node(
                            f"Wall_{d_name}_{c}_{r}",
                            node_type="MeshInstance3D",
                            parent="Walls",
                            props=[
                                f"transform = {transform_rot_y(rot, wx, 2.2, wz)}",
                                f'mesh = SubResource("{tall_wall_mesh}")',
                            ],
                        )
                    else:
                        w.add_node(
                            f"Curb_{d_name}_{c}_{r}",
                            node_type="MeshInstance3D",
                            parent="Walls",
                            props=[
                                f"transform = {transform_rot_y(rot, wx, 0.425, wz)}",
                                f'mesh = SubResource("{curb_mesh}")',
                            ],
                        )

                w.add_node(
                    f"WallCol_{d_name}_{c}_{r}",
                    node_type="CollisionShape3D",
                    parent="Collision/WallBody",
                    props=[
                        f"transform = {transform_rot_y(0, colx, 2.2, colz)}",
                        f'shape = SubResource("{col_shape}")',
                    ],
                )

    # Open Hole ('H') invisible fall-prevention colliders (no visual walls or curbs).
    # Layer 10 (OpenHole) stops bodies only: hooks, shots and sight lines pass over.
    if any(tile_at(c, r) == "H" for r in range(rows) for c in range(cols)):
        w.add_node(
            "HoleBody",
            node_type="StaticBody3D",
            parent="Collision",
            groups=["open_hole"],
            props=["collision_layer = 512", "collision_mask = 0"],
        )
    for r in range(rows):
        for c in range(cols):
            if tile_at(c, r) == "H":
                cx, cz = cell_center(c, r)
                w.add_node(
                    f"HoleCol_{c}_{r}",
                    node_type="CollisionShape3D",
                    parent="Collision/HoleBody",
                    props=[
                        f"transform = {transform_rot_y(0, cx, 2.2, cz)}",
                        f'shape = SubResource("{hole_col}")',
                    ],
                )

    # Cover Pillars ('P') and Enemy Spawns ('X')
    pillar_idx = 0
    spawn_points: List[Tuple[float, float]] = []
    for r in range(rows):
        for c in range(cols):
            ch = tile_at(c, r)
            cx, cz = cell_center(c, r)
            if ch == "P":
                pillar_idx += 1
                if use_f1_glbs:
                    w.add_node(
                        f"Pillar_{pillar_idx:02d}",
                        parent="Props",
                        instance_ext_id=f1_exts["pillar"],
                        props=[f"transform = {transform_rot_y(0, cx, 0.0, cz)}"],
                    )
                else:
                    w.add_node(
                        f"Pillar_{pillar_idx:02d}",
                        node_type="MeshInstance3D",
                        parent="Props",
                        props=[
                            f"transform = {transform_rot_y(0, cx, 1.7, cz)}",
                            f'mesh = SubResource("{pillar_mesh}")',
                        ],
                    )
                w.add_node(
                    f"PillarCol_{pillar_idx:02d}",
                    node_type="CollisionShape3D",
                    parent="Collision/CoverBody",
                    props=[
                        f"transform = {transform_rot_y(0, cx, 1.7, cz)}",
                        f'shape = SubResource("{cover_cyl}")',
                    ],
                )
            elif ch == "X":
                spawn_points.append((cx, cz))

    # Fallback enemy spawns if user didn't paint any 'X' tiles
    if not spawn_points:
        candidates: List[Tuple[float, float]] = []
        for r in range(rows):
            for c in range(cols):
                if tile_at(c, r) in {"#", "="}:
                    cx, cz = cell_center(c, r)
                    if math.hypot(cx - entry_pos[0], cz - entry_pos[1]) >= ts * 1.5:
                        candidates.append((cx, cz))
        step = max(1, len(candidates) // 6)
        spawn_points = candidates[::step][:6]

    for idx, (sx, sz) in enumerate(spawn_points, start=1):
        w.add_node(
            f"EnemySpawn_{idx:02d}",
            node_type="Marker3D",
            parent="InteriorSlots/EnemySpawns",
            props=[f"transform = {transform_rot_y(0, sx, 0.0, sz)}"],
        )

    if add_more is not None:
        add_more(w)
    return w.render()


def _place_door(
    w: TscnWriter,
    letter: str,
    d_name: str,
    cx: float,
    cz: float,
    half: float,
    rot: int,
    use_f1_glbs: bool,
    f1_exts: Dict[str, str],
    gate_ext: Optional[str],
    lintel_mesh: str,
) -> None:
    # Outward normal vector for each direction
    nx, nz = {"N": (0.0, -1.0), "S": (0.0, 1.0), "W": (-1.0, 0.0), "E": (1.0, 0.0)}[d_name]
    # Tangent vector (left/right along wall)
    tx, tz = -nz, nx

    marker_x = cx + nx * (half - 1.1)
    marker_z = cz + nz * (half - 1.1)
    gate_x = cx + nx * (half + 0.05)
    gate_z = cz + nz * (half + 0.05)
    lintel_x = cx + nx * (half + 0.15)
    lintel_z = cz + nz * (half + 0.15)

    if use_f1_glbs:
        fx = cx + nx * (half + 0.35)
        fz = cz + nz * (half + 0.35)
        w.add_node(
            f"DoorFrame_{letter}_L",
            parent="Walls",
            instance_ext_id=f1_exts["corner"],
            props=[f"transform = {transform_rot_y(rot, fx - tx * 2.0, 0.0, fz - tz * 2.0)}"],
        )
        w.add_node(
            f"DoorFrame_{letter}_R",
            parent="Walls",
            instance_ext_id=f1_exts["corner"],
            props=[f"transform = {transform_rot_y(rot, fx + tx * 2.0, 0.0, fz + tz * 2.0)}"],
        )

    w.add_node(
        f"DoorLintel_{letter}",
        node_type="MeshInstance3D",
        parent="Walls",
        props=[
            f"transform = {transform_rot_y(rot, lintel_x, 4.6, lintel_z)}",
            f'mesh = SubResource("{lintel_mesh}")',
        ],
    )
    w.add_node(
        f"ExitDoor_{letter}_Marker",
        node_type="Marker3D",
        parent="Doors",
        props=[f"transform = {transform_rot_y(rot, marker_x, 0.0, marker_z)}"],
    )
    if gate_ext:
        w.add_node(
            f"Gate_ExitDoor_{letter}",
            parent="Doors",
            instance_ext_id=gate_ext,
            props=[f"transform = {transform_rot_y(rot, gate_x, 0.0, gate_z)}"],
        )


def main() -> int:
    parser = argparse.ArgumentParser(description="Build a Godot .tscn room from a 4m-grid blueprint.")
    parser.add_argument("blueprint", type=Path, help="Path to .room.json or ASCII .txt blueprint")
    parser.add_argument(
        "--stage",
        choices=["ground", "full"],
        default="ground",
        help="ground = floor + collision + EntryPoint only; full = add walls, curbs, doors & spawns",
    )
    parser.add_argument("--name", default=None, help="Override room name")
    parser.add_argument("--floor", type=int, default=None, choices=[1, 2, 3, 4], help="Override floor theme (1-4)")
    parser.add_argument("--output", type=Path, default=None, help="Explicit output .tscn path")
    args = parser.parse_args()

    bp = load_blueprint(args.blueprint, args.name, args.floor)
    repo_root = Path(__file__).resolve().parent.parent
    out_path = args.output or (repo_root / "scenes" / "rooms" / f"floor{bp['floor']}" / f"{bp['name']}.tscn")
    out_path.parent.mkdir(parents=True, exist_ok=True)

    tscn = build_tscn(bp, args.stage)
    out_path.write_text(tscn, encoding="utf-8", newline="\n")
    print(f"[room_builder] Wrote ({args.stage}) -> {out_path} ({bp['cols'] * bp['tile_size']:.0f}m x {bp['rows'] * bp['tile_size']:.0f}m, Floor {bp['floor']})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
