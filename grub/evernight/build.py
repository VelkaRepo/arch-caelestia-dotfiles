#!/usr/bin/env python3
"""Build Evernight (HSR Tactical HUD) 1366x768 GRUB theme assets and preview.png."""

from pathlib import Path
import math
import subprocess
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent
W, H = 1366, 768

FONT_REG = "/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Medium.ttf"
FONT_SB = "/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Bold.ttf"

DARK_BASE = (14, 10, 22)        # #0e0a16
CRIMSON = (255, 46, 107)        # #ff2e6b
CRIMSON_DEEP = (158, 19, 68)    # #9e1344
LILAC = (242, 182, 230)         # #f2b6e6
TEXT_ACTIVE = (255, 245, 250)   # #fff5fa
TEXT_PASSIVE = (184, 167, 196)  # #b8a7c4

MENU_GEOM = (68, 454, 460, 196, 34, 5)
PROG_GEOM = (68, 668, 460, 22)

PREVIEW_ENTRIES = [
    ("Arch Linux", "arch", True),
    ("Advanced options for Arch Linux", "gnu-linux", False),
    ("Windows Boot Manager", "windows", False),
    ("UEFI Firmware Settings", "efi", False),
    ("Restart", "restart", False),
]


def chamfer_poly(x0: int, y0: int, x1: int, y1: int, c: int) -> list[tuple[int, int]]:
    return [(x0 + c, y0), (x1, y0), (x1, y1 - c), (x1 - c, y1), (x0, y1), (x0, y0 + c)]


def build_background() -> Image.Image:
    src = Image.open(ROOT / "source.jpg").convert("RGBA")
    bg = src.resize((W, H), Image.Resampling.LANCZOS)
    bg = bg.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=3))

    # Soft edge vignette keeping center-right face & eyes bright
    vig = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vig)
    cx, cy = int(W * 0.56), int(H * 0.44)
    max_r = math.hypot(W * 0.65, H * 0.65)
    for step in range(40, 0, -1):
        frac = step / 40.0
        rx, ry = int(max_r * frac), int(max_r * frac * 0.72)
        vd.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=int(115 * (frac ** 2.2)))
    vig = vig.filter(ImageFilter.GaussianBlur(radius=45))
    edge_dark = Image.new("RGBA", (W, H), (*DARK_BASE, 0))
    edge_dark.putalpha(ImageChops.invert(vig).point(lambda p: int(p * 0.45)))
    bg = Image.alpha_composite(bg, edge_dark)

    # Frosted HUD panel (left-bottom)
    x0, y0, x1, y1 = 48, 366, 548, 724
    pw, ph, chamfer = x1 - x0, y1 - y0, 18
    crop = bg.crop((x0, y0, x1, y1)).filter(ImageFilter.GaussianBlur(radius=18))
    noise = Image.effect_noise((pw, ph), 8).convert("L")
    noise_rgba = Image.merge("RGBA", (noise, noise, noise, Image.new("L", (pw, ph), 12)))
    crop = Image.alpha_composite(crop, noise_rgba)
    frosted = Image.alpha_composite(crop, Image.new("RGBA", (pw, ph), (*DARK_BASE, 188)))

    mask = Image.new("L", (pw, ph), 0)
    ImageDraw.Draw(mask).polygon(chamfer_poly(0, 0, pw - 1, ph - 1, chamfer), fill=255)
    bg.paste(frosted, (x0, y0), mask)

    hud = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(hud)
    d.polygon(chamfer_poly(x0, y0, x1, y1, chamfer), outline=(*LILAC, 69), width=1)
    d.rectangle((x0 + 24, y0, x0 + 88, y0 + 3), fill=(*CRIMSON, 255))
    bl = 14
    d.line([(x1 - bl, y0), (x1, y0), (x1, y0 + bl)], fill=(*CRIMSON, 230), width=2)
    d.line([(x0, y1 - bl), (x0, y1), (x0 + bl, y1)], fill=(*CRIMSON, 230), width=2)
    d.line([(x0, y0 + chamfer), (x0 + chamfer, y0)], fill=(*CRIMSON, 180), width=2)

    f_tag = ImageFont.truetype(FONT_REG, 11)
    f_title = ImageFont.truetype(FONT_SB, 22)
    d.text((68, 384), "SYS // BOOTLOADER · ARCH LINUX", font=f_tag, fill=(*LILAC, 235))
    d.text((68, 402), "EVERNIGHT", font=f_title, fill=(*TEXT_ACTIVE, 255))
    tw = d.textlength("EVERNIGHT", font=f_title)
    dx, dy = int(68 + tw + 12), 415
    d.polygon([(dx, dy - 6), (dx + 6, dy), (dx, dy + 6), (dx - 6, dy)], fill=(*CRIMSON, 255))
    d.line([(68, 440), (528, 440)], fill=(*LILAC, 69), width=1)
    bg = Image.alpha_composite(bg, hud)

    # Bottom-right keybind bar
    kb_txt = "[↑↓] SELECT   [ENTER] BOOT   [E] EDIT   [C] CONSOLE"
    kb_w = int(ImageDraw.Draw(bg).textlength(kb_txt, font=f_tag)) + 24
    kx0 = 1318 - kb_w
    pill = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    ImageDraw.Draw(pill).rounded_rectangle(
        (kx0, 694, 1318, 720), radius=6, fill=(*DARK_BASE, 200), outline=(*LILAC, 69), width=1
    )
    bg.alpha_composite(pill)
    ImageDraw.Draw(bg).text((kx0 + 12, 700), kb_txt, font=f_tag, fill=(*TEXT_PASSIVE, 235))

    bg.convert("RGB").save(ROOT / "background.png", optimize=True)
    return bg


def save_slice(img: Image.Image, name: str) -> None:
    img.save(ROOT / name, optimize=True)


def build_select_slices() -> None:
    fill, edge_h, edge_r = (*CRIMSON, 66), (*CRIMSON, 102), (*CRIMSON, 68)
    bar, glow = (*CRIMSON, 255), (*CRIMSON, 140)
    save_slice(Image.new("RGBA", (16, 16), fill), "select_c.png")

    for name, y_line in [("select_n.png", 0), ("select_s.png", 1)]:
        im = Image.new("RGBA", (16, 2), fill)
        for x in range(16):
            im.putpixel((x, y_line), edge_h)
        save_slice(im, name)

    w_im = Image.new("RGBA", (6, 16), fill)
    for y in range(16):
        for x in range(4):
            w_im.putpixel((x, y), bar)
        w_im.putpixel((4, y), glow)
    save_slice(w_im, "select_w.png")

    e_im = Image.new("RGBA", (2, 16), fill)
    for y in range(16):
        e_im.putpixel((1, y), edge_r)
    save_slice(e_im, "select_e.png")

    for cname, y_line in [("select_nw.png", 0), ("select_sw.png", 1)]:
        im = Image.new("RGBA", (6, 2), fill)
        for y in range(2):
            for x in range(4):
                im.putpixel((x, y), bar)
            im.putpixel((4, y), glow)
        im.putpixel((5, y_line), edge_h)
        save_slice(im, cname)

    for cname, y_line in [("select_ne.png", 0), ("select_se.png", 1)]:
        im = Image.new("RGBA", (2, 2), fill)
        im.putpixel((0, y_line), edge_h)
        im.putpixel((1, y_line), edge_h)
        save_slice(im, cname)


def build_progress_slices() -> None:
    h = 22
    track_border = (*CRIMSON, 165)
    track_fill = (*DARK_BASE, 235)

    tc = Image.new("RGBA", (16, h), track_fill)
    for x in range(16):
        tc.putpixel((x, 0), track_border)
        tc.putpixel((x, h - 1), track_border)
    save_slice(tc, "progress_bar_c.png")

    for name, bx in [("progress_bar_w.png", 0), ("progress_bar_e.png", 3)]:
        im = Image.new("RGBA", (4, h), track_fill)
        for x in range(4):
            im.putpixel((x, 0), track_border)
            im.putpixel((x, h - 1), track_border)
        for y in range(h):
            im.putpixel((bx, y), track_border)
        save_slice(im, name)

    hl_border = (*CRIMSON, 255)
    hl_top = (255, 110, 152, 255)
    hl_body = (214, 28, 86, 255)

    for part, w in [("w", 4), ("c", 16), ("e", 4)]:
        im = Image.new("RGBA", (w, h), hl_body)
        for x in range(w):
            im.putpixel((x, 0), hl_border)
            im.putpixel((x, 1), hl_top)
            im.putpixel((x, h - 1), hl_border)
        if part == "w":
            for y in range(h):
                im.putpixel((0, y), hl_border)
        elif part == "e":
            for y in range(h):
                im.putpixel((w - 1, y), hl_border)
        save_slice(im, f"progress_highlight_{part}.png")


def build_terminal_slices() -> None:
    bg, bd = (*DARK_BASE, 230), (*LILAC, 69)
    save_slice(Image.new("RGBA", (16, 16), bg), "terminal_box_c.png")
    for name, ey in [("terminal_box_n.png", 0), ("terminal_box_s.png", 1)]:
        im = Image.new("RGBA", (16, 2), bg)
        for x in range(16):
            im.putpixel((x, ey), bd)
        save_slice(im, name)
    for name, ex in [("terminal_box_w.png", 0), ("terminal_box_e.png", 1)]:
        im = Image.new("RGBA", (2, 16), bg)
        for y in range(16):
            im.putpixel((ex, y), bd)
        save_slice(im, name)
    for name, ex, ey in [
        ("terminal_box_nw.png", 0, 0), ("terminal_box_ne.png", 1, 0),
        ("terminal_box_sw.png", 0, 1), ("terminal_box_se.png", 1, 1),
    ]:
        im = Image.new("RGBA", (2, 2), bg)
        for i in range(2):
            im.putpixel((i, ey), bd)
            im.putpixel((ex, i), bd)
        save_slice(im, name)


def build_icons() -> None:
    icons_dir = ROOT / "icons"
    icons_dir.mkdir(exist_ok=True)
    s, col = 88, (*LILAC, 255)

    def finish(im: Image.Image, name: str) -> None:
        im.resize((22, 22), Image.Resampling.LANCZOS).save(icons_dir / f"{name}.png", optimize=True)

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(44, 10), (76, 76), (56, 76), (44, 52), (32, 76), (12, 76)], fill=col)
    d.polygon([(44, 28), (52, 46), (36, 46)], fill=(0, 0, 0, 0))
    finish(im, "arch")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(44, 10), (78, 44), (44, 78), (10, 44)], outline=col, width=7)
    d.ellipse((32, 32, 56, 56), fill=col)
    finish(im, "gnu-linux")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((14, 14, 41, 41), fill=col)
    d.rectangle((47, 14, 74, 41), fill=col)
    d.rectangle((14, 47, 41, 74), fill=col)
    d.rectangle((47, 47, 74, 74), fill=col)
    finish(im, "windows")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((22, 22, 66, 66), radius=6, outline=col, width=7)
    d.rectangle((36, 36, 52, 52), fill=col)
    for pos in (32, 44, 56):
        d.line([(pos, 10), (pos, 22)], fill=col, width=5)
        d.line([(pos, 66), (pos, 78)], fill=col, width=5)
        d.line([(10, pos), (22, pos)], fill=col, width=5)
        d.line([(66, pos), (78, pos)], fill=col, width=5)
    finish(im, "efi")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(16, 16), (72, 16), (72, 48), (44, 78), (16, 48)], outline=col, width=7)
    d.rectangle((40, 30, 48, 56), fill=col)
    d.rectangle((31, 39, 57, 47), fill=col)
    finish(im, "recovery")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.arc((16, 16, 72, 72), start=45, end=320, fill=col, width=8)
    d.polygon([(70, 22), (76, 40), (58, 36)], fill=col)
    finish(im, "restart")

    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.arc((16, 18, 72, 74), start=-55, end=235, fill=col, width=8)
    d.line([(44, 10), (44, 42)], fill=col, width=8)
    finish(im, "shutdown")


def build_fonts() -> None:
    jobs = [
        (FONT_REG, 16, "jetbrains-mono-16.pf2"),
        (FONT_REG, 12, "jetbrains-mono-12.pf2"),
        (FONT_SB, 16, "jetbrains-mono-sb-16.pf2"),
        (FONT_SB, 13, "jetbrains-mono-sb-12.pf2"),
    ]
    for src, size, out in jobs:
        subprocess.run(
            ["grub-mkfont", "-a", "-s", str(size), "-o", str(ROOT / out), src],
            check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )


def write_theme_txt() -> None:
    mx, my, mw, mh, ih, igap = MENU_GEOM
    px, py, pw, ph = PROG_GEOM
    (ROOT / "theme.txt").write_text(f"""# Evernight (HSR Tactical HUD) GRUB Theme — 1366x768

title-text: ""
desktop-image: "background.png"
desktop-color: "#0e0a16"

terminal-font: "JetBrainsMono NF Regular 16"
terminal-box: "terminal_box_*.png"
terminal-left: "12%"
terminal-top: "10%"
terminal-width: "76%"
terminal-height: "80%"
terminal-border: "10"

+ boot_menu {{
    left = {mx}
    top = {my}
    width = {mw}
    height = {mh}
    item_font = "JetBrainsMono NF Regular 16"
    selected_item_font = "JetBrainsMono NF Bold 16"
    item_color = "#b8a7c4"
    selected_item_color = "#fff5fa"
    icon_width = 22
    icon_height = 22
    item_icon_space = 12
    item_height = {ih}
    item_padding = 10
    item_spacing = {igap}
    selected_item_pixmap_style = "select_*.png"
    scrollbar = false
}}

+ progress_bar {{
    id = "__timeout__"
    left = {px}
    top = {py}
    width = {pw}
    height = {ph}
    font = "JetBrainsMono NF Bold 13"
    text_color = "#fff5fa"
    fg_color = "#fff5fa"
    text = "BOOTING IN %dS"
    bar_style = "progress_bar_*.png"
    highlight_style = "progress_highlight_*.png"
}}
""", encoding="utf-8")


def build_preview(bg: Image.Image) -> None:
    canvas = bg.copy()
    f_item = ImageFont.truetype(FONT_REG, 16)
    f_sel = ImageFont.truetype(FONT_SB, 16)
    f_prog = ImageFont.truetype(FONT_SB, 13)

    mx, my, mw, _, ih, igap = MENU_GEOM
    px, py, pw, ph = PROG_GEOM
    pad_x, icon_gap = 10, 12

    sel_c = Image.open(ROOT / "select_c.png").resize((mw - 8, ih - 4))
    sel_w = Image.open(ROOT / "select_w.png").resize((6, ih - 4))
    sel_n = Image.open(ROOT / "select_n.png").resize((mw - 8, 2))
    sel_s = Image.open(ROOT / "select_s.png").resize((mw - 8, 2))

    for idx, (label, icon_name, selected) in enumerate(PREVIEW_ENTRIES):
        iy = my + idx * (ih + igap)
        if selected:
            canvas.alpha_composite(sel_c, (mx + 6, iy + 2))
            canvas.alpha_composite(sel_w, (mx, iy + 2))
            canvas.alpha_composite(sel_n, (mx + 6, iy))
            canvas.alpha_composite(sel_s, (mx + 6, iy + ih - 2))

        icon = Image.open(ROOT / "icons" / f"{icon_name}.png")
        canvas.alpha_composite(icon, (mx + pad_x, iy + (ih - 22) // 2))
        ImageDraw.Draw(canvas).text(
            (mx + pad_x + 22 + icon_gap, iy + (ih - 18) // 2),
            label,
            font=f_sel if selected else f_item,
            fill=(*TEXT_ACTIVE, 255) if selected else (*TEXT_PASSIVE, 255),
        )

    bar_w = Image.open(ROOT / "progress_bar_w.png")
    bar_e = Image.open(ROOT / "progress_bar_e.png")
    bar_c = Image.open(ROOT / "progress_bar_c.png").resize((pw - 8, ph))
    canvas.alpha_composite(bar_w, (px, py))
    canvas.alpha_composite(bar_c, (px + 4, py))
    canvas.alpha_composite(bar_e, (px + pw - 4, py))

    fill_w = int(pw * 0.6)
    canvas.alpha_composite(Image.open(ROOT / "progress_highlight_c.png").resize((fill_w, ph)), (px, py))

    d = ImageDraw.Draw(canvas)
    ptxt = "BOOTING IN 3S"
    tw = d.textlength(ptxt, font=f_prog)
    d.text((px + (pw - tw) / 2, py + (ph - 13) // 2), ptxt, font=f_prog, fill=(*TEXT_ACTIVE, 255))
    canvas.convert("RGB").save(ROOT / "preview.png", optimize=True)


def main() -> None:
    bg = build_background()
    build_select_slices()
    build_progress_slices()
    build_terminal_slices()
    build_icons()
    build_fonts()
    write_theme_txt()
    build_preview(bg)
    print("Built Evernight GRUB theme (HUD)")


if __name__ == "__main__":
    main()
