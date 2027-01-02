from kit import *

BL, BL2 = ("paint", (.17, .31, .70)), ("paint", (.19, .34, .74))
def lighthouse(always, LX, LY, LZ):
    """The lighthouse of every night. Returns where its lamp burns."""
    LAMP = (LX, LY + 6 * 1.05 + .72, LZ)
    y = LY; top = LY + 6.42; c = (LX, LY, LZ)
    with detail(1.25): lathe(always, c, crisp([(1.50, -.9), (1.42, -.05), (1.36, .0), (1.34, .22), (.68, 6.24), (.76, 6.32), (1.05, 6.38), (1.07, 6.46), (.60, 6.47)], .02), ("tower", (LY, 1, 1)), 56, wob=.006)
    lathe(always, c, crisp([(1.04, 6.455), (1.12, 6.46), (1.12, 6.52), (.55, 6.525)], .01), "iron", 48); lathe(always, c, crisp([(.56, 6.5), (.56, 6.72), (.60, 6.73), (.60, 6.76), (.52, 6.77), (.001, 6.77)], .01), ("plaster", (1, 1, 1)), 40)
    N = 18
    with thin():
        for h in (.16, .30, .45): tube(always, [(LX + 1.06 * math.cos(a), top + .08 + h, LZ + 1.06 * math.sin(a)) for a in (k * TAU / 48 for k in range(49))], .012 if h < .4 else .016, "iron", 5, caps=False)
        for i in range(N): a = i * TAU / N; rod(always, (LX + 1.06 * math.cos(a), top + .08, LZ + 1.06 * math.sin(a)), (LX + 1.06 * math.cos(a), top + .54, LZ + 1.06 * math.sin(a)), .014, "iron", seg=6)
        for i in range(8): a = i * TAU / 8 + .2; rod(always, (LX + .54 * math.cos(a), top + .32, LZ + .54 * math.sin(a)), (LX + .54 * math.cos(a), top + 1.12, LZ + .54 * math.sin(a)), .020, "iron", seg=6)
    lathe(always, c, crisp([(.56, 7.54), (.72, 7.55), (.69, 7.64), (.40, 7.92), (.13, 8.10), (.10, 8.18), (.13, 8.25), (.08, 8.33), (.014, 8.36), (.012, 8.85), (.001, 8.86)], .012), ("dome", (.34, .07, .05)), 40); lathe(always, c, [(.001, 7.52), (.56, 7.545)], "iron", 40)
    lamp = Group("lamp", LAMP); lathe(lamp, (0, 0, 0), [(.001, -.36), (.16, -.34), (.26, -.16), (.285, 0), (.26, .16), (.16, .34), (.001, .36)], "glass", 28, thin=True)
    dz = LZ + 1.30; rbox(always, (LX + .35, LY + .74, dz - .02), (.80, 1.58, .30), ("slab", (1, .96, .9)), None, .03, .012)
    with piece(), detail(1.4):
        for k in range(4): rbox(always, (LX + .155 + k * .13, LY + .68, dz + .13), (.126, 1.32, .05), (BL[0], tuple(q * R.uniform(.88, 1.1) for q in (.11, .19, .31))), None, .007)
        for h in (.35, 1.05): rbox(always, (LX + .35, LY + h, dz + .16), (.50, .10, .03), BL2, None, .007)
        ball(always, (LX + .53, LY + .68, dz + .18), .028, "brass", sub=2)
    for i in range(3): rbox(always, (LX + .35, LY - .09 - .14 * i, dz + .27 + .13 * i), (.9 + .12 * i, .15, .42 + .26 * i), ("slab", (.9, .87, .82)), None, .02, .014)
    for h in (2.4, 4.4):
        r = mix(1.34, .68, (h - .22) / 6.02); rbox(always, (LX + .2, LY + h, LZ + r - .03), (.25, .42, .16), ("plain", (.02, .022, .03)), None, .01)
        rbox(always, (LX + .2, LY + h - .24, LZ + r + .01), (.38, .06, .20), ("slab", (1, .96, .9)), None, .012); rbox(always, (LX + .2, LY + h + .24, LZ + r - .02), (.36, .07, .18), ("plaster", (1, 1, 1)), None, .012)
    return LAMP
