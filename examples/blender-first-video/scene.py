#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 Muse Video Studio Framework contributors
# This file uses Blender's bpy API and is distributed under GPL-3.0-or-later.
# See https://www.gnu.org/licenses/gpl-3.0.html for the license text.
"""Minimal deterministic Blender scene: animated MUSE title with a ring.

Run through the skill wrapper:
  python curated/blender-headless/scripts/blender_render.py scene.py \
    --out out.mp4 --width 640 --height 360 --duration 4 --fps 30

The wrapper passes after `--`:
  --frames-dir DIR --fps N --width N --height N --duration SECONDS
"""
from __future__ import annotations

import argparse
import math
import os
import sys

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    parser = argparse.ArgumentParser()
    parser.add_argument("--frames-dir", required=True)
    parser.add_argument("--fps", type=int, default=30)
    parser.add_argument("--width", type=int, default=640)
    parser.add_argument("--height", type=int, default=360)
    parser.add_argument("--duration", type=float, default=4.0)
    return parser.parse_args(argv)


def material(name: str, color: tuple[float, float, float, float],
             metallic: float = 0.0, roughness: float = 0.3,
             emission: tuple[float, float, float, float] | None = None,
             strength: float = 1.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is None:
        return mat
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = emission
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def choose_engine(scene: bpy.types.Scene) -> str:
    engines = {
        item.identifier
        for item in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items
    }
    preferred = os.environ.get("MUSE_BLENDER_ENGINE", "").strip()
    candidates: tuple[str, ...] = (preferred,) if preferred else ()
    candidates += ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH")
    for engine in candidates:
        if engine in engines:
            scene.render.engine = engine
            return engine
    return scene.render.engine


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    engine = choose_engine(scene)
    if engine.startswith("BLENDER_EEVEE"):
        try:
            scene.eevee.taa_render_samples = 24
        except AttributeError:
            pass

    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg is not None:
        bg.inputs[0].default_value = (0.012, 0.018, 0.035, 1.0)
        bg.inputs[1].default_value = 0.7

    # Floor.
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
    floor = bpy.context.object
    floor.name = "Floor"
    floor.data.materials.append(
        material("FloorMat", (0.015, 0.02, 0.035, 1.0), roughness=0.35)
    )

    # Main 3D title.
    curve = bpy.data.curves.new("MuseTitle", type="FONT")
    curve.body = "MUSE"
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.size = 1.25
    curve.extrude = 0.14
    curve.bevel_depth = 0.018
    curve.bevel_resolution = 3
    title = bpy.data.objects.new("MuseTitle", curve)
    scene.collection.objects.link(title)
    title.location = (0, 0, 1.55)
    title.rotation_euler = (math.radians(90), 0, 0)
    title.data.materials.append(
        material(
            "TitleMat",
            (0.92, 0.88, 0.76, 1.0),
            metallic=0.75,
            roughness=0.18,
            emission=(0.92, 0.75, 0.35, 1.0),
            strength=0.15,
        )
    )

    # Thin emissive ring behind the title.
    bpy.ops.mesh.primitive_torus_add(
        major_radius=2.55,
        minor_radius=0.035,
        major_segments=96,
        minor_segments=12,
        location=(0, 0.15, 1.55),
        rotation=(math.radians(90), 0, 0),
    )
    ring = bpy.context.object
    ring.name = "Ring"
    ring.data.materials.append(
        material(
            "RingMat",
            (0.1, 0.7, 1.0, 1.0),
            metallic=0.2,
            roughness=0.2,
            emission=(0.1, 0.65, 1.0, 1.0),
            strength=4.0,
        )
    )
    ring.keyframe_insert(data_path="rotation_euler", frame=1)
    ring.rotation_euler[2] = math.radians(360)
    ring.keyframe_insert(data_path="rotation_euler", frame=max(2, int(round(args.duration * args.fps))))

    # Camera tracking an empty target.
    cam_data = bpy.data.cameras.new("Camera")
    cam = bpy.data.objects.new("Camera", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 52
    target = bpy.data.objects.new("Target", None)
    scene.collection.objects.link(target)
    target.location = (0, 0, 1.25)
    track = cam.constraints.new("TRACK_TO")
    track.target = target
    track.track_axis = "TRACK_NEGATIVE_Z"
    track.up_axis = "UP_Y"

    total = max(1, int(round(args.duration * args.fps)))
    keys = 6
    for i in range(keys):
        frame = 1 + round((total - 1) * i / (keys - 1))
        x = -7.2 + 14.4 * i / (keys - 1)
        y = -8.2
        z = 4.2 + 0.7 * math.sin(math.pi * i / (keys - 1))
        cam.location = (x, y, z)
        cam.keyframe_insert(data_path="location", frame=frame)

    # Key light + cool rim light.
    bpy.ops.object.light_add(type="AREA", location=(4.5, -5.5, 8.0))
    key = bpy.context.object
    key.data.energy = 900
    key.data.size = 5.0
    key.rotation_euler = (math.radians(35), math.radians(20), math.radians(25))

    bpy.ops.object.light_add(type="AREA", location=(-6.0, 1.5, 4.5))
    rim = bpy.context.object
    rim.data.energy = 700
    rim.data.size = 4.0
    rim.data.color = (0.25, 0.55, 1.0)
    rim.rotation_euler = (math.radians(70), 0, math.radians(-60))

    bpy.ops.object.light_add(type="SUN", location=(0, 0, 10))
    sun = bpy.context.object
    sun.data.energy = 1.5
    sun.rotation_euler = (math.radians(15), math.radians(25), math.radians(-20))

    # Render settings.
    scene.render.resolution_x = args.width
    scene.render.resolution_y = args.height
    scene.render.resolution_percentage = 100
    scene.render.fps = args.fps
    scene.frame_start = 1
    scene.frame_end = total
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.film_transparent = False
    os.makedirs(args.frames_dir, exist_ok=True)
    scene.render.filepath = os.path.join(args.frames_dir, "frame_####")
    print(
        f"scene: engine={engine} frames={total} "
        f"resolution={args.width}x{args.height}",
        flush=True,
    )
    bpy.ops.render.render(animation=True)


if __name__ == "__main__":
    main()
