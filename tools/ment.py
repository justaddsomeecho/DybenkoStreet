"""Export the evaluated Ment.blend geometry for the officer's existing pose rig.

Run in background Blender, then pack the arrays with tools/ment.gd. The source
is in a T pose. The game's bind pose has lowered arms and narrower foot spacing.
"""
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

root = Path(bpy.data.filepath).parent
out = root / ".ment-build"
out.mkdir(exist_ok=True)
graph = bpy.context.evaluated_depsgraph_get()
atlas = bpy.data.images["ment-character-sheet.png"]
(root / "game/art/ment.png").write_bytes(atlas.packed_file.data)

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
    if part == "Gloves" or name.startswith(("Greatcoat | tailored sleeve", "Armscye", "Sleeve |", "Cuff |", "Turned cuff")):
        # Project the straight sleeve axis onto the two original arm segments.
        # The palm centre must coincide with the reach() IK target.
        u = abs(x)/.004
        v = (y - (.004*(367 - .105*(u-60)))) * .96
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
                center = .004*(354.7-.115*(u-193))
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
        neck = ramp(1.478,1.533,y)
        z -= .029*neck
        if name.startswith(("Face |", "Head |")) or part == "Service cap":
            assert neck == 1., "The neck blend must end below the jaw"
        # Seat both badges and their relief against the felt in profile.
        if name.startswith(("Cap | sunburst","Cap | gilt rays","Enamel | crown")):
            z += .003 + .11*(p.z-1.891)
        if name.startswith(("Cap | wreath","Enamel | badge")):
            z += .003
        weights = [(SPINE, 1-neck), (HEAD, neck)]
    else:
        y *= .958
        z -= .026*ramp(1.28,1.54,y)
        if name.startswith(("Rank |", "Epaulette |", "Shoulder board")):
            y += .002
        if name.startswith("Collar | underfold"):
            tuck = ramp(1.47,1.56,y)
            y -= .031*tuck
            z += .042*tuck*ramp(.068,.135,abs(x))-.006
        hem = 1-ramp(.88,1.15,y)
        if name.startswith("Collar | curly"):
            # Lower the front roll so head turns clear the chin.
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
# The two crest decals are single surfaces in the source. Back them in
# the export copy only so the gap to the curved cap isn't visible side-on.
for badge in ("Cap | sunburst","Cap | wreath and cockade"):
    decal = bpy.data.objects[badge]
    for poly in decal.data.polygons:
        poly.use_smooth = False
    backing = decal.modifiers.new("Badge backing", "SOLIDIFY")
    backing.thickness = .006
    backing.offset = -1
graph.update()
for obj in sorted(bpy.context.scene.objects, key=lambda o: o.name):
    if obj.type != "MESH" or not obj.get("ment"):
        continue
    part = obj.users_collection[0].name.split(" • ")[-1]
    evaluated = obj.evaluated_get(graph)
    mesh = evaluated.data  # Includes the current nose and lips shape key.
    transform = evaluated.matrix_world
    nmat = transform.to_3x3().inverted().transposed()
    side = -1 if transform.translation.x > 0 else 1
    materials = []
    for material in mesh.materials:
        k, tint = surface[int(material.name[:2])]
        materials.append((k, tuple(c/255 for c in bytes.fromhex(tint))))
    layer = mesh.uv_layers.active.data
    face = obj.name.startswith("Face |")
    if face:
        profile = mesh.uv_layers["Profile"].data
        cheek = mesh.attributes["Cheek blend"].data
    corners = mesh.corner_normals
    smooth = cheek_normals(mesh) if face else {}
    rings = None
    if part == 'Gloves' and obj.name.startswith(('Index','Middle','Ring','Little','Glove | thumb')):
        rings = glove_rings(obj, mesh, transform)
    cache = {}
    for tri in mesh.loop_triangles:
        k, rgb = materials[tri.material_index]
        # Godot uses clockwise front faces. Preserve hard edges and UV splits.
        for loop in reversed(tri.loops):
            idx = mesh.loops[loop].vertex_index
            tex = layer[loop].uv
            n = smooth.get(idx, corners[loop].vector)
            side_uv = profile[loop].uv[:] if face else None
            key = idx, n[:], tex[:], tri.material_index, side_uv
            if key not in cache:
                cache[key] = len(vertices)
                p = transform @ mesh.vertices[idx].co
                pos, normal, (ids, influence) = bind(p, nmat @ n, part, obj.name, side, idx, rings)
                vertices.append(pos)
                normals.append(normal)
                uv.append((tex.x,1-tex.y) if k in (10,58,59) else tex[:])
                if face:
                    # Store the authored profile UV and point mask in the skin
                    # color channels. Match the atlas rectangle in winter.gdshader.
                    u = (side_uv[0]*1536-1184)/128
                    v = ((1-side_uv[1])*1024-608)/288
                    assert 0 <= u <= 1 and 0 <= v <= 1, (u,v,side_uv)
                    colors.append((u, v, cheek[idx].value, 1.))
                elif k == 10:
                    colors.append((0., 0., 0., 1.))  # Throat uses only the front UV.
                else:
                    colors.append((*rgb, 1.))
                kinds.append((k,0.))
                bones.append(ids)
                weights.append(influence)
            indices.append(cache[key])

assert len(indices)//3 < 50000 and np.allclose(np.sum(weights,axis=1),1)
with (out / "ment.bin").open("wb") as file:
    np.array([len(vertices),len(indices)],dtype="<i4").tofile(file)
    for arr in [vertices,normals,colors,uv,kinds,bones,weights,indices]:
        np.asarray(arr,dtype="<i4" if arr is bones or arr is indices else "<f4").tofile(file)
print("Ment:",len(vertices),"vertices,",len(indices)//3,"triangles")
