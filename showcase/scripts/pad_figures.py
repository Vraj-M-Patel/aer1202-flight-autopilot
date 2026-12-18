"""Normalize gallery PNG margins so MATLAB titles aren't flush with the crop edge."""

from pathlib import Path

from PIL import Image

FIG_DIR = Path(__file__).resolve().parents[1] / "public" / "figures"
FILES = (
    "mission-ground-track.png",
    "altitude-tracking.png",
    "cross-track-bank.png",
)
PAD = {"top": 180, "right": 48, "bottom": 48, "left": 48}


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


if __name__ == "__main__":
    main()
