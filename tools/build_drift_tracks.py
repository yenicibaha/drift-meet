#!/usr/bin/env python3
"""build_drift_tracks.py: 2 dedicated wide Japanese-style Drift Park .rbxmx tracks with solid road + real continuous side barriers."""

import math, os, uuid

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "PremadeMaps")

def ref():
    return "RBX" + uuid.uuid4().hex[:16].upper()

def cf_xml(pos, fwd):
    # Right-handed frame: right = fwd x up, up = (0,1,0), back = -fwd
    fx, fy, fz = fwd
    fl = math.sqrt(fx*fx + fy*fy + fz*fz) or 1.0
    fx, fy, fz = fx/fl, fy/fl, fz/fl
    ux, uy, uz = 0.0, 1.0, 0.0
    rx = fy*uz - fz*uy
    ry = fz*ux - fx*uz
    rz = fx*uy - fy*ux
    rl = math.sqrt(rx*rx + ry*ry + rz*rz) or 1.0
    rx, ry, rz = rx/rl, ry/rl, rz/rl
    # Recompute exact orthonormal up = right x fwd
    ux = ry*fz - rz*fy
    uy = rz*fx - rx*fz
    uz = rx*fy - ry*fx
    bx, by, bz = -fx, -fy, -fz
    px, py, pz = pos
    return (
        f'<CoordinateFrame name="CFrame">'
        f'<X>{px:.3f}</X><Y>{py:.3f}</Y><Z>{pz:.3f}</Z>'
        f'<R00>{rx:.6f}</R00><R01>{ux:.6f}</R01><R02>{bx:.6f}</R02>'
        f'<R10>{ry:.6f}</R10><R11>{uy:.6f}</R11><R12>{by:.6f}</R12>'
        f'<R20>{rz:.6f}</R20><R21>{uz:.6f}</R21><R22>{bz:.6f}</R22>'
        f'</CoordinateFrame>'
    )

def color_uint(r, g, b):
    return (255 << 24) | (int(r) << 16) | (int(g) << 8) | int(b)

def part_xml(name, size, pos, fwd, rgb, material=1376, can_collide=True, refl=0.0):
    sx, sy, sz = size
    cc = "true" if can_collide else "false"
    return (
        f'<Item class="Part" referent="{ref()}">'
        f'<Properties>'
        f'<string name="Name">{name}</string>'
        f'<bool name="Anchored">true</bool>'
        f'<bool name="CanCollide">{cc}</bool>'
        f'<bool name="CastShadow">false</bool>'
        f'<Color3uint8 name="Color3uint8">{color_uint(*rgb)}</Color3uint8>'
        f'<token name="Material">{material}</token>'
        f'<float name="Reflectance">{refl:.3f}</float>'
        f'<Vector3 name="size"><X>{sx:.3f}</X><Y>{sy:.3f}</Y><Z>{sz:.3f}</Z></Vector3>'
        f'{cf_xml(pos, fwd)}'
        f'<token name="TopSurface">0</token><token name="BottomSurface">0</token>'
        f'</Properties></Item>\n'
    )

def catmull_rom(p0, p1, p2, p3, t):
    t2 = t * t
    t3 = t2 * t
    out = []
    for i in range(3):
        v = 0.5 * (
            (2.0 * p1[i])
            + (-p0[i] + p2[i]) * t
            + (2.0 * p0[i] - 5.0 * p1[i] + 4.0 * p2[i] - p3[i]) * t2
            + (-p0[i] + 3.0 * p1[i] - 3.0 * p2[i] + p3[i]) * t3
        )
        out.append(v)
    return tuple(out)

def sample_loop(ctrl, subdiv=10):
    n = len(ctrl)
    pts = []
    for i in range(n):
        p0 = ctrl[(i - 1) % n]
        p1 = ctrl[i]
        p2 = ctrl[(i + 1) % n]
        p3 = ctrl[(i + 2) % n]
        for s in range(subdiv):
            pts.append(catmull_rom(p0, p1, p2, p3, s / subdiv))
    return pts

def build_track(model_name, ctrl_pts, width, asphalt_rgb, barrier_rgb, curb_rgb, ground_rgb, out_path):
    pts = sample_loop(ctrl_pts, subdiv=10)
    n = len(pts)
    chunks = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">\n',
        f'<Item class="Model" referent="{ref()}"><Properties><string name="Name">{model_name}</string></Properties>\n',
    ]
    # Wide flat apron floor below track so cars never fall to void
    xs = [p[0] for p in pts]; zs = [p[2] for p in pts]; ys = [p[1] for p in pts]
    cx = (min(xs) + max(xs)) * 0.5
    cz = (min(zs) + max(zs)) * 0.5
    ground_y = min(ys) - 3.5
    chunks.append(part_xml("DriftGroundApron", (max(xs) - min(xs) + 500, 4.0, max(zs) - min(zs) + 500), (cx, ground_y, cz), (0, 0, -1), ground_rgb, material=1280, can_collide=True))

    hw = width * 0.5
    for i in range(n):
        p0 = pts[i]
        p1 = pts[(i + 1) % n]
        dx = p1[0] - p0[0]; dy = p1[1] - p0[1]; dz = p1[2] - p0[2]
        seg_len = math.sqrt(dx*dx + dy*dy + dz*dz)
        if seg_len < 0.5:
            continue
        fwd = (dx/seg_len, dy/seg_len, dz/seg_len)
        # horizontal right
        fx, _, fz = fwd
        hl = math.hypot(fx, fz) or 1.0
        rx, rz = -fz/hl, fx/hl
        mid = ((p0[0]+p1[0])*0.5, (p0[1]+p1[1])*0.5, (p0[2]+p1[2])*0.5)

        # Asphalt slab (thick enough to prevent clipping & guarantee smooth Raycast!)
        chunks.append(part_xml("DriftAsphaltRoad", (width, 2.0, seg_len + 4.5), (mid[0], mid[1] - 1.0, mid[2]), fwd, asphalt_rgb, material=1376, can_collide=True, refl=0.04))

        # Alternate red/white Apex drift curbs & continuous left/right solid barriers (for neon strip attachment!)
        c_col = curb_rgb if (i % 2 == 0) else (235, 240, 248)
        for side in (-1, 1):
            # Curb strip flush on road edge
            cx_o = mid[0] + rx * side * (hw - 1.4)
            cz_o = mid[2] + rz * side * (hw - 1.4)
            chunks.append(part_xml("DriftCurb", (2.6, 0.35, seg_len + 2.5), (cx_o, mid[1] + 0.10, cz_o), fwd, c_col, material=816, can_collide=False))

            # Solid outer barrier wall (height 4.2 studs, flush edge for barrier neon mounting!)
            bx_o = mid[0] + rx * side * (hw + 1.2)
            bz_o = mid[2] + rz * side * (hw + 1.2)
            b_col = barrier_rgb if (i % 3 != 0) else (54, 60, 74)
            chunks.append(part_xml("DriftBarrierWall", (2.4, 4.6, seg_len + 5.0), (bx_o, mid[1] + 2.2, bz_o), fwd, b_col, material=816, can_collide=True))

    chunks.append('</Item></roblox>\n')
    with open(out_path, "w", encoding="utf-8") as f:
        f.writelines(chunks)
    p0, p1 = pts[0], pts[1]
    dx, dz = p1[0] - p0[0], p1[2] - p0[2]
    ml = math.hypot(dx, dz) or 1.0
    print(f"BUILT {model_name}: {len(pts)} segs, size={os.path.getsize(out_path)/1024:.1f} KB, spawn=({p0[0]:.1f},{p0[1]+1.6:.1f},{p0[2]:.1f}), dir=({dx/ml:.3f},0,{dz/ml:.3f})")

def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    # 9. Ebisu Minami Drift Park (Genis 86-stud supurme virajlar, tam bariyerli Formula Drift pisti!)
    ebisu_pts = [
        (0.0, 2.0, -420.0),
        (260.0, 2.0, -420.0),
        (520.0, 2.0, -340.0),
        (600.0, 2.0, -80.0),
        (460.0, 2.0, 140.0),
        (180.0, 2.0, 100.0),
        (-20.0, 2.0, 240.0),
        (160.0, 2.0, 440.0),
        (40.0, 2.0, 620.0),
        (-280.0, 2.0, 560.0),
        (-480.0, 2.0, 320.0),
        (-560.0, 2.0, -40.0),
        (-440.0, 2.0, -320.0),
        (-240.0, 2.0, -420.0),
    ]
    build_track(
        "EbisuDriftArena",
        ebisu_pts,
        width=84.0,
        asphalt_rgb=(26, 28, 36),
        barrier_rgb=(36, 40, 52),
        curb_rgb=(232, 42, 74),
        ground_rgb=(20, 26, 24),
        out_path=os.path.join(OUT_DIR, "EbisuDriftArena.rbxmx"),
    )

    # 10. Midnight Touge Drift Pass (76-stud genis dag gecidi switchbackleri, tam bariyerli!)
    touge_pts = [
        (0.0, 20.0, -520.0),
        (340.0, 20.0, -500.0),
        (580.0, 26.0, -310.0),
        (470.0, 34.0, -80.0),
        (180.0, 38.0, -10.0),
        (320.0, 44.0, 240.0),
        (600.0, 46.0, 380.0),
        (520.0, 38.0, 640.0),
        (160.0, 30.0, 690.0),
        (-160.0, 24.0, 510.0),
        (-460.0, 22.0, 600.0),
        (-640.0, 26.0, 360.0),
        (-480.0, 28.0, 80.0),
        (-220.0, 26.0, -60.0),
        (-420.0, 22.0, -320.0),
        (-280.0, 20.0, -510.0),
    ]
    build_track(
        "TougeDriftPass",
        touge_pts,
        width=76.0,
        asphalt_rgb=(24, 26, 34),
        barrier_rgb=(34, 38, 48),
        curb_rgb=(255, 164, 28),
        ground_rgb=(16, 22, 20),
        out_path=os.path.join(OUT_DIR, "TougeDriftPass.rbxmx"),
    )

if __name__ == "__main__":
    main()
