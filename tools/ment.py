"""Export the evaluated Ment-v03.blend geometry for the officer's existing pose rig.

Run in background Blender, then pack the arrays with tools/ment.gd. The source
is in a T pose. The game's bind pose has lowered arms and narrower foot spacing.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ment_v03
import greatcoat

root = Path(bpy.data.filepath).parent
out = root / ".ment-build"
out.mkdir(exist_ok=True)
graph = bpy.context.evaluated_depsgraph_get()
atlas = bpy.data.images["ment-character-sheet.png"]
v03 = 'Glove | fitted leather L' in bpy.data.objects

# Material IDs in the source file -> winter shader surface and sRGB tint.
# UVs for the portrait, embroidered crests and wool come from the blend.
surface = {
    1: (53, "554e49"), 2: (54, "61564b"), 3: (55, "403e3d"),
    4: (12, "302b29"), 5: (12, "1b1817"), 6: (56, "363331"),
    7: (7, "211f21"), 8: (57, "322f30"), 9: (11, "292728"),
    10: (6, "a92f20"), 11: (7, "c49556"), 12: (7, "edc485"),
    13: (7, "866037"), 14: (7, "c02418"), 15: (6, "382e28"),
    16: (6, "69553f"), 17: (6, "c1b6a4"), 18: (10, "ffffff"),
    19: (58, "ffffff"), 20: (9, "845e48"),
    21: (59, "ffffff"),  # Shirt and tie mapped on the greatcoat.
}
# Bone indices match the pivot order in game/officer.gd.
SPINE, HEAD, HEM = range(3)


def ramp(a, b, x):
    t = min(1., max(0., (x-a)/(b-a)))
    return t*t*(3-2*t)


def cheek_normals(mesh):
    # Closely spaced nose loops continue across the cheeks. Average their
    # shading over 6 mm without changing the silhouette or the central features.
    tree = KDTree(len(mesh.vertices))
    for v in mesh.vertices:
        tree.insert(v.co, v.index)
    tree.balance()
    result = {}
    for v in mesh.vertices:
        blend = ramp(.024, .038, abs(v.co.x))
        if not blend:
            continue
        n = Vector()
        for _, idx, distance in tree.find_range(v.co, .006):
            n += mesh.vertices[idx].normal * (1.-distance/.006)
        result[v.index] = v.normal.lerp(n.normalized(), blend).normalized()
    return result


def glove_rings(obj, mesh, transform):
    # Unbend each digit around its actual section centres in the T pose.
    # This keeps the original tapered cross sections, UVs and vertex count.
    thumb = obj.name.startswith("Glove | thumb")
    count = 10 if thumb else 9
    points = [transform @ v.co for v in mesh.vertices]
    centers = [sum(points[j:j+count], Vector())/count for j in range(0, len(points), count)]
    result = []
    for j, center in enumerate(centers):
        axis = centers[min(j+1,len(centers)-1)] - centers[max(j-1,0)]
        straight = axis.rotation_difference(Vector((1 if center.x > 0 else -1, 0, 0)))
        result.append((center, straight))
    return result


def digit(p, normal, name, side, index, rings):
    thumb = name.startswith("Glove | thumb")
    row = index // (10 if thumb else 9)
    center, straight = rings[row]
    radius = straight @ (p-center)
    n = straight @ normal
    base = 13 if side < 0 else 19
    if thumb:
        depth = (.0, .018, .034, .050, .071, .087, .095)[row]
        tip = ramp(.035, .065, depth)
        weights = [(base+4, 1-tip), (base+5, tip)]
        x, y, z = -.010, .022-depth, -.025
        scale = .69
    else:
        depth = (abs(center.x)-.800)*.91
        middle = ramp(.025, .053, depth)
        tip = ramp(.058, .082, depth)
        weights = [(base+1, 1-middle), (base+2, middle-tip), (base+3, tip)]
        x, y, z = .0, -.026-depth, (center.y-.004)*.754
        scale = .714
    pos = (side*(.257+x+radius.z*scale), .818+y, .011+z+radius.y*scale)
    return pos, (side*n.z, side*n.x, n.y), weights


def bind(p, normal, part, name, side, index, rings):
    # Blender faces -Y, Godot faces -Z. Work in metres.
    x, y, z = -p.x, p.z, p.y
    nx, ny, nz = -normal.x, normal.z, normal.y
    shoulder = 3 if side < 0 else 8
    hip = shoulder + 2
    if name.startswith("Glove | fitted leather"):
        base = 13 if side < 0 else 19
        weights = ment_v03.glove_weights(y*1000., rings[index].value, shoulder+1, base, ramp)
    elif part == "Gloves" or name.startswith(("Greatcoat | tailored sleeve", "Armscye", "Sleeve |", "Cuff |", "Turned cuff")):
        # Project the straight sleeve axis onto the two original arm segments.
        # The palm centre must coincide with the reach() IK target.
        u = abs(x)/.004
        v = (y - (.004*(367 - .105*(u-60)))) * .96
        if v03:
            v = (y-(1.406+.00040*(175-u))) * .96
        upper = (u-56)/60
        lower = (u-116)/77
        bend = ramp(102, 130, u)
        if lower < 0:
            along, height, depth = .219+.062*upper, 1.471-.308*upper, .017*upper
        else:
            along, height, depth = .281-.024*lower, 1.163-.345*lower, .017-.006*lower
        # Round the shoulder into the coat under the rigid rank board.
        cap = ramp(45, 67, u)
        if u < 67:
            along -= .027*(1-cap)
            height -= .014*(1-cap)
            v *= .49+.51*cap
            z *= .49+.51*cap
        # The glove lies beside the thigh, with the thumb toward the front.
        x = side*(along+v)
        y = height+v*(.20-.27*bend)
        z = z-.004+depth
        nx, ny = side*ny, -side*nx
        anchor = .85*(1-cap)
        weights = [(SPINE, anchor), (shoulder, 1-bend-anchor), (shoulder+1, bend)]
        if part == "Gloves":
            if rings:
                (x,y,z), (nx,ny,nz), weights = digit(p, normal, name, side, index, rings)
            else:
                # Match the wrist to the cuff, then narrow the palm toward
                # the knuckles. Only the wrist blends with the forearm.
                wrist = ramp(174, 184, u)
                palm = 13 if side < 0 else 19
                center = (1.406+.0004*(175-u)) if v03 else .004*(354.7-.115*(u-193))
                x += (side*(.257+(p.z-center)*.593)-x)*wrist
                y += (.818+(193-u)*.00365-y)*wrist
                z += (.011+(p.y-.004)*.754-z)*wrist
                weights = [(shoulder+1, 1-wrist), (palm, wrist)]
    elif part == "Trousers and boots":
        # Match the existing foot spacing, heel/toe roll and stride reach.
        x += side*(.109 - (.176-.071*ramp(.28,.92,y)))
        y = y*.94+.005
        z -= .014
        foot = 1-ramp(.095,.175,y)
        thigh = ramp(.39,.60,y)
        weights = [(hip, thigh), (hip+1, 1-foot-thigh), (hip+2, foot)]
    elif part in ("Head", "Service cap"):
        # A rigid translation preserves the sculpt from brow through chin.
        # Only the throat and the lower ends of the ear flaps join the coat.
        y -= .093
        neck = ramp(1.464,1.516,y) if v03 else ramp(1.478,1.533,y)
        z -= .029*neck
        if name.startswith(("Face |", "Head |")) or part == "Service cap":
            assert neck == 1., "The neck blend must end below the jaw"
        # Seat both badges and their relief against the felt in profile.
        if not v03 and name.startswith(("Cap | sunburst","Cap | gilt rays","Enamel | crown")):
            z += .003 + .11*(p.z-1.891)
        if not v03 and name.startswith(("Cap | wreath","Enamel | badge")):
            z += .003
        weights = [(SPINE, 1-neck), (HEAD, neck)]
    else:
        y *= .958
        z -= .026*ramp(1.28,1.54,y)
        if name.startswith(("Rank |", "Epaulette |", "Shoulder board")):
            y += .002
        if not v03 and name.startswith("Collar | underfold"):
            tuck = ramp(1.47,1.56,y)
            y -= .031*tuck
            z += .042*tuck*ramp(.068,.135,abs(x))-.006
        hem = 1-ramp(.88,1.15,y)
        if v03 and name.startswith(("Collar | underfold", "Collar | inner roll")):
            # Keep the backing tucked inside the lowered shearling roll.
            tuck = ramp(1.37, 1.49, y)
            if name.startswith("Collar | underfold"):
                y -= .024*tuck
                z += .016*tuck
                x *= .96
            else:
                y -= .016*tuck
                z += .006*tuck
        if name.startswith("Collar | curly"):
            # Lower the front roll so head turns clear the chin.
            if v03:
                # Account for the depth of the omitted wool pile.
                x += nx*.004
                y += ny*.004
                z += nz*.004
            front = ramp(.01,.14,-z)
            y -= .022+.006*front
            z += .006*front
            turn = front*.46*ramp(1.44,1.55,y)
            return (x,y,z), (nx,ny,nz), ((SPINE,HEAD,0,0), (1-turn,turn,0.,0.))
        # Allow the forward leg to carry its half of the coat in a long stride.
        follow = .49*(1-ramp(.53,.921,y))
        right = ramp(-.097,.097,x)
        weights = [(SPINE,1-hem), (HEM,hem-follow),
                   (5,follow*(1-right)), (10,follow*right)]
    weights += [(0,0.)]*(4-len(weights))
    return (x,y,z), (nx,ny,nz), tuple(zip(*weights))


vertices, normals, colors, uv, kinds, bones, weights, indices = ([] for _ in range(8))
if v03:
    ment_v03.bake_eyes(bpy.context.scene.objects["Eyes | inset glints"], out / "eyes.png")
    greatcoat.relax_sleeves(bpy.context.scene, graph)
    greatcoat.bake(bpy.context.scene, graph, out / "coat.png")
    greatcoat.bake_collar(bpy.context.scene, graph, out / "collar.png")
    objects = ment_v03.prepare(bpy.context.scene, graph)
else:
    # The original Ment.blend has flat decals and separate fingers.
    for badge in ("Cap | sunburst","Cap | wreath and cockade"):
        decal = bpy.data.objects[badge]
        for poly in decal.data.polygons:
            poly.use_smooth = False
        backing = decal.modifiers.new("Badge backing", "SOLIDIFY")
        backing.thickness = .006
        backing.offset = -1
    graph.update()
    objects = sorted((o for o in bpy.context.scene.objects if o.type == "MESH" and o.get("ment")),
                     key=lambda o: o.name)

for obj in objects:
    part = obj.users_collection[0].name.split(" • ")[-1]
    evaluated = obj.evaluated_get(graph)
    mesh = evaluated.data  # Includes the current nose and lips shape key.
    transform = evaluated.matrix_world
    nmat = transform.to_3x3().inverted().transposed()
    side = -1 if transform.translation.x > 0 else 1
    if v03:
        # New objects may have their origin on the coat centreline.
        side = -1 if (transform @ mesh.vertices[0].co).x > 0 else 1
    panel = None
    if v03 and obj.name in greatcoat.PANELS:
        panel = greatcoat.PANELS.index(obj.name)
        pattern = greatcoat.project(greatcoat.world_vertices(evaluated), panel)[:, :2]
    materials = []
    for material in mesh.materials:
        if material.name[:2].isdigit():
            k, tint = surface[int(material.name[:2])]
        else:
            k, tint = ment_v03.MATERIALS[material.name]
        if obj.name == 'Collar | curly black shearling':
            k = 138
        if obj.name == 'Cap | laid gold cord':
            k = 103
        materials.append((k, tuple(c/255 for c in bytes.fromhex(tint))))
    layer = mesh.uv_layers.active.data if mesh.uv_layers.active else None
    face = obj.name.startswith("Face |")
    if face:
        profile = mesh.uv_layers["Profile"].data
        cheek = mesh.attributes["Cheek blend"].data
        nostril = mesh.attributes["Nostril shadow"].data if v03 else None
    iris = mesh.attributes["Iris"].data if obj.name.startswith("Eyes |") else None
    folds = mesh.attributes.get("Fold shade")
    corners = mesh.corner_normals
    smooth = cheek_normals(mesh) if face and not v03 else {}
    rings = None
    if obj.name.startswith("Glove | fitted leather"):
        rings = mesh.attributes["Opposition"].data
    elif part == 'Gloves' and obj.name.startswith(('Index','Middle','Ring','Little','Glove | thumb')):
        rings = glove_rings(obj, mesh, transform)
    cache = {}
    for tri in mesh.loop_triangles:
        # Some coplanar crest rays and bevel ends collapse to a line.
        if not tri.area:
            continue
        k, rgb = materials[tri.material_index]
        if panel is not None and k == 53:
            k = 104 + panel
            wrap = np.ptp(pattern[list(tri.vertices), 0]) > .5
        # Godot uses clockwise front faces. Preserve hard edges and UV splits.
        for loop in reversed(tri.loops):
            idx = mesh.loops[loop].vertex_index
            tex = layer[loop].uv if layer is not None else Vector((0., 0.))
            if 104 <= k <= 106:
                u, v = pattern[idx]
                tex = Vector((u+1 if wrap and u < .5 else u, v))
            n = smooth.get(idx, corners[loop].vector)
            if not n.length_squared:
                n = tri.normal
            side_uv = profile[loop].uv[:] if face else None
            key = idx, n[:], tex[:], tri.material_index, side_uv
            if key not in cache:
                cache[key] = len(vertices)
                p = transform @ mesh.vertices[idx].co
                pos, normal, (ids, influence) = bind(p, nmat @ n, part, obj.name, side, idx, rings)
                vertices.append(pos)
                normals.append(Vector(normal).normalized()[:])
                if k in (10, 58, 59):
                    uv.append((tex.x, 1-tex.y))
                elif v03 and k <= 57:
                    # Cloth coordinates are in 4 mm units. Snap to 1/16 mm
                    # to suppress rounding noise from bevel interpolation.
                    uv.append((round(tex.x*64)/64, round(tex.y*64)/64))
                else:
                    uv.append(tex[:])
                if face:
                    # Store the authored profile UV and point mask in the skin
                    # color channels. Match the atlas rectangle in winter.gdshader.
                    u = (side_uv[0]*1536-1184)/128
                    v = ((1-side_uv[1])*1024-608)/288
                    assert 0 <= u <= 1 and 0 <= v <= 1, (u,v,side_uv)
                    shade = 1.-.88*nostril[idx].value if nostril is not None else 1.
                    colors.append((u, v, cheek[idx].value, shade))
                elif iris is not None:
                    # Blender's Iris attribute is linear. Winter uses sRGB tints.
                    colors.append(tuple(max(0., c)**(1/2.2) for c in iris[idx].color[:3]) + (1.,))
                elif k == 10:
                    colors.append((0., 0., 0., 1.))  # Throat uses only the front UV.
                elif folds is not None:
                    # The wool's multiply layer is in linear space in Blender.
                    colors.append((*rgb, (1.-.5*folds.data[idx].value)**(1/2.2)))
                else:
                    colors.append((*rgb, 1.))
                # Eye patches use the second slot to identify their atlas half.
                kinds.append((k, float(p.x > 0) if iris is not None else 0.))
                bones.append(ids)
                weights.append(influence)
            indices.append(cache[key])

assert 0 < len(indices)//3 < 50000, len(indices)//3
assert np.min(weights) >= 0 and np.allclose(np.sum(weights,axis=1),1)
assert np.isfinite(vertices).all() and np.allclose(np.linalg.norm(normals,axis=1),1)
if v03:
    ment_v03.contact_shading(vertices, normals, indices, kinds, colors)
    for name in ("coat.png", "eyes.png", "collar.png"):
        target = root / "game/art" / name
        pixels = (out / name).read_bytes()
        if not target.exists() or target.read_bytes() != pixels:
            target.write_bytes(pixels)
texture = root / "game/art/ment.png"
if not texture.exists() or texture.read_bytes() != atlas.packed_file.data:
    texture.write_bytes(atlas.packed_file.data)
with (out / "ment.bin").open("wb") as file:
    np.array([len(vertices),len(indices)],dtype="<i4").tofile(file)
    for arr in [vertices,normals,colors,uv,kinds,bones,weights,indices]:
        np.asarray(arr,dtype="<i4" if arr is bones or arr is indices else "<f4").tofile(file)
    file.write(Path(bpy.data.filepath).name.encode("utf-8"))
print("Ment:",len(vertices),"vertices,",len(indices)//3,"triangles")
