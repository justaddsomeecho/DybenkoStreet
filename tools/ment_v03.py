"""Fit the rendered Ment-v03 parts to the existing game skeleton in background Blender."""

import numpy as np


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def glove_pose(points, groups):
    """Unbend the continuous leather glove using its authored digit sections.

    Work in mm in a single (positive X) hand. The palm origin is the IK
    reference and the cuff shares its sleeve's coordinates until the wrist.
    """
    u, y, z = points.T
    palm = smooth(696, 736, u)
    along = (u-464)/308
    across = (z - (1406 - .09*(u-700))) * (.96-.37*palm)
    x = 281-24*along + across
    h = 1163-345*along - .07*across
    depth = y-4 + 17-6*along
    x += palm * (257 + (z-(1404-.132*(u-750)))*.57 - x)
    h += palm * (818 + (772-u)*.9125 - h)
    depth += palm * (11+(y-4)*.754 - depth)
    rest = np.stack((x, h, depth), axis=1)
    thumb = np.zeros(len(u))
    # The knuckles share vertices at the webbing. All remaining rings have
    # 16 samples. Keep each finger's taper, length and natural lateral splay.
    for name in ('Index', 'Middle', 'Ring', 'Little'):
        ids = groups[name]
        rings = ids[len(ids) % 16:].reshape(-1, 16)
        p = points[rings]
        center = p.mean(axis=1)
        w = smooth(790, 816, center[:, 0])[:, None]
        rest[rings, 0] += w*(257 + (p[:, :, 2]-center[:, None, 2])*.69 - rest[rings, 0])
        rest[rings, 1] = 792-(p[:, :, 0]-800)*.91
    # The thumb is splayed in Blender. In the bind pose it points down so
    # both the flashlight and file IK can swing it against the fingers.
    rings = groups['Thumb'].reshape(-1, 20)
    p = points[rings]
    center = p.mean(axis=1)
    axis = np.gradient(center, axis=0)
    axis /= np.linalg.norm(axis, axis=1, keepdims=True)
    radius = p-center[:, None]
    # Shortest rotation from the section tangent to +X.
    transverse = radius[:, :, 1:] - axis[:, None, 1:] * (
        radius[:, :, :1] + np.sum(radius*axis[:, None], axis=2, keepdims=True)
    ) / (1 + axis[:, None, :1])
    length = np.r_[0., np.linalg.norm(np.diff(center, axis=0), axis=1).cumsum()]
    length *= 96.8/length[-1]
    strength = smooth(0., 31., length)[:, None]
    target = np.empty_like(p)
    target[:, :, 0] = 247 + .69*transverse[:, :, 1]
    target[:, :, 1] = 840 - length[:, None]
    target[:, :, 2] = -14 + .69*transverse[:, :, 0]
    rest[rings] += strength[:, :, None]*(target-rest[rings])
    thumb[rings] = strength
    # Round the web into the palm. The first section exits the side of
    # the hand, then the thumb turns down along its own joint axis.
    root = rest[rings[0]]
    dx, dh, _ = (root-root.mean(axis=0)).T
    rest[rings[0], 0] -= 4.
    rest[rings[0], 2] += 1. - .36*dx - .23*dh
    rest[rings[1], 0] -= 1.5
    rest[rings[1], 2] -= 5.
    rest[rings[2], 2] -= 2.4
    thumb[rings[0]] = .2
    return rest, thumb


def glove_weights(height, thumb, elbow, palm, ramp):
    wrist = ramp(851, 903, height)
    if thumb > 0.001:
        tip = ramp(35, 65, 840-height)
        return [(palm, 1-thumb), (palm+4, thumb*(1-tip)), (palm+5, thumb*tip)]
    if height > 812:
        return [(elbow, wrist), (palm, 1-wrist)]
    knuckle = ramp(782, 812, height)
    middle = ramp(25, 53, 792-height)
    tip = ramp(58, 82, 792-height)
    return [(palm, knuckle), (palm+1, 1-knuckle-middle),
            (palm+2, middle-tip), (palm+3, tip)]


# Each budget applies per object, after shape keys and modifiers. Keep the
# close-up portrait, cloth silhouette and prop contact surfaces most detailed.
# Stitch threads, loose hair curves and underlayers are below pixel size.
BUDGET = {
    'Face |': 13550, 'Throat |': 370, 'Head |': 210, 'Neck': 140,
    'Ear flap | rolled': 125, 'Ear flap | tuck': 85,
    'Padded winter': 790, 'Flap lining': 75,
    'Cap | high tilted': 1160, 'Cap | fitted': 360,
    'Cap | gilt rays': 16, 'Cap | brass': 60,
    'Cap | sunburst inlay': 98, 'Cap | sunburst': 55,
    'Cap | wreath': 50, 'Cap | cockade': 82,
    'Cap | repoussé': 315, 'Cap | cord slides': 380,
    'Crown | red': 520, 'Band |': 260,
    'Peak |': 670, 'Visor lip': 192, 'Enamel |': 36,
    'Collar | curly': 2160, 'Collar | inner roll': 104, 'Collar | underfold': 84,
    'Tie |': 135, 'Shirt |': 120,
    'Double-breasted': 5150, 'Greatcoat | tailored': 2160,
    'Turned cuff': 154, 'Cuff | topstitch': 80, 'Cuff | inner': 82,
    'Lapel | broadcloth': 105, 'Lapel | rolled': 68,
    'Coat | folded overlap': 170, 'Pocket |': 40, 'Slanted welt': 75,
    'Back vent |': 56, 'Folded hem': 160,
    'Glove | fitted leather': 1920, 'Glove | bound wrist': 190,
    'Shoulder board | rolled': 135, 'Shoulder board | stitched': 0,
    'Shoulder board': 132, 'Rank |': 56, 'Officer | shield': 108,
    'Shield | border': 105, 'Shield | relief': 10, 'Badge | star': 36,
    'Button | domed': 66, 'Button | embossed': 36,
    'Button | incised': 49, 'Buttonhole': 16,
    'Trousers | pressed': 1630, 'Boot | heel': 126,
    'Boot | leather': 740, 'Boot | thick': 198, 'Boot | welt': 138,
    'Boot | cross lacing': 200, 'Boot | eyestay': 70,
}

# Match the numbered surfaces in ment.py for pieces added in the new sculpt.
MATERIALS = {
    'Eyes | corneal sheen': (102, 'ffffff'),
    'Portrait | dark chestnut': (11, '251e1a'),
    'Gloves | fine grain black leather': (12, '302d2e'),
    'Gloves | wrist lining': (12, '171519'),
    'Uniform | black tie': (6, '252225'),
    'Uniform | dark collar backing': (11, '302b2a'),
    'Boot | woven black laces': (6, '211d1a'),
    'Cap | twisted bullion': (7, 'dcaf6a'),
    'Cap | brocade shadow': (7, '865228'),
}


def fit_glove(obj):
    from mathutils import Vector
    ids = {g.name: [] for g in obj.vertex_groups}
    for v in obj.data.vertices:
        ids[obj.vertex_groups[v.groups[0].group].name].append(v.index)
    points = np.array([obj.matrix_world @ v.co for v in obj.data.vertices])*1000
    side = np.sign(points[0, 0])
    points[:, 0] *= side
    rest, thumb = glove_pose(points, {k: np.array(v) for k, v in ids.items()})
    inv = obj.matrix_world.inverted()
    for v, (x, y, z) in zip(obj.data.vertices, rest):
        v.co = inv @ (Vector((side*x, z, y))*.001)
    attr = obj.data.attributes.new('Opposition', 'FLOAT', 'POINT')
    attr.data.foreach_set('value', thumb.astype('f'))
    obj.data.update()


def prepare(scene, graph):
    # The renderable garment collections include untagged parts. Ignore the
    # archived T-pose components and the entire lighting/photography setup.
    parts = {'Head', 'Service cap', 'Gloves', 'Greatcoat', 'Uniform details',
             'Trousers and boots'}
    selected = {}
    for obj in sorted(scene.objects, key=lambda ob: ob.name):
        if obj.type != 'MESH' or obj.hide_render:
            continue
        part = obj.users_collection[0].name.split(' • ')[-1]
        if part not in parts:
            continue
        budget = next((v for k, v in BUDGET.items() if obj.name.startswith(k)), 0)
        if not budget:
            continue
        if obj.name.startswith('Glove | fitted leather'):
            fit_glove(obj)
        selected[obj] = budget

    graph.update()
    counts = {o: len(o.evaluated_get(graph).data.loop_triangles) for o in selected}
    for obj, budget in selected.items():
        if counts[obj] > budget:
            mod = obj.modifiers.new('Game mesh', 'DECIMATE')
            mod.ratio = budget/counts[obj]
            mod.use_collapse_triangulate = True
    eyes = scene.objects['Eyes | inset glints']
    sample_eyes(eyes)
    selected[eyes] = len(eyes.data.loop_triangles)
    braid = scene.objects['Cap | laid gold cord']
    sample_braid(braid)
    selected[braid] = len(braid.data.loop_triangles)
    graph.update()
    return selected


def sample_braid(obj):
    """Replace six wound wires with two cords, retaining the twist in UVs."""
    import bpy
    data = obj.data
    # Three helices per cord, eight vertices per wire cross section.
    wires = np.array([v.co[:] for v in data.vertices]).reshape(2, 3, -1, 8, 3)
    strands = wires.mean(axis=3)
    path = strands.mean(axis=1)
    tangent = np.gradient(path, axis=1)
    side = np.cross(tangent, [0., 0., 1.])
    side /= np.linalg.norm(side, axis=2, keepdims=True)
    up = np.cross(side, tangent)
    up /= np.linalg.norm(up, axis=2, keepdims=True)
    offset = strands[:, 0] - path
    twist = np.unwrap(np.arctan2((offset*side).sum(2), (offset*up).sum(2)))
    radius = np.linalg.norm(offset, axis=2).mean() + np.linalg.norm(
        wires[:, 0, :, 0] - strands[:, 0], axis=2).mean()
    rows = np.linspace(0, path.shape[1]-1, 41).round().astype(int)
    angle = np.arange(8)*np.pi/4
    ring = (np.cos(angle)[:, None]*up[:, rows, None] +
            np.sin(angle)[:, None]*side[:, rows, None])
    points = path[:, rows, None] + radius*ring
    faces, uvs = [], []
    for pair in range(2):
        for i in range(len(rows)-1):
            start = (pair*len(rows)+i)*8
            a, b = -3*twist[pair, rows[i:i+2]]
            for j in range(8):
                u, v = start+j, start+(j+1)%8
                faces.append((u, v, v+8, u+8))
                lo, hi = 3*angle[j], 3*(angle[j]+np.pi/4)
                uvs.extend(((a, lo), (a, hi), (b, hi), (b, lo)))
    mesh = bpy.data.meshes.new('Bullion cord')
    mesh.from_pydata(points.reshape(-1, 3).tolist(), [], faces)
    mesh.materials.append(obj.active_material)
    mesh.polygons.foreach_set('use_smooth', np.ones(len(faces), dtype=bool))
    mesh.uv_layers.new().data.foreach_set('uv', np.array(uvs, dtype='f').ravel())
    mesh.update()
    obj.data = mesh


def bake_eyes(obj, output):
    """Preserve both asymmetric iris paintings before simplifying the eye mesh."""
    from greatcoat import save_rgba
    raw = np.array([v.color[:] for v in obj.data.attributes['Iris'].data])
    patch = raw.reshape(2, 117, 31, 4).transpose(0, 2, 1, 3)
    # Convert the original colors the same way as the sRGB vertex tints.
    patch[..., :3] = np.maximum(0., patch[..., :3])**(1/2.2)
    patch[..., 3] = 1.
    patch = np.pad(patch, ((0,0), (16,17), (5,6), (0,0)), mode="edge")
    save_rgba(output, np.uint8(np.clip(patch.reshape(128, 128, 4)*255.+.5, 0, 255)))


def sample_eyes(obj):
    """Retain the iris colors and outline by sampling the original patch grid."""
    import bpy
    data = obj.data
    # Keep both catchlights at (75, 7) and (70, 10), plus the lid margins.
    rows = np.array([0, 3, 7, 10, 14, 18, 22, 26, 30])
    columns = np.union1d(np.arange(0, 117, 3), [70, 116])
    ids = np.arange(len(data.vertices)).reshape(2, 117, 31)
    ids = ids[:, columns][:, :, rows]
    index = np.arange(ids.size).reshape(ids.shape)
    faces = [(int(i), int(i+1), int(i+1+len(rows)), int(i+len(rows)))
             for i in index[:, :-1, :-1].ravel()]
    eye = bpy.data.meshes.new('Iris patches')
    eye.from_pydata([data.vertices[i].co[:] for i in ids.ravel()], [], faces)
    eye.materials.append(obj.active_material)
    eye.polygons.foreach_set('use_smooth', np.ones(len(faces), dtype=bool))
    colors = np.array([data.attributes['Iris'].data[i].color[:] for i in ids.ravel()])
    attr = eye.attributes.new('Iris', 'FLOAT_COLOR', 'POINT')
    attr.data.foreach_set('color', colors.astype('f').ravel())
    # The patch grid follows both sculpted lid margins. Parameterize it
    # from brow to cheek so closing an eye preserves its asymmetric outline.
    lids = np.stack(((ids//31 % 117)/116, (ids % 31)/30), axis=-1)
    eye.uv_layers.new().data.foreach_set(
        'uv', lids.reshape(-1, 2)[np.asarray(faces)].astype('f').ravel())
    obj.modifiers.clear()
    obj.data = eye
    eye.update()


def contact_shading(vertices, normals, indices, kinds, colors):
    """Short-range occlusion inside folds, at the collar and beneath raised trim."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from math import pi, sin, cos, sqrt
    tree = BVHTree.FromPolygons(vertices, np.asarray(indices).reshape(-1, 3).tolist(),
                                all_triangles=True)
    # A cosine-weighted golden-angle disk avoids random changes on re-export.
    rays = []
    for i in range(32):
        h = (i+.5)/32
        a = i*pi*(3-sqrt(5))
        rays.append(Vector((sqrt(h)*cos(a), sqrt(h)*sin(a), sqrt(1.-h))))
    axis = Vector((0, 0, 1))
    for j, (position, normal) in enumerate(zip(vertices, normals)):
        k = kinds[j][0]
        if k == 102:
            continue
        radius = .019 if k == 10 else .042
        n = Vector(normal)
        start = Vector(position) + n*.0014
        rotation = axis.rotation_difference(n)
        occlusion = 0.
        for ray in rays:
            distance = tree.ray_cast(start, rotation @ ray, radius)[3]
            if distance is not None:
                occlusion += (1.-distance/radius)**2
        strength = .28 if k == 10 else .72
        color = colors[j]
        colors[j] = (*color[:3], color[3]*(1.-strength*occlusion/len(rays)))
