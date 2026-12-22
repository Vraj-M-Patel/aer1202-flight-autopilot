"""Normalize gallery PNG margins so MATLAB titles aren't flush with the crop edge."""

from pathlib import Path

from PIL import Image

FIG_DIR = Path(__file__).resolve().parents[1] / "public" / "figures"
FILES = (
    "mission-ground-track.png",
    "altitude-tracking.png",
    "cross-track-bank.png",
)
Q3_FILES = (
    "b777-lateral.png",
    "b777-ftc.png",
)
PAD = {"top": 180, "right": 48, "bottom": 48, "left": 48}
# Match the padded Q2 single-panel figures: title inset and title-to-axes gap.
Q2_TOP_FRAC = ((180 / 2646) + (180 / 2552)) / 2
Q2_GAP_FRAC = ((251 / 2646) + (219 / 2552)) / 2


def _is_white(rgb: tuple[int, int, int]) -> bool:
    return sum(rgb) / 3 > 248


def _trim_white(img: Image.Image) -> Image.Image:
    px = img.load()
    w, h = img.size
    step_x = max(1, w // 100)
    step_y = max(1, h // 100)

    def row_white(y: int) -> bool:
        return all(_is_white(px[x, y]) for x in range(0, w, step_x))

    def col_white(x: int) -> bool:
        return all(_is_white(px[x, y]) for y in range(0, h, step_y))

    top = 0
    while top < h and row_white(top):
        top += 1
    bottom = 0
    while bottom < h and row_white(h - 1 - bottom):
        bottom += 1
    left = 0
    while left < w and col_white(left):
        left += 1
    right = 0
    while right < w and col_white(w - 1 - right):
        right += 1

    return img.crop((left, top, w - right, h - bottom))


def _row_ink_frac(img: Image.Image, y: int) -> float:
    px = img.load()
    w, _ = img.size
    ink = 0
    n = 0
    for x in range(0, w, 2):
        n += 1
        if not _is_white(px[x, y]):
            ink += 1
    return ink / max(n, 1)


def _title_and_plot_rows(img: Image.Image) -> tuple[int, int, int]:
    """Return title_top, title_bottom, plot_top for a MATLAB export."""
    _, h = img.size
    rows = [_row_ink_frac(img, y) for y in range(h)]
    title_top = next(i for i, v in enumerate(rows) if v > 0.002)
    y = title_top
    while y < h and rows[y] > 0.004:
        y += 1
    title_bottom = y - 1
    # Skip hairline gaps inside the title band, then take the next solid ink as the axes.
    while y < h and rows[y] <= 0.01:
        y += 1
    plot_top = y
    return title_top, title_bottom, plot_top


def match_q2_title_spacing(img: Image.Image) -> Image.Image:
    title_top, title_bottom, plot_top = _title_and_plot_rows(img)
    w, h = img.size
    gap = max(plot_top - title_bottom - 1, 0)

    # Solve for inserted top margin and title/plot gap so final fractions match Q2.
    # top' = title_top + add_top; gap' = gap + add_gap; H' = h + add_top + add_gap
    ft = Q2_TOP_FRAC
    fg = Q2_GAP_FRAC
    # (1-ft) add_top - ft add_gap = ft*h - title_top
    # -fg add_top + (1-fg) add_gap = fg*h - gap
    a11, a12 = 1 - ft, -ft
    a21, a22 = -fg, 1 - fg
    b1 = ft * h - title_top
    b2 = fg * h - gap
    det = a11 * a22 - a12 * a21
    add_top = int(round((b1 * a22 - a12 * b2) / det))
    add_gap = int(round((a11 * b2 - b1 * a21) / det))
    add_top = max(add_top, 0)
    add_gap = max(add_gap, 0)

    canvas = Image.new("RGB", (w, h + add_top + add_gap), (255, 255, 255))
    # Title block, including the original top margin.
    canvas.paste(img.crop((0, 0, w, title_bottom + 1)), (0, add_top))
    # Plot and everything below it, shifted down by both inserts.
    canvas.paste(img.crop((0, plot_top, w, h)), (0, add_top + plot_top + add_gap))
    return canvas


def main() -> None:
    for name in FILES:
        path = FIG_DIR / name
        img = Image.open(path).convert("RGB")
        cropped = _trim_white(img)
        cw, ch = cropped.size
        canvas = Image.new(
            "RGB",
            (cw + PAD["left"] + PAD["right"], ch + PAD["top"] + PAD["bottom"]),
            (255, 255, 255),
        )
        canvas.paste(cropped, (PAD["left"], PAD["top"]))
        canvas.save(path, "PNG", optimize=True)
        print(f"{name}: {img.size[0]}x{img.size[1]} -> {canvas.size[0]}x{canvas.size[1]}")

    for name in Q3_FILES:
        path = FIG_DIR / name
        img = Image.open(path).convert("RGB")
        spaced = match_q2_title_spacing(img)
        spaced.save(path, "PNG", optimize=True)
        print(f"{name}: {img.size[0]}x{img.size[1]} -> {spaced.size[0]}x{spaced.size[1]}")


if __name__ == "__main__":
    main()
