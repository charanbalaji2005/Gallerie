"""Build the two README animations from the checked-in Flutter captures."""
from pathlib import Path
from functools import lru_cache

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "docs" / "media"
PREVIEWS = ROOT / "previews"
GOLD, INK, WHITE, GREY = "#F4BB4F", "#111217", "#FAF5EA", "#C2C3CA"


@lru_cache(maxsize=None)
def font(size, weight=500, family="manrope"):
    face = ImageFont.truetype(str(ROOT / "assets" / f"{family}.ttf"), size)
    face.set_variation_by_axes([weight])
    return face


def animation(name, frames, durations):
    frames[0].save(DEST / name, save_all=True, append_images=frames[1:],
                   duration=durations, loop=0, disposal=1, optimize=True)


def tour():
    slides = [
        ("Today", "A fresh pick", "Meet the artist and see the source."),
        ("Explore", "Find a favorite", "Browse by collection or search by artist."),
        ("Colors", "Choose a palette", "Match a picture to your phone’s colors."),
        ("Fit", "Frame the artwork", "Crop, rotate, or fill the edges with blur."),
        ("Adjust", "Balance the light", "Lift the shadows or soften the highlights."),
        ("Style", "Add a finish", "Choose an effect and dial in its strength."),
        ("Apply", "Set your wallpaper", "Choose the home screen, lock screen, or both."),
    ]
    frames, durations = [], []
    for i, (screen, title, detail) in enumerate(slides):
        page = Image.new("RGB", (1080, 618), INK)
        draw = ImageDraw.Draw(page)
        for radius, color in [(355, "#1B1920"), (293, "#282027"), (226, "#39272A")]:
            draw.ellipse((824-radius, 305-radius, 824+radius, 305+radius), fill=color)
        draw.text((58, 64), "Gallerie", font=font(76, 600, "sora"), fill=WHITE)
        draw.text((62, 170), "WALLPAPERS   /   ANDROID", font=font(17, 800), fill=GOLD)
        draw.text((62, 298), f"0{i+1}    {screen.upper()}", font=font(20, 800), fill=GOLD)
        draw.text((59, 336), title, font=font(40, 600, "sora"), fill=WHITE)
        draw.text((62, 406), detail, font=font(21), fill=GREY)
        draw.rounded_rectangle((687, 15, 960, 602), radius=35, fill="#090A0D",
                               outline="#756658", width=2)
        capture = {"Today": "home", "Explore": "explore"}.get(screen)
        source = DEST / f"{capture}.png" if capture else PREVIEWS / "Gallerie" / f"{screen}.png"
        with Image.open(source) as screenshot:
            page.paste(screenshot.convert("RGB").resize((258, 560), Image.Resampling.LANCZOS),
                       (695, 29))
        for n in range(len(slides)):
            x = 62 + n * 65
            draw.rounded_rectangle((x, 534, x+54, 540), radius=3,
                                   fill=GOLD if n < i else "#454349")
        # Animate only the progress bar between captures to keep the file small.
        palette = page.quantize(256, dither=Image.Dither.NONE)
        for step in range(1, 10):
            x = 62 + i * 65
            draw.rounded_rectangle((x, 534, x+6*step, 540), radius=3, fill=GOLD)
            frames.append(page.quantize(palette=palette, dither=Image.Dither.NONE))
            durations.append(220 if step < 9 else 540)
    animation("tour.gif", frames, durations)


def effects():
    renders = sorted(PREVIEWS.glob("f[0-9][0-9]-*.png"))
    assert len(renders) == 27
    frames = []
    for start in range(0, len(renders), 3):
        page = Image.new("RGB", (960, 536), INK)
        draw = ImageDraw.Draw(page)
        for col, path in enumerate(renders[start:start+3]):
            x = 18 + 314 * col
            with Image.open(path) as frame:
                page.paste(frame.convert("RGB"), (x, 16))
            draw.text((x, 484), f"{start+col:02}", font=font(21, 700), fill=GOLD)
            draw.text((x+43, 481), path.stem.split("-", 1)[1],
                      font=font(23, 600, "sora"), fill=WHITE)
        frames.append(page.quantize(256, dither=Image.Dither.NONE))
    animation("effects.gif", frames, 2700)


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    tour()
    effects()
