"""Cuts the illustrated fox (assets/images/fox/raw/fox.png) into the transparent layers the
sign-in screens use. Run from the mobile folder:

    python3 tool/split_fox.py

Needs Pillow, numpy and scipy. All coordinates are in pixels of the 1024 x 1024 source image.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/images/fox/raw/fox.png"
OUT = ROOT / "assets/images/fox"

# The head with its ears, down to just below the chin; the card covers the bottom.
HEAD_BOX = (180, 8, 780, 560)
# The line just under the chin, as (x, y) points: everything below it (the body, the shoulders and
# the tip of the tail) is left out of the head. Between the points the line is interpolated.
CHIN_LINE = [
    (170, 438),
    (250, 490),
    (300, 515),
    (350, 530),
    (400, 538),
    (470, 541),
    (540, 539),
    (590, 534),
    (640, 522),
    (700, 500),
    (790, 436),
]
# How soft the cut along the chin is, in pixels.
CHIN_FEATHER = 1.5
# How wide the dark outline around each eye is, in pixels; it is drawn again where it went missing.
OUTLINE_WIDTH = 4
# Rough centres of the eyes; the irises are found around them.
EYES = [(373, 362), (560, 362)]
# How far past the white of the eye its outline reaches, in pixels: the left eye is drawn again from the
# right one with this much around it, and half of it fades into the fur.
EYE_RIM = 16
# Where the left foreleg meets the body: (y, x) points along its inner side.
ARM_INNER_EDGE = [(600, 360), (650, 352), (700, 345), (740, 338), (800, 332)]
ARM_TOP = 600
ARM_BOTTOM = 806
# The idle paw tip: cut from this row down, with a rounded, feathered top so it blends into the chin.
PAW_TIP_TOP = 692
# How much of the tip's height the rounded top takes, and how much of it fades out.
PAW_DOME = 0.26
PAW_FEATHER = 0.2
# Wider, so the resting paws look plump.
PAW_WIDEN = 1.15
# A soft shadow under the paw, baked into the image: blur radius, drop and strength.
PAW_SHADOW = (4.0, 4, 0.18)
# The left resting paw lies on its side under the cheek: its lower end curls toward the middle
# (a sideways "C"), then the whole paw is turned this many degrees (counter-clockwise).
PAW_CURL_BEND = 0.32
PAW_CURL_ANGLE = 30


def load():
    image = np.array(Image.open(SOURCE).convert("RGBA")).astype(np.float32)
    # clean the outline once, before any cutting or fading
    return defringe(image)


def defringe(rgba):
    """Removes light halos on soft edges: semi-transparent pixels take the colour of the
    nearest solid pixel, so no background tint is left around the outline."""
    alpha = rgba[..., 3]
    solid = alpha > 245
    if solid.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~solid, return_indices=True)
        edge = (alpha > 0) & ~solid
        rgba[edge, :3] = rgba[iy[edge], ix[edge], :3]
    rgba[alpha == 0, :3] = 0
    return rgba


def trim_bounds(rgba):
    """The smallest box around the visible pixels, as (left, top, right, bottom)."""
    ys, xs = np.nonzero(rgba[..., 3] > 0)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def cut_at_chin(head, x0, y0):
    """Makes everything under CHIN_LINE transparent, with a soft edge along the line."""
    h, w = head.shape[:2]
    xs = np.arange(w) + x0
    line = np.interp(xs, [p[0] for p in CHIN_LINE], [p[1] for p in CHIN_LINE]) - y0
    rows = np.arange(h)[:, None]
    keep = np.clip((line[None, :] - rows) / CHIN_FEATHER + 0.5, 0, 1)
    head[..., 3] *= keep


def save(rgba, name, bounds=None):
    rgba = rgba.copy()
    rgba[rgba[..., 3] == 0, :3] = 0
    left, top, right, bottom = bounds or trim_bounds(rgba)
    rgba = rgba[top:bottom, left:right]
    Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8)).save(OUT / name, optimize=True)
    print(f"{name}: {rgba.shape[1]} x {rgba.shape[0]}")
    return left, top


def luminance(rgba):
    return rgba[..., 0] * 0.299 + rgba[..., 1] * 0.587 + rgba[..., 2] * 0.114


def restore_outline(head, eye, fill, lum_before):
    """Where the iris touched the dark outline of the eye, painting the iris out also took the outline
    away; draws it again along the edge of the eye, in the colour of the outline that is left."""
    edge = eye & ~ndimage.binary_erosion(eye, iterations=OUTLINE_WIDTH)
    # the outline that is still there, just outside the white of the eye
    around = ndimage.binary_dilation(eye, iterations=OUTLINE_WIDTH) & ~eye
    still_dark = around & (lum_before < 110)
    if not still_dark.any():
        return
    outline_colour = np.median(head[still_dark][:, :3], axis=0)
    # edge pixels that were dark (the outline, merged with the iris) and have been painted over
    missing = edge & fill & (lum_before < 110)
    amount = np.clip(ndimage.gaussian_filter(missing.astype(np.float32), 0.8) * 1.6, 0, 1)
    amount[~ndimage.binary_dilation(missing, iterations=1)] = 0
    head[..., :3] = head[..., :3] * (1 - amount[..., None]) + outline_colour[None, None, :] * amount[..., None]


def clean_oval(mask):
    """The ellipse that best fits [mask] (by its moments), without the bumps along its edge."""
    core = ndimage.binary_opening(mask, iterations=4)
    ys, xs = np.nonzero(core)
    cy, cx = ys.mean(), xs.mean()
    cov = np.cov(np.stack([xs - cx, ys - cy]))
    # a filled ellipse has variance (radius^2)/4 along each axis
    values, vectors = np.linalg.eigh(cov)
    radii = 2 * np.sqrt(values)
    h, w = mask.shape
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.stack([xx - cx, yy - cy], axis=-1) @ vectors
    return (d[..., 0] / radii[0]) ** 2 + (d[..., 1] / radii[1]) ** 2 <= 1


def split_eyes(head):
    """Returns the head with the irises painted out, one pupil layer, and the eye ellipses."""
    lum = luminance(head)
    dark = (lum < 115) & (head[..., 3] > 200)
    # the dark eye outline touches the iris; eroding separates them, dilating restores the iris
    core = ndimage.binary_erosion(dark, iterations=5)
    labels, _ = ndimage.label(core)
    pupils, ellipses, whites = [], [], []
    for cx, cy in EYES:
        x, y = cx - HEAD_BOX[0], cy - HEAD_BOX[1]
        window = labels[y - 25 : y + 25, x - 25 : x + 25]
        ids, counts = np.unique(window[window > 0], return_counts=True)
        iris = labels == ids[np.argmax(counts)]
        iris = ndimage.binary_dilation(iris, iterations=6) & (dark | ndimage.binary_dilation(iris, iterations=3))
        iris = ndimage.binary_fill_holes(iris)  # keeps the catchlight inside
        # the white of the eye: light pixels next to the iris
        ring = ndimage.binary_dilation(iris, iterations=14) & ~iris
        sclera = ring & (lum > 175)
        sclera_colour = np.median(head[sclera][:, :3], axis=0)
        eye = ndimage.binary_fill_holes(iris | sclera)
        whites.append(eye)
        ys, xs = np.nonzero(eye)
        ellipses.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

        pupil = np.zeros_like(head)
        # the pupil layer is a clean oval: where the iris touched the eye's outline, the mask also took a
        # bit of the outline, which would show as a notch when the pupil moves
        oval = clean_oval(iris)
        soft = ndimage.gaussian_filter(oval.astype(np.float32), 0.8)
        pupil[..., :3] = head[..., :3]
        # where the oval reaches past the drawn iris, use the iris's own brown instead of the white or fur
        inner = ndimage.binary_erosion(iris, iterations=2)
        iris_colour = np.median(head[inner & (lum < 90)][:, :3], axis=0)
        pupil[ndimage.binary_dilation(oval, iterations=2) & ~inner, :3] = iris_colour
        pupil[..., 3] = np.clip(soft * 255, 0, 255) * (head[..., 3] / 255)
        pupils.append((pupil, iris))

        # paint the iris out with the white of the eye: the colours of its own lightest pixels, picked at
        # random and softened, so it has the same grain as the rest of the white instead of a flat tone
        # one pixel past the iris, so its soft edge does not leave a faint ring
        fill = ndimage.binary_dilation(iris, iterations=3) & eye
        bright = sclera & (lum > np.percentile(lum[sclera], 40))
        samples = head[bright][:, :3]
        rng = np.random.default_rng(len(pupils))
        texture = np.zeros_like(head[..., :3])
        texture[fill] = samples[rng.integers(0, len(samples), int(fill.sum()))]
        for c in range(3):
            texture[..., c] = ndimage.gaussian_filter(texture[..., c], 0.7)
        weight = ndimage.gaussian_filter(fill.astype(np.float32), 0.7)
        texture[fill] /= np.maximum(weight[fill], 1e-3)[:, None]
        blend = ndimage.gaussian_filter(fill.astype(np.float32), 1.0)[fill][:, None]
        head[fill, :3] = head[fill, :3] * (1 - blend) + texture[fill] * blend
        restore_outline(head, eye, fill, lum)
    mirror_eye(head, whites[1], whites[0])
    return head, pupils, ellipses


def box_of(mask):
    ys, xs = np.nonzero(mask)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def mirror_eye(head, source, target):
    """In the drawing the left iris reaches the edge of its eye, where the eye has no outline, so once the
    iris is painted out that side is left with a broken line. The left eye is drawn again as a mirror of
    the right one (white, outline and all), scaled to the left eye's size."""
    reach = ndimage.binary_dilation(source, iterations=EYE_RIM)
    rx0, ry0, rx1, ry1 = box_of(reach)
    patch = head[ry0:ry1, rx0:rx1].copy()
    # solid up to half the rim, then fading into the fur
    core = ndimage.binary_dilation(source, iterations=EYE_RIM // 2)
    patch[..., 3] = np.clip(ndimage.gaussian_filter(core.astype(np.float32), EYE_RIM / 5), 0, 1)[ry0:ry1, rx0:rx1] * 255
    patch = patch[:, ::-1]
    sx0, sy0, sx1, sy1 = box_of(source)
    tx0, ty0, tx1, ty1 = box_of(target)
    fx, fy = (tx1 - tx0) / (sx1 - sx0), (ty1 - ty0) / (sy1 - sy0)
    size = (round(patch.shape[1] * fx), round(patch.shape[0] * fy))
    scaled = np.array(Image.fromarray(np.clip(patch, 0, 255).astype(np.uint8)).resize(size, Image.LANCZOS))
    scaled = scaled.astype(np.float32)
    # after the mirror, the right eye's right edge is the patch's left side
    left = tx0 - round((rx1 - sx1) * fx)
    top = ty0 - round((sy0 - ry0) * fy)
    h, w = scaled.shape[:2]
    region = head[top : top + h, left : left + w]
    a = scaled[..., 3:4] / 255
    region[..., :3] = region[..., :3] * (1 - a) + scaled[..., :3] * a


def left_forearm(image):
    """The fox's left foreleg (on the left of the picture), cut along its inner side."""
    h, w = image.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w]
    edge_y = [p[0] for p in ARM_INNER_EDGE]
    edge_x = [p[1] for p in ARM_INNER_EDGE]
    inner = np.interp(ys, edge_y, edge_x)
    mask = (ys >= ARM_TOP) & (ys <= ARM_BOTTOM) & (xs < inner) & (xs > 200) & (image[..., 3] > 0)
    soft = ndimage.gaussian_filter(mask.astype(np.float32), 1.2)
    arm = image.copy()
    arm[..., 3] = np.minimum(image[..., 3], soft * 255)
    return arm


def fluffy_paw_tip(arm, curl=False):
    """The lower end of the foreleg as a plump paw tip: no straight cut on top, a rounded and softly
    fading top edge, a little wider, and a soft shadow underneath."""
    tip = arm[PAW_TIP_TOP : ARM_BOTTOM + 1].copy()
    ys, xs = np.nonzero(tip[..., 3] > 0)
    tip = tip[:, xs.min() : xs.max() + 1]
    h, w = tip.shape[:2]
    rows, cols = np.mgrid[0:h, 0:w].astype(np.float32)
    # a dome: the top edge is highest in the middle and curves down to the sides
    centre = (w - 1) / 2
    top = PAW_DOME * h * ((cols - centre) / (w / 2)) ** 2
    # fade in over the top part, smoothly, so it melts into the chin fur
    t = np.clip((rows - top) / (PAW_FEATHER * h), 0, 1)
    tip[..., 3] *= t * t * (3 - 2 * t)

    paw = Image.fromarray(np.clip(tip, 0, 255).astype(np.uint8))
    paw = paw.resize((round(w * PAW_WIDEN), h), Image.LANCZOS)
    if curl:
        paw = curled(paw)
    return with_shadow(paw)


def curled(paw):
    """Bends the paw into a sideways "C": the further down, the more it leans toward the middle of the
    face; then it is turned onto its side."""
    rgba = np.array(paw).astype(np.float32)
    h, w = rgba.shape[:2]
    shift = PAW_CURL_BEND * w
    out_w = w + int(np.ceil(shift))
    rows, cols = np.mgrid[0:h, 0:out_w].astype(np.float32)
    source_cols = cols - shift * (rows / (h - 1)) ** 2
    bent = np.stack(
        [ndimage.map_coordinates(rgba[..., c], [rows, source_cols], order=1, cval=0) for c in range(4)],
        axis=-1,
    )
    bent = Image.fromarray(np.clip(bent, 0, 255).astype(np.uint8))
    return bent.rotate(PAW_CURL_ANGLE, resample=Image.BICUBIC, expand=True)


def with_shadow(paw):
    """Puts the paw on a slightly larger canvas with a soft shadow underneath."""
    blur, drop, strength = PAW_SHADOW
    pad = int(blur * 3)
    canvas = Image.new("RGBA", (paw.width + 2 * pad, paw.height + pad + drop), (0, 0, 0, 0))
    alpha = np.array(paw)[..., 3].astype(np.float32)
    shadow_alpha = np.zeros((canvas.height, canvas.width), np.float32)
    shadow_alpha[drop : drop + paw.height, pad : pad + paw.width] = alpha * strength
    shadow_alpha = ndimage.gaussian_filter(shadow_alpha, blur)
    shadow = np.zeros((canvas.height, canvas.width, 4), np.uint8)
    shadow[..., 3] = np.clip(shadow_alpha, 0, 255).astype(np.uint8)
    canvas.alpha_composite(Image.fromarray(shadow))
    canvas.alpha_composite(paw, (pad, 0))
    return np.array(canvas).astype(np.float32)

def main():
    image = load()

    x0, y0, x1, y1 = HEAD_BOX
    head = image[y0:y1, x0:x1].copy()
    # the canvas keeps its earlier size and place, so the layout fractions (eyes, paws) stay the same
    bottom = trim_bounds(head)[3]
    cut_at_chin(head, x0, y0)
    left, top, right, _ = trim_bounds(head)
    bounds = (left, top, right, bottom)
    head, pupils, ellipses = split_eyes(head)
    hx, hy = save(head, "fox_head.png", bounds=bounds)

    # one pupil layer serves both eyes; it is cut from the left eye
    pupil, iris = pupils[0]
    px, py = save(pupil, "fox_pupil.png")

    arm = left_forearm(image)
    ax, ay = save(arm, "paw_cover_left.png")
    # raised: the paw points up, so the leg is turned over
    cover_left = np.array(Image.open(OUT / "paw_cover_left.png").rotate(180, resample=Image.BICUBIC))
    Image.fromarray(cover_left).save(OUT / "paw_cover_left.png", optimize=True)
    Image.fromarray(cover_left[:, ::-1]).save(OUT / "paw_cover_right.png", optimize=True)
    print("paw_cover_right.png: mirror of paw_cover_left.png")

    # the right paws hang straight down: a mirror of the plain paw tip
    straight = fluffy_paw_tip(arm)
    straight = straight[:, ::-1]
    save(straight, "paw_idle_right.png")
    save(straight, "paw_peek_right.png")
    # the left one lies on its side, curled under the cheek
    save(fluffy_paw_tip(arm, curl=True), "paw_idle_left.png")

    # fractions of the saved (trimmed) head, for the Flutter layout
    head_w, head_h = Image.open(OUT / "fox_head.png").size
    print(f"\nLayout, as fractions of fox_head.png ({head_w} x {head_h}):")
    for name, (ex0, ey0, ex1, ey1) in zip(["left eye", "right eye"], ellipses):
        cx, cy = (ex0 + ex1) / 2 - hx, (ey0 + ey1) / 2 - hy
        print(
            f"  {name}: centre ({cx / head_w:.4f}, {cy / head_h:.4f}), "
            f"size ({(ex1 - ex0) / head_w:.4f}, {(ey1 - ey0) / head_h:.4f})"
        )
    pw, ph = Image.open(OUT / "fox_pupil.png").size
    print(f"  pupil size: ({pw / head_w:.4f}, {ph / head_h:.4f})")

if __name__ == "__main__":
    main()
