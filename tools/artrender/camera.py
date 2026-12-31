"""One orthographic Cycles exposure for all layers. Y points up until socket export."""

from pathlib import Path
from typing import Any

import bpy
import numpy as np
import OpenEXR
from mathutils import Quaternion, Vector
from PIL import Image

from artgen.canvas import Canvas
from artgen.png import to_bytes

PPM = 128
SIDE = 320
ROOT = Path(__file__).resolve().parents[2]
RGB = tuple[float, float, float]
Shot = tuple[Image.Image, Image.Image, Image.Image]


class Camera:
    def __init__(self, layers: list[str], output: Path):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.layers = layers
        self.output = output
        scene = bpy.context.scene
        render = scene.render
        render.engine = "CYCLES"
        scene.cycles.samples = 8
        scene.cycles.max_bounces = 0
        scene.cycles.use_denoising = False
        render.resolution_x, render.resolution_y = SIDE * len(layers), SIDE
        render.resolution_percentage = 100
        render.film_transparent = render.use_persistent_data = True
        render.image_settings.media_type = "MULTI_LAYER_IMAGE"
        render.image_settings.color_depth = "32"
        render.filepath = str(output)
        view = scene.view_layers[0]
        view.use_pass_normal = view.use_pass_z = view.use_pass_uv = view.use_pass_object_index = True
        bpy.ops.object.camera_add(location=(0, 0, 6))
        scene.camera = bpy.context.object
        scene.camera.data.type = "ORTHO"
        scene.camera.data.ortho_scale = render.resolution_x / PPM

        material = bpy.data.materials.new("Unlit")
        tree = material.node_tree
        emit = tree.nodes.new("ShaderNodeEmission")
        info = tree.nodes.new("ShaderNodeObjectInfo")
        tree.links.new(info.outputs["Color"], emit.inputs[0])
        tree.links.new(emit.outputs[0], tree.nodes["Material Output"].inputs[0])
        self.meshes = []
        for exponent in (1, 0.32):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14)
            obj = bpy.context.object
            mesh = obj.data
            for vertex in mesh.vertices:
                vertex.co = [np.sign(x) * abs(x) ** exponent for x in vertex.co]
            for polygon in mesh.polygons:
                polygon.use_smooth = True
            mesh.materials.append(material)
            self.meshes.append(mesh)
            bpy.data.objects.remove(obj, do_unlink=True)
        self.objects: list[Any] = []
        self.count = 0
        with Image.open(ROOT / "docs/art/reference/materials.jpg") as sheet:
            self.grain = np.array(sheet.convert("L").resize((1024, 512)), dtype=float)
        for y in (0, 256):
            for x in range(0, 1024, 256):
                cell = self.grain[y:y + 256, x:x + 256]
                cell -= cell.mean()

    def volume(self, layer: str, center: Vector, radii: tuple, colour: RGB, cell: int = 3,
               rotation: Quaternion | None = None, box: bool = False, shine: int = 8) -> None:
        # Reuse objects and meshes between exposures to keep the BVH small and stable.
        if self.count == len(self.objects):
            new = bpy.data.objects.new(layer, self.meshes[box])
            bpy.context.collection.objects.link(new)
            self.objects.append(new)
        obj = self.objects[self.count]
        self.count += 1
        obj.hide_render = False
        obj.data = self.meshes[box]
        column = self.layers.index(layer) - (len(self.layers) - 1) / 2
        obj.location = center + Vector((column * SIDE / PPM, 0, 0))
        obj.scale = radii
        obj.rotation_mode = "QUATERNION"
        obj.rotation_quaternion = rotation or Quaternion()
        obj.color = (*colour, 1)
        obj.pass_index = 1 + cell + shine * 10

    def shoot(self) -> dict[str, Shot]:
        for obj in self.objects[self.count:]:
            obj.hide_render = True
        self.count = 0
        bpy.ops.render.render(write_still=True)
        with OpenEXR.File(str(self.output), separate_channels=True) as file:
            planes = {k.removeprefix("ViewLayer."): c.pixels
                      for part in file.parts for k, c in part.channels.items()}
            return {layer: self._finish(planes, i * SIDE) for i, layer in enumerate(self.layers)}

    def _finish(self, planes: dict, start: int) -> Shot:
        # Shade only occupied pixels. Sample the painted material in UV space so it moves
        # with the bone, then darken the lip of each overlap using the depth pass.
        y, x = np.where(planes["Combined.A"][:, start:start + SIDE] > 0)
        if not len(x) or min(x.min(), y.min(), SIDE - 1 - x.max(), SIDE - 1 - y.max()) < 2:
            raise ValueError("empty layer or clipped silhouette")
        rect = np.s_[y.min()-2:y.max()+3, start+x.min()-2:start+x.max()+3]

        def plane(key: str) -> np.ndarray:
            return planes[key][rect].astype(float)

        h, w = plane("Combined.A").shape
        canvas = Canvas(w, h, 0)
        canvas.alpha = plane("Combined.A")
        rgb = np.stack([plane("Combined." + k) for k in "RGB"], axis=2)
        normals = np.stack([plane("Normal." + k) for k in "XYZ"], axis=2)
        index = plane("Object Index.X").astype(int)
        cell = np.maximum(0, index % 10 - 1)
        u = cell % 4 * 256 + 5 + (plane("UV.U") * 245).astype(int)
        v = cell // 4 * 256 + 5 + (plane("UV.V") * 245).astype(int)
        tone = 0.74 + 0.26 * np.clip(normals[..., 2], 0, 1) + self.grain[v, u] * 0.0031
        canvas.colour = rgb * (tone / np.maximum(canvas.alpha, 0.01))[..., None]
        canvas.relief = np.clip(6 - plane("Depth.Z"), 0, 3) * 55
        canvas.finish(outline=0.76)
        normals[index == 0] = [0, 0, 1]
        images = []
        for array, fill in [(np.dstack((canvas.colour, canvas.alpha)), (0, 0, 0, 0)),
                            (normals * 0.5 + 0.5, (128, 128, 255)), ((index // 10) / 100, 0)]:
            region = Image.fromarray(to_bytes(array))
            full = Image.new(region.mode, (SIDE, SIDE), fill)
            full.paste(region, (int(x.min()) - 2, int(y.min()) - 2))
            images.append(full)
        return tuple(images)
