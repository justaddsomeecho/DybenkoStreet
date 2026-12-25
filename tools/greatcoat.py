"""Bake the full-resolution coat into the officer's moving cloth UVs.

Run by ment.py before fitting the arms or reducing the Blender meshes.
The two sleeve panels share the lower part of the 2048 square. The channels
are tangent slopes, crease occlusion and thread contrast respectively.
"""
from pathlib import Path
import struct
import zlib

import numpy as np


PANELS = ("Double-breasted greatcoat | vented shell",
          "Greatcoat | tailored sleeve • L", "Greatcoat | tailored sleeve • R")
SIZE = 2048
BODY = 1344


def project(points, panel):
    """Cylindrical coordinates in the authored T-pose, plus depth in mm."""
    x, y, z = (np.asarray(points)*1000.).T
    if panel == 0:
        u = np.arctan2(x*.71, y)
        v = (1618.-z)/1118.
        r = np.hypot(x*.71, y)
    else:
        d = abs(x)
        dy = y-3.
        dz = z-(1406.+.10*(700.-d))
        u = np.arctan2(dy, dz)
        v = (d-172.)/546.
        r = np.hypot(dy, dz)
    return np.stack((.5+u/(2.*np.pi), v, r), axis=1)


def world_vertices(obj):
    co = np.empty((len(obj.data.vertices), 3), dtype='f')
    obj.data.vertices.foreach_get("co", co.ravel())
    matrix = np.asarray(obj.matrix_world)
    return co@matrix[:3, :3].T + matrix[:3, 3]


def project_mesh(obj, panel):
    coords = project(world_vertices(obj), panel)
    tri = np.empty((len(obj.data.loop_triangles), 3), dtype=np.int32)
    obj.data.loop_triangles.foreach_get("vertices", tri.ravel())
    triangles = coords[tri]
    # The short way around the front seam avoids sampling the entire back.
    x = triangles[:, :, 0]
    x += (np.ptp(x, axis=1) > .5)[:, None] & (x < .5)
    return triangles


def raster(triangles, width, height):
    """Orthographic z buffer in pattern space. Keep the outside of each panel."""
    field = np.zeros((height, width), np.float32)
    triangles *= (width, height, 1)
    for begin in range(0, len(triangles), 2048):
        tris = triangles[begin:begin+2048]
        start = np.ceil(tris[:, :, :2].min(axis=1)-.5).astype(int)
        end = np.floor(tris[:, :, :2].max(axis=1)-.5).astype(int)
        span = np.maximum(0, end-start+1)
        size = np.prod(span, axis=1)
        # Exclude end faces where all angles collapse to a point.
        size[span[:, 0] > width//3] = 0
        ids = np.repeat(np.arange(len(tris)), size)
        if not len(ids):
            continue
        index = np.arange(len(ids)) - (size.cumsum()-size)[ids]
        x = start[ids, 0] + index % span[ids, 0]
        y = start[ids, 1] + index // span[ids, 0]
        a, b, c = tris[ids].transpose(1, 0, 2)
        dx, dy = x+.5-a[:, 0], y+.5-a[:, 1]
        ab, ac = b-a, c-a
        det = ab[:, 0]*ac[:, 1]-ab[:, 1]*ac[:, 0]
        valid = (abs(det) > 1e-8) & (y >= 0) & (y < height)
        det[~valid] = 1.
        u = (dx*ac[:, 1]-dy*ac[:, 0])/det
        v = (dy*ab[:, 0]-dx*ab[:, 1])/det
        ok = valid & (u >= 0.) & (v >= 0.) & (u+v <= 1.)
        z = a[:, 2]+u*ab[:, 2]+v*ac[:, 2]
        np.maximum.at(field, (y[ok], x[ok] % width), z[ok])
    return field


def blur(field, radius):
    # Separable Gaussian in Fourier space, wrapping around the garment.
    h, w = field.shape
    x = np.fft.rfftfreq(w)[None, :]
    y = np.fft.fftfreq(h)[:, None]
    kernel = np.exp((-2*np.pi**2*radius**2)*(x*x+y*y)).astype('f')
    return np.fft.irfft2(np.fft.rfft2(field)*kernel, field.shape, axes=(0, 1))


def relax_sleeves(scene, graph):
    """Redistribute compressed folds for the lowered-arm pose in the game."""
    def ramp(a, b, x):
        t = np.clip((x-a)/(b-a), 0., 1.)
        return t*t*(3.-2.*t)

    for panel, side in ((1, " L"), (2, " R")):
        name = PANELS[panel]
        sleeve = scene.objects[name]
        # The source has a stack of relative shape keys. Work on its
        # combined surface before subdivision. Writing the raw control
        # points would be overridden when Blender evaluates those keys.
        if sleeve.data.shape_keys:
            shaped = np.empty((len(sleeve.data.vertices), 3), dtype='f')
            mixed = sleeve.shape_key_add(name="Game sleeve", from_mix=True)
            mixed.data.foreach_get("co", shaped.ravel())
            sleeve.shape_key_clear()
            sleeve.data.vertices.foreach_set('co', shaped.ravel())
            sleeve.data.update()
            graph.update()
        profile = project_mesh(scene.objects[name].evaluated_get(graph), panel)
        r = raster(profile, 768, 672)
        soft = blur(r, 23.)/np.maximum(.001, blur(r > 0., 23.))
        # Smooth transverse ridges where the sleeve hangs under tension.
        # Leave the cuff, epaulette line and deeper elbow folds intact.
        for part in (name, "Sleeve | bound shoulder"+side,
                     "Sleeve | inset seam"+side, "Sleeve | shoulder stitches"+side):
            obj = scene.objects[part]
            v = world_vertices(obj)*1000.
            u, t, radius = project(v*.001, panel).T
            x, y = u*r.shape[1]-.5, t*r.shape[0]-.5
            i, j = np.floor(x).astype(int), np.floor(y).astype(int)
            def lookup(field):
                z = np.zeros_like(u)
                for k in (0, 1):
                    for l in (0, 1):
                        sample = field[(j+l) % len(field), (i+k) % field.shape[1]]
                        z += sample*(1.-abs(x-i-k))*(1.-abs(y-j-l))
                return z
            d = abs(v[:,0])
            a = (u-.5)*2.*np.pi
            mask = ramp(234., 281., d)*(1.-ramp(590., 646., d))
            mask *= ramp(47.,66.,radius)
            bend = np.exp(-((d-452.)/71.)**2)
            pull = .763-.433*bend-.128*np.cos(2.*a+.018*d)
            delta = np.clip(lookup(soft)-lookup(r), -16., 16.)*pull
            # A few long diagonal tension lines fan out from the inside
            # of the elbow. Break them across the outside of the arm.
            fold = np.sin(a+.7)*19.+np.cos(2.*a)*5.+np.sign(v[:,0])*3.
            delta += 2.7*np.exp(-((d-389.-fold)/18.)**2)*np.cos(a-.21)
            delta -= 2.4*np.exp(-((d-492.+fold)/13.)**2)*np.sin(a+.97)
            # A broad tension fold over the triceps merges into an
            # asymmetric break behind the elbow as the arm straightens.
            crease = d-339.+47.*np.sin(a+.37)+11.*np.sin(2.*a+.64)
            delta += (4.25*np.exp(-((crease-21.)/25.)**2)
                      -4.1*np.exp(-(crease/12.)**2))*ramp(-.42,.78,np.cos(a-.61))
            # Slack gathers towards the underarm. Taper both ends of a
            # second crease around the back, leaving the sleeve cap clear.
            ease = d-331.-45.*np.sin(a-1.42)+8.*np.cos(3.*a-.8)
            delta += (2.9*np.exp(-((ease+19.)/21.)**2)
                      -4.7*np.exp(-(ease/11.)**2))*ramp(.3,.96,np.sin(a+.02))
            if part == name:
                attr = obj.data.attributes.get("Fold shade")
                if attr:
                    shade = np.empty(len(v), dtype='f')
                    attr.data.foreach_get("value", shade)
                    shade *= 1.-mask*pull
                    attr.data.foreach_set("value", shade)
            v[:,1] += delta*mask*np.sin(a)
            v[:,2] += delta*mask*np.cos(a)
            v[:,0] += np.sign(v[:,0])*mask*(12.*np.sin(a*2.+t*7.)+4.*np.cos(a*3.+t*4.))
            inv = np.asarray(obj.matrix_world.inverted())
            coords = v*.001@inv[:3,:3].T+inv[:3,3]
            obj.data.vertices.foreach_set('co', coords.astype('f').ravel())
            obj.data.update()
    graph.update()


def bake_panel(scene, graph, panel):
    width, height = (SIZE, BODY) if panel == 0 else (SIZE//2, SIZE-BODY)

    def depth(name):
        return raster(project_mesh(scene.objects[name].evaluated_get(graph), panel), width, height)

    r = depth(PANELS[panel])
    if panel == 0:
        binding = depth("Coat | vertical seams")
        thread = depth("Coat | hem and back stitching")
    else:
        side = " L" if panel == 1 else " R"
        binding = np.maximum(depth("Sleeve | bound shoulder"+side), depth("Sleeve | inset seam"+side))
        thread = depth("Sleeve | shoulder stitches"+side)
    present = (r > 0).astype('f')
    trim = blur((binding > 0).astype('f'), .78)
    stitch = blur((thread > 0).astype('f'), .52)
    # Compensate for small folds and the channel beside a raised seam.
    ridge = blur(trim, 2.8)
    crease = blur(trim, 6.) - ridge
    average = blur(r, 12.)/np.maximum(.001, blur(present, 12.))
    detail = blur(np.clip((r-average)*present, -3., 3.), 1.15)
    relief = detail*(1.35 if panel == 0 else .82) + 1.8*trim + .43*stitch - 2.1*ridge
    dv, du = np.gradient(relief)
    occlusion = np.clip(.94+.047*detail-.43*ridge-.38*crease, .32, 1.)
    # The underside of the collar shadows the upper back of the coat.
    if panel == 0:
        x = np.abs(np.linspace(-1., 1., width))[None, :]
        band = np.exp(-x**2/.083)*np.exp(-np.arange(height)[:, None]/111.)
        occlusion *= 1.-.52*band
    contrast = .5-.36*trim+.62*stitch
    result = np.stack((.5-.55*du, .5-.55*dv, occlusion, contrast), axis=2)
    return np.clip(result*255.+.5, 0, 255).astype('u1')


def save_rgba(path, pixels):
    """Write linear data bytes directly, bypassing display color management."""
    def chunk(code, data):
        return (struct.pack(">I", len(data)) + code + data
                + struct.pack(">I", zlib.crc32(code+data)))
    h, w = pixels.shape[:2]
    raw = b"".join(b"\0"+row.tobytes() for row in pixels)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 7)) + chunk(b"IEND", b""))
    path = Path(path)
    if not path.exists() or path.read_bytes() != png:
        path.write_bytes(png)


def bake(scene, graph, out):
    body, left, right = (bake_panel(scene, graph, panel) for panel in range(3))
    save_rgba(out, np.vstack((body, np.hstack((left, right)))))


def bake_collar(scene, graph, output):
    """Project the actual shearling splines into the collar's pattern space.

    The artist's sweep has 91 rings of 38 vertices. Unwrap around each ring
    with one continuous seam underneath. UVs follow the subsequent reduction.
    """
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    obj = scene.objects["Collar | curly black shearling"]
    data = obj.data
    rows, stride = 91, 38
    assert len(data.vertices) == rows*stride
    ids = np.array([loop.vertex_index for loop in data.loops])
    uv = np.stack(((ids//stride)/(rows-1), (ids % stride)/stride), axis=-1)
    for poly in data.polygons:
        span = slice(poly.loop_start, poly.loop_start+poly.loop_total)
        if poly.loop_total == 4 and np.ptp(uv[span, 1]) > .5:
            uv[span, 1] += uv[span, 1] < .5
    data.uv_layers.active.data.foreach_set("uv", uv.astype('f').ravel())
    data.update()
    graph.update()

    surface = obj.evaluated_get(graph)
    mesh = surface.data
    vertices = world_vertices(surface)
    triangles = mesh.loop_triangles
    cells = np.array([t.vertices[:] for t in triangles])
    corners = np.array([t.loops[:] for t in triangles])
    coords = np.array([point.uv[:] for point in mesh.uv_layers.active.data])
    tree = BVHTree.FromPolygons(vertices, cells.tolist(), all_triangles=True)

    fur = scene.objects["Collar | curled wool pile"]
    curves = fur.data
    hair = np.empty((len(curves.points), 3), dtype="f")
    radius = np.empty(len(curves.points), dtype="f")
    curves.attributes["position"].data.foreach_get("vector", hair.ravel())
    curves.attributes["radius"].data.foreach_get("value", radius)
    m = np.asarray(fur.matrix_world)
    hair = (hair@m[:3,:3].T+m[:3,3]).reshape(len(curves.curves), 10, 3)
    radius = radius.reshape(hair.shape[:2])*1000.

    # A local inverse tangent frame at each root gives a continuous curve,
    # even where a strand crosses the seam or another tuft.
    root = np.array([tree.find_nearest(Vector(p))[2] for p in hair[:,0]])
    tri = vertices[cells[root]]
    pattern = coords[corners[root]]
    edges = tri[:,1:]-tri[:,:1]
    d_uv = pattern[:,1:]-pattern[:,:1]
    sample = (hair-tri[:,:1])@np.linalg.pinv(edges)@d_uv+pattern[:,:1]
    width, height = 2048, 1024
    sample *= (width, height)
    wool = np.zeros((height, width), dtype="f")
    # Draw sub-pixel strokes, retaining lifted fibre tips above dark roots.
    for i in range(9):
        ok = np.linalg.norm(sample[:,i+1]-sample[:,i], axis=-1) < 52.
        p = sample[ok,i]
        q = sample[ok,i+1]
        steps = np.linspace(0., 1., 9)[None,:,None]
        path = p[:,None,:]+steps*(q-p)[:,None,:]-.5
        a, b = np.floor(path).astype(int).transpose(2, 0, 1)
        w = np.clip(radius[ok,i]*3.35, .29, .89)[:,None]
        for x in (-1,0,1,2):
            for y in (-1,0,1,2):
                distance = (path[:,:,0]-a-x)**2+(path[:,:,1]-b-y)**2
                val = (.28+.081*i)*np.exp(-distance/(.31+1.18*w*w))
                np.maximum.at(wool, ((b+y)%height, np.clip(a+x,0,width-1)), val)
    pile = blur(wool,.53)
    cover = blur(wool,4.)
    dv, du = np.gradient(pile*2.33+cover*3.1)
    channels = np.stack((.5-du, .5-dv, .41+.67*pile+.28*cover, .31+1.28*cover), axis=2)
    save_rgba(output, np.clip(channels*255.+.5, 0, 255).astype("u1"))
