#!/usr/bin/env python3
"""Makes the animals in godot/assets/models/animals/ from simple free models (sources in assets/CREDITS.md).
  python3 tools/animals/make.py FOLDER [name ...]     (needs numpy; usage of the whole chain in tools/animals/make.sh)
FOLDER holds the .glb files. Each model is made rounder, given a skeleton whose joints are listed here, painted corner by
corner by where it is on the standing animal, and given eyes, claws, hooves and teeth. The result goes to FOLDER/out for build.gd.
Joints are in units of a hundredth of the animal's length: X left, Y up, Z ahead."""
import glob, json, os, sys
import numpy as np
from mesh import *


def bear_body():
    import bear as b
    return b.body()


def old_bear_body():
    import bear as b
    return b.body(True)


def ss(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Coat:
    """The colour, length, dark tips and bareness of every corner, painted over in layers"""
    def __init__(s, p, n):
        s.p, s.n = p, n
        s.x, s.y, s.z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        s.up = n[:, 1]
        s.inside = ss(.2, .8, -n[:, 0] * np.sign(p[:, 0]))
        s.c, s.long, s.dark, s.bare = np.zeros((len(p), 3)), np.zeros(len(p)), np.zeros(len(p)), np.zeros(len(p))

    def on(s, where, colour=None, long=None, dark=None, bare=None):
        w = np.broadcast_to(np.asarray(where, float), len(s.p))
        if colour is not None:
            s.c += (np.array(colour) - s.c) * w[:, None]
        for k, v in (("long", long), ("dark", dark), ("bare", bare)):
            if v is not None:
                a = getattr(s, k)
                a += (v - a) * w


def hoofs(c, top=3.2):
    c.on(ss(top + .5, top - .3, c.y), (.018, .015, .013), 0, 0, 1)


def nose(c, z, y=0, r=1.6):
    c.on(ss(z - .5, z + .3, c.z) * ss(y - .6, y + .4, c.y), (.012, .011, .011), 0, 0, 1)


def eye_ring(c, e, r, colour=(.012, .01, .009)):
    d = np.sqrt((c.x - e[0]) ** 2 + (c.y - e[1]) ** 2 + (c.z - e[2]) ** 2)
    c.on(ss(r * 1.9, r * 1.15, d), colour, .02, 0)
    c.on(ss(r * 3.2, r * 1.9, d), None, .06)


def bear(c):
    c.on(1, (.0062, .0056, .0056), .74, .2)
    c.on(ss(.3, .9, c.up) * ss(38, 50, c.y), (.0088, .0076, .0072), .80)
    c.on(ss(.1, -.7, c.up) * ss(16, 22, c.y) * ss(30, 20, c.z), None, 1)  # the belly
    c.on(ss(-30, -42, c.z) * ss(24, 36, c.y), None, 1)
    c.on(ss(26, 13, c.y), (.0064, .0056, .0054), .42)
    c.on(ss(8, 4, c.y), None, .14)
    c.on(ss(26, 33, c.z) * ss(30, 36, c.y), None, .34)
    c.on(ss(27, 31, c.z) * ss(37, 42, c.y) * ss(5, 8, c.x) * ss(50, 46, c.y), None, .50)  # the ruff behind the cheeks
    m = ss(38.8, 43.0, c.z - np.abs(c.y - 41) * .22)
    c.on(m, (.088, .050, .027), .075, .05)
    c.on(m * ss(.35, .9, c.up), (.060, .036, .021))
    c.on(ss(41, 45, c.z) * ss(39.2, 38.0, c.y), (.075, .050, .034), .06)
    d = np.sqrt((c.x - 3.4) ** 2 + (c.y - 46.7) ** 2 + (c.z - 38.6) ** 2)
    c.on(ss(1.7, .6, d) * .6, (.055, .034, .020))  # a pale spot over each eye
    ear = ss(49.5, 51, c.y) * ss(35, 33, c.z)
    c.on(ear, (.0066, .0058, .0056), .30)
    blaze = ss(1.5, .4, np.abs(c.y - 25.5 - c.x * c.x * .16)) * ss(6.6, 4.8, c.x) * ss(15, 18, c.z)
    c.on(blaze, (.34, .29, .22), .45, 0)  # one in four has a pale mark on its chest
    eye_ring(c, (4.75, 44.35, 40.0), .9, (.012, .0095, .008))
    c.on(ss(47.0, 47.8, c.z) * ss(39.9, 40.4, c.y), (.0060, .0055, .0055), 0, 0, 1)


def old_bear(c):
    """Grey in the muzzle, round the eyes and on the chin. The grey hairs in his coat and his scars are in the shader (`old`)"""
    bear(c)
    grey, pale = (.066, .059, .054), (.150, .137, .124)
    face = ss(29, 36, c.z) * ss(35, 38, c.y)
    c.on(face * .5, (.016, .0145, .0140))
    c.on(ss(26, 33, c.z) * ss(43, 37, c.y) * ss(30, 33, c.y) * .45, grey, .46)  # the jowls
    m = ss(38.0, 42.5, c.z - np.abs(c.y - 41) * .22)
    c.on(m, grey, .085, .05)
    c.on(m * ss(41.4, 39.4, c.y), pale, .10)
    c.on(m * ss(.45, .95, c.up) * .75, (.030, .023, .019))
    for x in (4.75,):
        d = np.sqrt((c.x - x) ** 2 + (c.y - 44.6) ** 2 + (c.z - 39.6) ** 2)
        c.on(ss(3.6, 2.0, d) * .45, grey)
    c.on(ss(49.5, 51, c.y) * ss(35, 33, c.z) * .7, (.020, .018, .017), .24)
    eye_ring(c, (4.75, 44.35, 40.0), .9, (.012, .0095, .008))
    c.on(ss(47.0, 47.8, c.z) * ss(39.9, 40.4, c.y), (.012, .0095, .0095), 0, 0, 1)


def squirrel(c):
    rust, cream = (.300, .108, .036), (.62, .53, .41)
    c.on(1, (.215, .098, .042), .30, .25)
    c.on(ss(.35, .9, c.up), rust, .32, .35)
    belly = ss(-.15, -.6, c.up) * (c.z > -18) * ss(9.5, 7, c.x) * ss(7, 10, c.y)
    c.on(ss(.1, -.15, c.up) * ss(-.5, -.2, c.up) * (c.z > -4) * ss(14, 17, c.y) * .7, (.035, .025, .02))
    c.on(belly, cream, .28, 0)
    c.on(ss(9, 6, c.y) * (c.z > -14), (.26, .11, .042), .10, 0)
    head = ss(26, 30, c.z)
    c.on(head, None, .16)
    c.on(ss(40, 46, c.z), (.25, .12, .06), .05, 0)
    c.on(head * ss(26, 23, c.y) * ss(12, 15, c.y), cream, .10, 0)
    c.on((c.y > 34.5) * ss(5, 7, c.x) * (c.z > 28), (.24, .085, .03), .12, .4)
    tail = ss(-17, -20, c.z)
    c.on(tail, (.33, .118, .036), 1, .30)
    c.on(tail * ss(3, 5.5, c.x), (.06, .035, .022), 1, .2)
    c.on(tail * ss(.2, .7, -c.n[:, 1]) * .6, (.42, .24, .12))
    eye_ring(c, (6, 30.5, 39), 1.5, (.70, .62, .50))
    nose(c, 49.2, 22)


def chipmunk(c):
    a = np.arctan2(c.x, np.maximum(c.y - 19, .01))
    dark, cream = (.022, .016, .013), (.60, .50, .36)
    c.on(1, (.300, .135, .050), .32, .15)
    body = ss(27, 23, c.z) * ss(-22, -18, c.z)
    c.on(body * ss(1.05, .85, a), (.175, .125, .082), .30, .2)
    c.on(body * ss(.13, .09, a), dark, .26)
    for lo, hi, col in ((.48, .64, dark), (.66, .86, cream), (.88, 1.04, dark)):
        c.on(body * ss(lo - .04, lo + .02, a) * ss(hi + .04, hi - .02, a), col, .26, 0)
    c.on(ss(-.2, -.6, c.up) * (c.z > -22), (.64, .56, .45), .26, 0)
    c.on(ss(8, 5, c.y) * (c.z > -22), (.32, .17, .08), .09, 0)
    head = ss(26, 30, c.z)
    c.on(head, (.27, .13, .055), .13, .1)
    line = c.y - 21.5 + (c.z - 40) * .42
    c.on(head * ss(1.0, .5, np.abs(line)) * ss(2, 4, c.x), dark, .10)
    for s in (2.4, -2.5):
        c.on(head * ss(1.35, .8, np.abs(line - s)) * ss(2, 4, c.x), cream, .10, 0)
    c.on(head * ss(15.5, 13.5, c.y), cream, .09, 0)
    tail = ss(-21, -25, c.z)
    c.on(tail, (.21, .115, .052), .85, .55)
    c.on(tail * ss(2.5, 4.5, c.x), dark, .9)
    nose(c, 49.2, 13)


def ermine(c):
    c.on(1, (.78, .755, .69), .42, 0)
    c.on(ss(-.2, -.7, c.up), (.82, .77, .62))
    c.on(ss(30, 34, c.z) * ss(30, 34, c.y), None, .20)
    c.on(ss(43, 46, c.z), None, .06)
    c.on(ss(4, 2, c.y) * (c.z > -8), None, .14)
    c.on(ss(-8, -13, c.z), None, .55)
    c.on(ss(-34, -37, c.z), (.012, .010, .010), .95, .4)
    nose(c, 49.35, 34.6)


def marmot(c):
    c.on(1, (.30, .255, .20), .70, .35)
    c.on(ss(16, -4, c.z), (.235, .150, .082), .70, .4)
    c.on(ss(.2, .9, c.up) * ss(8, 24, c.z), (.44, .41, .36), .75, .45)
    c.on(ss(-.2, -.7, c.up) * (c.z > -4), (.27, .165, .085), .5, 0)
    c.on(ss(7, 4, c.y) * (c.z > -4), (.030, .022, .018), .16, 0)
    c.on(ss(-4, -8, c.z), (.15, .092, .050), .85, .4)
    h = ss(33, 37, c.z) * ss(31, 33, c.y)
    c.on(h, (.105, .072, .050), .28, .3)
    c.on(ss(42.5, 46.5, c.z), (.30, .25, .20), .07, 0)
    c.on(h * ss(36, 33, c.y), (.30, .245, .19), .24, 0)
    eye_ring(c, (4.0, 37.6, 43), 1.3, (.05, .036, .028))
    nose(c, 49.2, 35.8)


def hare(c):
    c.on(1, (.205, .160, .112), .62, .45)
    c.on(ss(.2, .9, c.up), (.165, .120, .078), .62, .6)
    c.on(ss(-.15, -.6, c.up), (.62, .57, .49), .55, 0)
    c.on(ss(12, 7, c.y), (.34, .28, .21), .22, 0)
    c.on(ss(24, 30, c.z) * ss(14, 18, c.y), (.27, .185, .112), .5, .2)
    head = ss(32, 36, c.z) * ss(30, 32, c.y)
    c.on(head, (.215, .160, .105), .24, .3)
    c.on(head * ss(37, 34, c.y), (.60, .54, .45), .18, 0)
    c.on(ss(44, 48, c.z), None, .07)
    ear = ss(50, 55, c.y) * ss(22.5, 23.5, c.z) * ss(4, 7, c.x)
    c.on(ear, (.200, .145, .095), .08, .1)
    c.on(ear * ss(.1, .6, c.n[:, 2]), (.30, .19, .14), .03, 0)
    c.on(ear * ss(64, 68, c.y), (.012, .010, .009), .06)
    eye_ring(c, (8.5, 44.5, 37.5), 2.3, (.44, .36, .27))
    c.on(ss(49, 49.8, c.z) * ss(36, 38, c.y), (.10, .055, .045), 0, 0, 1)


def fox(c):
    rust, white = (.375, .148, .044), (.72, .67, .58)
    c.on(1, (.40, .185, .070), .62, .05)
    c.on(ss(.1, .85, c.up) * ss(36, 42, c.y), rust, .66, .28)
    c.on(ss(-.25, -.7, c.up) * ss(24, 27, c.y), (.62, .53, .42), .5, 0)
    leg = ss(26, 18, c.y) * ss(-22, -19, c.z)
    c.on(leg, (.028, .020, .017), .22, 0)
    c.on(ss(6, 3, c.y) * (c.z > -22), None, .11)
    chest = ss(20, 26, c.z) * ss(.0, .5, c.n[:, 2]) * ss(46, 40, c.y)
    c.on(chest, white, .85, 0)
    head = ss(29, 34, c.z)
    c.on(head, None, .34)
    c.on(ss(38, 43, c.z), None, .07)
    c.on(head * ss(46.5, 44, c.y + (c.z - 40) * .32), white, None, 0)
    ear = ss(52.5, 55, c.y) * ss(4, 5.2, c.x) * (c.z < 40)
    c.on(ear, (.022, .017, .015), .12, 0)
    c.on(ear * ss(.25, .7, c.n[:, 2]), (.50, .42, .33), .16)
    tail = ss(-22, -26, c.z) * ss(43, 40, c.y) + (c.z < -27)
    c.on(np.clip(tail, 0, 1), (.33, .140, .050), 1, .40)
    c.on(ss(-41, -44, c.z), white, 1, 0)
    eye_ring(c, (4.6, 48.6, 40.6), 1.1)
    nose(c, 49.1, 40.6)


def goat(c):
    c.y = np.where(c.y > 57, 57 + (c.y - 57) / .70, c.y)  # painted as it was before its neck was made shorter
    c.on(1, (.70, .655, .56), .85, 0)
    c.on(ss(.3, .9, c.up), (.73, .69, .60), .75)
    c.on(ss(-.1, -.7, c.up) * ss(28, 32, c.y), (.60, .54, .43), 1)
    c.on(ss(12, 28, c.z) * ss(62, 50, c.y) * ss(34, 40, c.y), None, 1)
    c.on(ss(34, 26, c.y), (.68, .63, .54), .72)
    c.on(ss(18, 12, c.y), None, .22)
    head = ss(28, 34, c.z) * ss(66, 70, c.y)
    c.on(head, None, .22)
    c.on(ss(40, 45, c.z), None, .07)
    c.on(head * ss(70.5, 68.5, c.y) * ss(44, 40, c.z), None, 1)
    c.on(ss(78.5, 80, c.y) * ss(6, 7.5, c.x), None, .10)
    nose(c, 48.8, 71)
    hoofs(c, 3.6)


def deer(c, neck=0.0, h=None):
    h = h or dict(head=(60, 63), z=26, chin=63.5, muzzle=43, nose=(48.8, 63.6), eye=(4.4, 68.6, 38), ear=72, belly=40, rump=-40, tail=-45)
    c.on(1, (.200, .150, .104), .42, .3)
    c.on(ss(.2, .9, c.up), (.150, .108, .072), .44, .4)
    c.on(ss(-.35, -.8, c.up) * ss(32, 35, c.y), (.52, .45, .35), .4, 0)
    leg = ss(34, 24, c.y)
    c.on(leg, (.225, .150, .088), .10, .05)
    c.on(leg * c.inside, (.38, .29, .20), .10)
    c.on(ss(h["rump"], h["rump"] - 3.5, c.z) * ss(38, 44, c.y) * ss(63, 60, c.y), (.66, .60, .50), .48, 0)
    t = ss(h["tail"], h["tail"] - 1.5, c.z)
    c.on(t, (.60, .54, .45), .5, 0)
    c.on(t * ss(48.5, 46.5, c.y), (.02, .016, .014), .5)
    head = ss(h["head"][0], h["head"][1], c.y) * ss(h["z"], h["z"] + 4, c.z)
    c.on(head, (.225, .170, .120), .14, .1)
    c.on(head * ss(.3, .9, c.up), (.075, .052, .037), .13)
    c.on(ss(h["muzzle"] - 3, h["muzzle"], c.z) * head, (.42, .36, .29), .04, 0)
    c.on(head * ss(h["chin"] + 1.2, h["chin"], c.y), (.64, .59, .50), .08, 0)
    ear = ss(h["ear"], h["ear"] + 1.5, c.y) * ss(4.5, 6.5, c.x)
    c.on(ear, (.17, .125, .085), .09, .1)
    c.on(ear * ss(.1, .6, c.n[:, 2]), (.56, .50, .42), .16, 0)
    eye_ring(c, h["eye"], 1.0)
    nose(c, *h["nose"])
    hoofs(c)


def buck(c):
    deer(c, 0, dict(head=(63, 66), z=22, chin=65.6, muzzle=38, nose=(43.5, 66), eye=(4.6, 71, 33), ear=75, belly=38, rump=-41, tail=-45))


def elk(c, cow=False):
    c.on(1, (.340, .238, .142), .45, .12)
    c.on(ss(.3, .9, c.up), (.30, .205, .120), .45, .2)
    c.on(ss(-.35, -.8, c.up) * ss(29, 33, c.y), (.10, .062, .038), .45, 0)
    c.on(ss(34, 25, c.y), (.105, .064, .040), .13, 0)
    c.on(ss(-41.5, -44.5, c.z) * ss(32, 40, c.y), (.60, .475, .31), .48, 0)
    n = ss(10, 20, c.z) * ss(33, 38, c.y)
    c.on(n, (.080, .046, .028), .62 if cow else 1, .2)
    if cow:
        c.on(n, (.115, .068, .040))
    head = ss(26, 31, c.z)
    c.on(head, (.105, .064, .041), .16, 0)
    c.on(ss(40, 44, c.z) if not cow else ss(44, 47, c.z), (.060, .040, .029), .05)
    top = 73 if cow else 67.5
    ear = ss(top, top + 1.5, c.y) * ss(4.5, 6.5, c.x)
    c.on(ear, (.13, .083, .053), .10, 0)
    c.on(ear * ss(.1, .6, c.n[:, 2]), (.46, .37, .27), .18, 0)
    eye_ring(c, (4.4, 68.6, 38) if cow else (5.4, 62, 34.5), 1.0)
    if cow:
        nose(c, 48.8, 63.6)
    else:
        nose(c, 42.8, 54)
    hoofs(c)


BROWN, BLACK, AMBER = (.030, .014, .007), (.006, .0045, .004), (.34, .17, .035)
# scale: metres in one unit. fur: the longest hair in metres. fine: strands in a metre.
# spine: hips, middle, chest, foot of the neck, (a joint in the neck,) back of the head, nose, each as (y, z)
# front and back: shoulder, elbow, wrist, paw and hip, knee, heel, paw
A = {
    "bear": dict(shape=bear_body, scale=.0172, fur=.070, fine=360, coat=bear, thick=(17, 12, 9), soft=22,
        spine=[(39, -29), (39, -11), (40, 8), (41.5, 19), (43.5, 29), (40.5, 50)],
        front=[(9.6, 34, 10.5), (11.8, 21, 7.8), (11.4, 7, 11), (11.4, 2, 15.5)], back=[(9.2, 35.5, -29), (11.6, 22, -25), (11.2, 7.5, -34), (11.4, 2, -27)],
        tail=[(42.5, -41), (37.5, -46)], ear=[(7.0, 48.6, 29.6), (8.6, 55, 29.4)], eye=(4.75, 44.35, 40.0, .92, (.050, .024, .010)), legs=(6.5, 5), rooted=1, claw=(.0045, .0038, .0034),
        mouth=dict(at=37.8, line=lambda z: 38.6 + (49.5 - z) * .07, hinge=(40.5, 33.5), fangs=.70), claws=True),
    "squirrel": dict(src="fceb31", scale=.0030, fur=.017, fine=1500, coat=squirrel, thick=(10, 8, 6), swap_eyes=1.7,
        spine=[(22, -10), (24, 6), (24, 18), (26, 27), (29, 34), (23, 49)],
        front=[(8, 21, 15), (10, 13, 14), (8.5, 4, 25), (8, 1.5, 29)], back=[(9, 22, -7), (12, 15, 3), (9, 3.5, -10), (9, 1.5, 1)],
        tail=[(14, -19), (28, -23), (42, -28), (46, -38), (33, -44), (19, -42), (5, -34)], ear=[(6, 34, 32), (8, 40, 33)], eye=(6, 30.5, 39, 1.7, BLACK), legs=(4.5, 3)),
    "chipmunk": dict(src="e5e7bc", scale=.0020, fur=.0075, fine=2100, coat=chipmunk, thick=(10, 8, 6), swap_eyes=1.8,
        spine=[(24, -14), (25, 3), (21, 15), (21, 25), (21, 32), (14, 49)],
        front=[(8, 20, 14), (9, 12, 15), (8, 4, 20), (8, 1.2, 24)], back=[(7, 23, -11), (10, 15, -3), (9, 9, -15), (9, 1.5, -5)],
        tail=[(25, -24), (32, -36), (43, -44), (54, -46), (62, -44)], ear=[(4.5, 28, 29), (6, 33, 30)], eye=(5.6, 21.5, 40, 1.8, BLACK), legs=(4, 3)),
    "ermine": dict(src="8aa30b", scale=.0034, fur=.013, fine=1500, coat=ermine, thick=(7, 6, 5),
        spine=[(12, -4), (12, 11), (16, 25), (25, 33), (36, 36.5), (35, 49)],
        front=[(5, 17, 32), (6, 10, 30), (5, 4, 32), (5, 1.2, 35)], back=[(5, 12, -4), (6, 8, 3), (5.5, 2.5, -3), (5.5, 1.2, 2)],
        tail=[(9, -10), (6, -23), (4, -36), (2.5, -49)], ear=[(5, 40, 36), (6.3, 43.5, 38)], eye=(3.2, 38.0, 43.2, 1.45, BLACK), warp=lambda p: small_ears(p, 40.2, 40, .40), legs=(3.5, 2.5)),
    "marmot": dict(src="622b94", scale=.0068, fur=.034, fine=720, coat=marmot, thick=(10, 7, 5.5),
        spine=[(13, 0), (18, 13), (23, 27), (30, 33.5), (35, 38), (36, 49)],
        front=[(6, 22, 31), (7.5, 13, 30), (6, 5, 31), (6, 1.5, 34)], back=[(6, 14, -1), (8, 10, 6), (7, 3, 0), (6.5, 1.2, 9)],
        tail=[(9, -6), (7, -19), (6, -33), (4, -48)], ear=[(5, 37.5, 36), (6.5, 42, 37)], eye=(4.0, 37.4, 42.6, 1.45, BLACK), warp=lambda p: small_ears(p, 38.6, 40, .30), legs=(4, 3)),
    "hare": dict(src="3b696e", scale=.0050, fur=.024, fine=1000, coat=hare, thick=(18, 13, 9), swap_eyes=2.4, long_ears=1.45,
        spine=[(34, -28), (36, -8), (33, 10), (37, 23), (43, 33), (39, 49)],
        front=[(11, 28, 18), (13, 14, 9), (12, 5, 14), (11, 2, 22)], back=[(14, 30, -25), (18, 19, -10), (16, 6, -31), (15, 3, -15)],
        tail=[(28, -46), (24, -50)], ear=[(7, 47, 27), (11, 62, 31), (14.5, 76, 37)], eye=(8.5, 44.5, 37.5, 2.4, (.10, .045, .014)), legs=(6, 4)),
    "fox": dict(src="55620b", scale=.0098, fur=.050, fine=560, coat=fox, thick=(10, 7.5, 6),
        spine=[(39, -17), (38, 0), (38, 15), (43, 25), (49, 33), (42, 49)],
        front=[(7, 36, 16), (8, 25, 13.5), (7.5, 6, 16), (7.5, 1.5, 19)], back=[(6.5, 37, -16), (8, 27, -9), (7.5, 12, -18), (7.5, 1.5, -13)],
        tail=[(40, -24), (29, -30), (18, -34), (10, -41), (7, -49)], ear=[(5.5, 53, 34), (7, 59.5, 35)], eye=(4.6, 48.6, 40.6, .95, AMBER), legs=(3.6, 2.6)),
    "goat": dict(src="6dbdaf", scale=.0158, fur=.085, fine=300, coat=goat, thick=(15, 9, 7), hard=(.018, .016, .015),
        spine=[(50, -33), (49, -12), (49, 8), (54, 20), (65, 27), (76, 32), (71, 49)],
        front=[(9, 47, 9), (9.5, 34, 5), (8.5, 17, 7.5), (8, 2, 10)], back=[(8, 48, -32), (10, 35, -28), (8.5, 20, -42), (8.5, 2, -39)],
        tail=[(55, -45), (56, -50)], ear=[(5, 80, 32), (10, 83, 32)], eye=(4.6, 76.5, 38, 1.15, (.24, .15, .04)), warp=lambda p: np.c_[p[:, 0] * (1 + .30 * ss(56, 62, p[:, 1]) * ss(80, 70, p[:, 1])), np.where(p[:, 1] > 57, 57 + (p[:, 1] - 57) * .70, p[:, 1]), p[:, 2]], legs=(4.5, 3)),
    "doe": dict(src="c8fe4f", scale=.0155, fur=.032, fine=430, coat=deer, thick=(14, 8, 6),
        spine=[(54, -31), (51, -10), (49, 9), (52, 22), (60, 28), (68, 32), (64, 49)],
        front=[(8, 45, 13), (9, 36, 9), (8.5, 19, 9), (8, 2, 11)], back=[(7.5, 50, -30), (9, 37, -29), (8, 25, -42), (8, 2, -35)],
        tail=[(58, -45), (46, -49)], ear=[(5, 72, 31), (12, 77.5, 31)], eye=(4.6, 68.6, 38, 1.0, BROWN), legs=(4.2, 2.8)),
    "buck": dict(src="381ebf", scale=.0172, fur=.034, fine=420, coat=buck, thick=(14, 9, 6.5), hard=(.155, .098, .056),
        spine=[(52, -32), (50, -10), (49, 7), (54, 18), (62, 24), (71, 28), (66, 44)],
        front=[(8, 46, 9), (9, 36, 4.5), (7.5, 19, 3.5), (7, 2, 6)], back=[(8, 48, -32), (9, 36, -28), (7.5, 23, -41), (7.5, 2, -35)],
        tail=[(57, -46), (44, -49)], ear=[(6, 75.5, 27), (13, 79.5, 26)], eye=(4.8, 71, 33, 1.0, BROWN), legs=(4.2, 2.8)),
    "elk": dict(src="49a1a1", scale=.0245, fur=.060, fine=290, coat=elk, thick=(15, 10, 7), hard=(.165, .105, .060),
        spine=[(48, -33), (47, -10), (46, 5), (49, 15), (56, 21), (63, 27), (55, 43)],
        front=[(9, 44, 7), (9, 32, 3), (7.5, 17, 1.5), (7, 2, 4.5)], back=[(9, 46, -33), (9, 33, -30), (7.5, 22, -42), (7.5, 2, -37)],
        tail=[(53, -46), (46, -50)], ear=[(7, 68, 26), (13, 72, 25)], eye=(5.6, 61.8, 34.5, .95, BROWN), legs=(4.4, 3)),
}
A["old_bear"] = dict(A["bear"], shape=old_bear_body, coat=old_bear, fur=.078, fine=330, blind=1, claw=(.012, .010, .008))
A["old_bear"]["mouth"] = dict(A["bear"]["mouth"], broken=-1)
A["cow"] = dict(A["doe"], scale=.0225, fur=.050, fine=300, coat=lambda c: elk(c, True))


def small_ears(p, y, z, k):
    q = p.copy()
    on = (p[:, 1] > y) & (p[:, 2] < z) & (np.abs(p[:, 0]) > 2.6)
    q[on, 1] = y + (p[on, 1] - y) * k
    return q


def out_to(v, f, at, way):
    """Where a line from inside the head comes out of the skin"""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    e, g = b - a, c - a
    h = np.cross(way, g)
    d = (e * h).sum(1)
    s = at - a
    u = (s * h).sum(1) / d
    q = np.cross(s, e)
    w = (q * way).sum(1) / d
    t = (g * q).sum(1) / d
    ok = (np.abs(d) > 1e-9) & (u >= 0) & (w >= 0) & (u + w <= 1) & (t > 0)
    return at + np.array(way) * t[ok].max() if ok.any() else None


class Body:
    """Everything that is drawn, as two pieces: 0 the coat, 1 the hard parts"""
    def __init__(s):
        s.parts = [[], []]

    def add(s, piece, v, f, n, colour, uv2, joints, held, uv=None, lie=None):
        k = len(v)
        colour = np.broadcast_to(np.asarray(colour, float), (k, 4)) if np.ndim(colour) < 2 else colour
        uv2 = np.broadcast_to(np.asarray(uv2, float), (k, 2)) if np.ndim(uv2) < 2 else uv2
        s.parts[piece].append(dict(v=v, f=f, n=n, c=colour, u2=uv2, u=np.zeros((k, 2)) if uv is None else uv, t=np.tile([0, 0, -1.], (k, 1)) if lie is None else lie, j=joints, w=held))

    def solid(s, v, f, colour, bone, rough=.4, uv=None, eye=0):
        j, w = np.zeros((len(v), 4), int), np.zeros((len(v), 4))
        j[:, 0], w[:, 0] = bone, 1
        s.add(1, v, f, normals(v, f), (*colour, 1) if np.ndim(colour) == 1 else colour, (rough, eye), j, w, uv)

    def write(s, path, bones, scale, extra):
        head = dict(extra, bones=bones, scale=scale, pieces=[])
        blob = b""
        for part in s.parts:
            if not part:
                continue
            o, fs = 0, []
            for p in part:
                fs.append(p["f"] + o)
                o += len(p["v"])
            g = {k: np.concatenate([p[k] for p in part]) for k in ("v", "n", "t", "c", "u", "u2", "j", "w")}
            f = np.concatenate(fs)[:, ::-1]  # Godot's front is the other way round
            head["pieces"].append([len(g["v"]), len(f) * 3])
            g["t"] = np.c_[g["t"], np.ones(len(g["t"]))]
            for k in ("v", "n", "t", "c", "u", "u2", "w"):
                blob += (g[k] * (scale if k == "v" else 1)).astype("<f4").tobytes()
            blob += g["j"].astype("<i4").tobytes() + f.astype("<i4").tobytes()
        j = json.dumps(head).encode()
        open(path, "wb").write(len(j).to_bytes(4, "little") + j + blob)


def skeleton(a):
    """name, parent and place of each bone, and which stretch of the body it holds"""
    sp = [np.array([0, y, z], float) for y, z in a["spine"]]
    names = ["hips", "belly", "chest", "neck", "neck2", "head"] if len(sp) == 7 else ["hips", "belly", "chest", "neck", "head"]
    body, neck, headr = a["thick"]
    legs, thin = a["legs"]
    bones, hold = [], {}

    def add(n, parent, at, to=None, r=1., side=0):
        bones.append([n, [b[0] for b in bones].index(parent) if parent else -1, [float(q) for q in at]])
        if to is not None:
            hold[n] = (at, to, r, side)
    for i, n in enumerate(names):
        r = body if i < 3 else headr if n == "head" else neck
        add(n, names[i - 1] if i else None, sp[i], sp[i + 1], r)
    if "mouth" in a:
        add("jaw", "head", [0, *a["mouth"]["hinge"]])
    last = "hips"
    t = a["tail"]
    for i, (y, z) in enumerate(t):
        n = f"tail{i + 1}"
        end = np.array([0, *t[i + 1]], float) if i + 1 < len(t) else np.array([0, y, z]) * 1.5 - np.array([0, *t[i - 1]]) * .5
        if i + 1 < len(t):
            add(n, last, [0, y, z], end, a.get("tail_thick", max(legs * .8, 3)))
            last = n
    for s, k in (("l", 1), ("r", -1)):
        e = [np.array([x * k, y, z], float) for x, y, z in a["ear"]]
        for i in range(len(e) - 1):
            add(f"ear{i + 1 if len(e) > 2 else ''}_{s}", "head" if i == 0 else f"ear1_{s}", e[i], e[i + 1], headr * .42, k)
        for which, on in (("front", "chest"), ("back", "hips")):
            q = [np.array([x * k, y, z], float) for x, y, z in a[which]]
            for i, n in enumerate(("up", "low", "foot", "paw")):
                to = q[i + 1] if i < 3 else q[3] + [0, -.5, 3]
                r = (legs * 1.5 if i == 0 else legs if i == 1 else thin)
                add(f"{which}_{n}_{s}", on if i == 0 else f"{which}_{('up', 'low', 'foot')[i - 1]}_{s}", q[i], to, r, k)
    return bones, hold


def lies(p, a, n):
    """Which way the hair lies: back along the body, down the legs, along the tail"""
    low = min(a["front"][0][1], a["back"][0][1])
    leg = ss(low * .85, low * .5, p[:, 1]) * ss(a["tail"][0][1] - 2, a["tail"][0][1] + 2, p[:, 2])
    lie = np.c_[np.sign(p[:, 0]) * .12, np.full(len(p), -.42), np.full(len(p), -1.)]
    lie = lie * (1 - leg[:, None]) + np.array([0, -1, -.15]) * leg[:, None]
    t = np.array([[0, y, z] for y, z in a["tail"]], float)
    if len(t) > 2:
        d = np.stack([np.linalg.norm(p - (t[i] + t[i + 1]) / 2, axis=1) for i in range(len(t) - 1)], 1)
        way = np.stack([(t[i + 1] - t[i]) / np.linalg.norm(t[i + 1] - t[i]) for i in range(len(t) - 1)])
        on = ss(a["back"][2][2] - 1, a["back"][2][2] - 5, p[:, 2]) if a["tail"][-1][1] > 0 and a["tail"][-1][0] < a["tail"][0][0] + 60 else 0
        on = np.asarray(on) * (d.min(1) < 14)
        out = p - t[d.argmin(1)]
        q = way[d.argmin(1)] + .35 * np.c_[np.sign(p[:, 0]) * .6, out[:, 1] * .05, out[:, 2] * .05]
        lie = lie * (1 - on[:, None]) + q * on[:, None]
    lie = lie - n * (lie * n).sum(1, keepdims=True)
    return lie / np.maximum(np.linalg.norm(lie, axis=1, keepdims=True), 1e-9)


def mouth(a, v, f, j, w, names, b):
    """Cuts the head open along the lips, lines it, and gives it teeth and a tongue"""
    m = a["mouth"]
    zc, line = m["at"], m["line"]
    v2, f2, _ = cut(v, f, v[:, 2] - zc)
    front = v2[f2][:, :, 2].min(1) >= zc - 1e-6
    v3, g, side = cut(v2, f2[front], v2[:, 1] - line(v2[:, 2]))
    f = np.concatenate([f2[~front], g])
    ahead = np.r_[np.zeros((~front).sum(), bool), np.ones(len(g), bool)]
    under = ahead & (side[f].sum(1) < 0)
    # the corners along the lips are doubled, so that the jaw can leave them
    lips = np.flatnonzero((np.abs(side) < 1e-6) & (v3[:, 2] > zc + 1e-4) & np.isin(np.arange(len(v3)), g))
    twin = np.arange(len(v3))
    twin[lips] = len(v3) + np.arange(len(lips))
    f[under] = twin[f[under]]
    v = np.concatenate([v3, v3[lips]])
    jaw = np.zeros(len(v))
    jaw[np.unique(f[under])] = 1
    soft = ss(zc - 5, zc, v[:, 2]) * ss(1.5, -1.5, v[:, 1] - line(v[:, 2])) * (v[:, 1] > line(zc) - 14)
    jaw = np.maximum(jaw * ss(zc - 1, zc + 1.5, v[:, 2]), soft * .6 * (v[:, 2] <= zc + 1))
    # the lining: in from the lips and up to the roof, or down to the floor
    order = np.argsort(np.arctan2(v3[lips, 0], v3[lips, 2] - zc))
    rim = v3[lips][order]
    rim = np.concatenate([[[rim[0, 0], line(zc), zc - .3]], rim, [[rim[-1, 0], line(zc), zc - .3]]])
    lining = []
    for up in (1, -1):
        rings = [rim]
        mid = np.array([0, 0, zc + 4.5])
        for shrink, deep in ((.86, .35), (.62, 1.0 if up > 0 else .8), (.25, 1.35 if up > 0 else 1.0)):
            r = rim.copy()
            r[:, 0] *= shrink
            r[:, 2] = mid[2] + (r[:, 2] - mid[2]) * shrink
            r[[0, -1], 2] = zc - .3
            r[:, 1] = line(r[:, 2]) + up * deep
            rings.append(r)
        k = len(rim)
        fs = []
        for i in range(3):
            for q in range(k - 1):
                p, o = i * k + q, (i + 1) * k + q
                fs += [[p, p + 1, o + 1], [p, o + 1, o]]
        fs += [[3 * k, 3 * k + q, 3 * k + q + 1] for q in range(1, k - 1)]
        vv, fs = np.concatenate(rings), np.array(fs)
        n = normals(vv, fs)
        if n[k:, 1].mean() * up > 0:
            fs, n = fs[:, ::-1], -n
        col = np.repeat([(.010, .008, .008), (.045, .012, .012), (.13, .032, .030), (.11, .026, .025)], k, 0)
        lining.append((vv, fs, col))
    head, jw = names.index("head"), names.index("jaw")
    for (vv, fs, col), bone in zip(lining, (head, jw)):
        b.solid(vv, fs, np.c_[col, np.ones(len(col))], bone, .22)
    ivory = (.62, .53, .36)
    lip = lambda z: max(np.interp(z, np.sort(rim[1:-1][rim[1:-1, 0] > 0][:, 2]), rim[1:-1][rim[1:-1, 0] > 0][:, 0][np.argsort(rim[1:-1][rim[1:-1, 0] > 0][:, 2])]), .8)
    tip = rim[:, 2].max()
    for k in (1, -1):
        for bone, up, z, long, r in ((head, -1, tip - 2.6, 2.3, .52), (jw, 1, tip - 1.9, 2.0, .47)):  # the long ones
            x, y, long = lip(z) * .74 * m.get("fangs", 1) * k, line(z) - up * .3, long * m.get("fangs", 1)
            if m.get("broken") == k and bone == head:  # and one of them is only a stump
                long *= .40
            b.solid(*horn([[x, y, z], [x * 1.04, y + up * long * .55, z + .25], [x * 1.0, y + up * long, z - .25]], [r, r * .72, .04]), ivory, bone, .25)
        for i in range(3):  # small ones ahead
            for bone, up in ((head, -1), (jw, 1)):
                x, z = (.35 + .62 * i) * k * min(1, lip(tip - .9) / 2.4), tip - 1.0 - .16 * i * i
                b.solid(*horn([[x, line(z) - up * .2, z], [x, line(z) + up * .55, z + .05]], [.28, .13], 5), ivory, bone, .25)
        for i in range(4):  # and the ones behind
            for bone, up in ((head, -1), (jw, 1)):
                z = tip - 5.0 - i * 1.55
                x = lip(z) * .78 * k
                b.solid(*horn([[x, line(z) - up * .3, z], [x, line(z) + up * .35, z], [x * .97, line(z) + up * .95, z - .1]], [.62, .55, .10], 6), ivory, bone, .3)
    vv, ff, _ = ball([0, 0, 0], 1, [0, 1, 0], 9, 14)
    vv = vv * [min(2.5, lip(tip - 5) * .5), .62, 5.4] + [0, line(tip - 6) - .35, tip - 7.2]
    b.solid(vv, ff, (.24, .070, .066), jw, .25)
    # the new corners are held like the ones round them
    old = len(j)
    near = np.array([((v[:old] - q) ** 2).sum(1).argmin() for q in v[old:]]) if len(v) > old else np.zeros(0, int)
    j, w = np.concatenate([j, j[near]]), np.concatenate([w, w[near]])
    k = np.argmin(w, 1)
    r = np.arange(len(v))
    w = w * (1 - jaw[:, None])
    j[r[jaw > 0], k[jaw > 0]] = jw
    w[r[jaw > 0], k[jaw > 0]] = jaw[jaw > 0]
    return v, f, j, w / w.sum(1, keepdims=True)


def make(name, folder):
    a = A[name]
    v, f = a["shape"]() if "shape" in a else read(glob.glob(f"{folder}/{a['src']}*.glb")[0])
    if "warp" in a and "warped" not in a:  # its proportions are changed, and its joints go with them
        w = a["warp"]
        v = w(v)
        for k in ("front", "back", "ear"):
            a[k] = [tuple(q) for q in w(np.array(a[k], float))]
        for k in ("spine", "tail"):
            a[k] = [tuple(q[1:]) for q in w(np.array([[0, *q] for q in a[k]], float))]
        e = w(np.array([a["eye"][:3]], float))[0]
        a["eye"] = (*e, *a["eye"][3:])
    all_ = pieces(v, f)
    b = Body()
    bones, hold = skeleton(a)
    names = [q[0] for q in bones]
    v, f = all_[0]
    hard = [p for p in all_[1:] if len(p[0]) > 20 and not (name == "hare")]
    if name == "hare":  # its ears are a piece of their own, and a hare's are longer
        e, g = [p for p in all_[1:] if len(p[0]) > 20][0]
        up = np.clip(e[:, 1:2] - 47, 0, None)
        e = e + up * np.array([.10, .20, .05]) * np.c_[np.sign(e[:, 0]), np.ones((len(e), 2))]
        v, f = np.concatenate([v, e]), np.concatenate([f, g + len(v)])
    if name == "cow":
        v[:, 0] *= 1.06
    if "shape" not in a:
        v, f = smooth(v, f)
    j, w = weights(v, f, hold, a.get("soft", 10))
    if "mouth" in a:
        ids = {n: i for i, n in enumerate(names)}
        j = np.array([ids[n] for n in hold])[j]
        v, f, j, w = mouth(a, v, f, j, w, names, b)
    else:
        j = np.array([names.index(n) for n in hold])[j]
    n = normals(v, f)
    c = Coat(v, n)
    a["coat"](c)
    b.add(0, v, f, n, np.c_[np.sqrt(c.c) if a.get("rooted") else c.c, np.clip(c.long, 0, 1)], np.c_[np.clip(c.dark, 0, 1), np.clip(c.bare, 0, 1)], j, w, None, lies(v, a, n))
    head = names.index("head")
    for p, g in hard:  # horns and antlers
        q, g = smooth(p, g, 2 if len(p) < 60 else 1)
        lo, hi = q[:, 1].min(), q[:, 1].max()
        t = ss(.35, 1, (q[:, 1] - lo) / (hi - lo))[:, None]
        col = np.array(a["hard"]) * (1 - t) + (np.array((.50, .42, .31)) if name != "goat" else np.array(a["hard"])) * t
        b.solid(q, g, np.c_[col, np.ones(len(q))], head, .42)
    x, y, z, r, iris = a["eye"]
    for k in (1, -1):
        at = np.array([0., y, z])
        out = out_to(v, f, at, (float(k), .0, .0))
        ox = abs(out[0]) if out is not None else x
        e = ball([k * (ox - r * .50), y, z], r, [k * .93, .10, .34])
        blind = a.get("blind") == k  # the left one has gone white
        b.solid(e[0], e[1], (.36, .40, .42) if blind else iris, head, .16 if blind else .06, e[2], 2 if blind else 1)
        if a.get("claws"):
            for which, long in (("front", 4.4), ("back", 2.7)):
                px, py, pz = a[which][3]
                bone = names.index(f"{which}_paw_{'l' if k > 0 else 'r'}")
                low = v[(np.abs(v[:, 0] * k - px) < 5) & (v[:, 1] < 4.5)]
                tip = low[np.abs(low[:, 2] - pz) < 14][:, 2].max()
                for i in range(5):
                    cx = px * k + (i - 2) * 1.55
                    back = abs(i - 2) ** 2 * .35
                    b.solid(*horn([[cx, 2.0, tip - 1.4 - back], [cx, 2.2, tip + long * .35 - back], [cx, 1.3, tip + long * .75 - back], [cx, .25, tip + long * .95 - back]], [.62, .52, .32, .05], 7), a.get("claw", (.050, .040, .032)), bone, .55)
    os.makedirs(f"{folder}/out", exist_ok=True)
    b.write(f"{folder}/out/{name}.bin", [[q, p, (np.array(at) * a["scale"]).tolist()] for q, p, at in bones], a["scale"], dict(fur=a["fur"], fine=a["fine"], kind="beast", rooted=a.get("rooted", 0), nose=[0, a["spine"][-1][0] * a["scale"], a["spine"][-1][1] * a["scale"]]))
    print(name, sum(len(p["f"]) for p in b.parts[0]), "+", sum(len(p["f"]) for p in b.parts[1]), "triangles,", len(bones), "bones")


if __name__ == "__main__":
    for q in sys.argv[2:] or list(A):
        make(q, sys.argv[1])
