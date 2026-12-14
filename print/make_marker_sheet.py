"""Make a printable A4 PDF for RL Playground (3 pages, 300 dpi).

Page 1: a ready-to-scan 5x5 layout (corners + all objects + one obstacle).
Page 2: an empty 5x5 board (corner markers only).
Page 3: cut-out pieces (objects 1-5, obstacles 20-21) sized to fit one cell.

Markers use the same dictionary as the app: ArUco DICT_4X4_50.
Usage:  python print/make_marker_sheet.py  ->  print/rl_playground_markers.pdf
"""
import os
import sys

import cv2
from PIL import Image, ImageDraw, ImageFont

DPI = 300
PAGE_MM = (210, 297)
BOARD_MM = 170          # distance between corner marker centres
GRID = 5
CELL_MM = BOARD_MM / GRID
BOARD_LEFT_MM = (PAGE_MM[0] - BOARD_MM) / 2
BOARD_TOP_MM = 40
CORNER_MARKER_MM = 20
OBJECT_MARKER_MM = 20
QUIET_MM = 3            # white space kept around each marker

DICT = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_50)

NAMES = {1: "Input", 2: "Machine A", 3: "Machine B", 4: "Storage", 5: "Output"}
CORNERS = {10: (0, 0), 11: (1, 0), 12: (1, 1), 13: (0, 1)}  # id -> (u, v)
CORNER_NAMES = {10: "top-left", 11: "top-right", 12: "bottom-right", 13: "bottom-left"}

# Ready-made layout: (row, col), 1-based. Corner cells stay empty (corner markers reach into them).
LAYOUT = {
    1: (3, 1),   # Input, left middle
    2: (1, 4),   # Machine A, far from the input
    3: (5, 2),   # Machine B
    4: (5, 4),   # Storage
    5: (3, 5),   # Output, right middle
    20: (3, 3),  # Obstacle in the centre
}


def px(mm):
    return int(round(mm / 25.4 * DPI))


def font(size_pt, bold=False):
    names = ["arialbd.ttf", "DejaVuSans-Bold.ttf"] if bold else ["arial.ttf", "DejaVuSans.ttf"]
    for n in names:
        try:
            return ImageFont.truetype(n, int(size_pt * DPI / 72))
        except OSError:
            pass
    return ImageFont.load_default()


def new_page():
    return Image.new("L", (px(PAGE_MM[0]), px(PAGE_MM[1])), 255)


def paste_marker(page, marker_id, cx_mm, cy_mm, size_mm):
    side = px(size_mm)
    img = cv2.aruco.generateImageMarker(DICT, marker_id, side, borderBits=1)
    draw = ImageDraw.Draw(page)
    q = px(size_mm / 2 + QUIET_MM)
    cx, cy = px(cx_mm), px(cy_mm)
    draw.rectangle([cx - q, cy - q, cx + q, cy + q], fill=255)  # white quiet zone over grid lines
    page.paste(Image.fromarray(img), (cx - side // 2, cy - side // 2))


def text_center(draw, x_mm, y_mm, text, f, fill=0):
    w = draw.textlength(text, font=f)
    draw.text((px(x_mm) - w / 2, px(y_mm)), text, font=f, fill=fill)


def draw_board(page, title, subtitle, layout):
    d = ImageDraw.Draw(page)
    text_center(d, PAGE_MM[0] / 2, 10, title, font(18, True))
    text_center(d, PAGE_MM[0] / 2, 20, subtitle, font(10))

    left, top = BOARD_LEFT_MM, BOARD_TOP_MM
    # grid lines (light grey, thin)
    for i in range(GRID + 1):
        x = px(left + i * CELL_MM)
        y = px(top + i * CELL_MM)
        w = 6 if i in (0, GRID) else 3
        d.line([x, px(top), x, px(top + BOARD_MM)], fill=150, width=w)
        d.line([px(left), y, px(left + BOARD_MM), y], fill=150, width=w)
    # row / column numbers
    f = font(9)
    for i in range(GRID):
        text_center(d, left + (i + 0.5) * CELL_MM, top - 15.5, f"col {i + 1}", f, fill=110)
        d.text((px(left - 13.5), px(top + (i + 0.5) * CELL_MM - 2)), f"r{i + 1}", font=f, fill=110)

    for mid, (row, col) in layout.items():
        cx = left + (col - 0.5) * CELL_MM
        cy = top + (row - 0.5) * CELL_MM - 3
        paste_marker(page, mid, cx, cy, OBJECT_MARKER_MM)
        label = NAMES.get(mid, "Obstacle")
        text_center(d, cx, cy + OBJECT_MARKER_MM / 2 + 3.2, f"{mid} {label}", font(8, True))

    for mid, (u, v) in CORNERS.items():
        paste_marker(page, mid, left + u * BOARD_MM, top + v * BOARD_MM, CORNER_MARKER_MM)

    # notes under the board
    y = top + BOARD_MM + 16
    notes = [
        "Print at 100% / Actual size (not 'Fit to page'). This line should be exactly 50 mm:",
    ]
    for n in notes:
        d.text((px(15), px(y)), n, font=font(9), fill=0)
    d.line([px(15), px(y + 7), px(65), px(y + 7)], fill=0, width=6)
    d.text((px(15), px(y + 10)),
           "In the app choose 5x5. Keep the sheet flat, evenly lit, no glare; all 4 corner markers in view.",
           font=font(9), fill=0)
    d.text((px(15), px(y + 16)),
           "Corner marker centres = board corners: 10 top-left, 11 top-right, 12 bottom-right, 13 bottom-left.",
           font=font(9), fill=0)


def cutout_page():
    page = new_page()
    d = ImageDraw.Draw(page)
    text_center(d, PAGE_MM[0] / 2, 10, "Cut-out pieces", font(18, True))
    text_center(d, PAGE_MM[0] / 2, 20,
                "Cut along the dashed squares (34 mm = one cell) and place them on the empty board.",
                font(10))
    pieces = [1, 2, 3, 4, 5, 20, 21]
    cols = 4
    gap = 8
    start_x = (PAGE_MM[0] - cols * CELL_MM - (cols - 1) * gap) / 2
    for i, mid in enumerate(pieces):
        r, c = divmod(i, cols)
        x0 = start_x + c * (CELL_MM + gap)
        y0 = 35 + r * (CELL_MM + gap + 4)
        # dashed cut line
        for k in range(0, int(CELL_MM), 3):
            for (a, b) in [((x0 + k, y0), (x0 + min(k + 1.5, CELL_MM), y0)),
                           ((x0 + k, y0 + CELL_MM), (x0 + min(k + 1.5, CELL_MM), y0 + CELL_MM)),
                           ((x0, y0 + k), (x0, y0 + min(k + 1.5, CELL_MM))),
                           ((x0 + CELL_MM, y0 + k), (x0 + CELL_MM, y0 + min(k + 1.5, CELL_MM)))]:
                d.line([px(a[0]), px(a[1]), px(b[0]), px(b[1])], fill=120, width=3)
        cx, cy = x0 + CELL_MM / 2, y0 + CELL_MM / 2 - 3
        paste_marker(page, mid, cx, cy, OBJECT_MARKER_MM)
        label = NAMES.get(mid, "Obstacle")
        text_center(d, cx, cy + OBJECT_MARKER_MM / 2 + 3.2, f"{mid} {label}", font(8, True))
    return page


def main():
    out_dir = os.path.dirname(os.path.abspath(__file__))
    p1 = new_page()
    draw_board(p1, "RL Playground - ready-to-scan layout",
               "Input r3c1 · Machine A r1c4 · Machine B r5c2 · Storage r5c4 · Output r3c5 · Obstacle r3c3",
               LAYOUT)
    p2 = new_page()
    draw_board(p2, "RL Playground - empty board",
               "Place the cut-out pieces (page 3) inside cells. Leave the 4 corner cells empty.", {})
    p3 = cutout_page()

    pdf = os.path.join(out_dir, "rl_playground_markers.pdf")
    p1.save(pdf, "PDF", resolution=DPI, save_all=True, append_images=[p2, p3])
    png = os.path.join(out_dir, "layout_preview.png")
    p1.save(png)
    print(pdf)
    print(png)
    return 0


if __name__ == "__main__":
    sys.exit(main())
