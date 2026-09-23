import os
import math
import textwrap
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1080, 1920

# Colors
BG_DARK = (10, 13, 22)
PHONE_BEZEL = (22, 27, 40)
PHONE_BORDER = (55, 65, 85)
PHONE_SCREEN_BG = (14, 18, 30)
CARD_BG = (22, 28, 46)
CARD_BG_SECONDARY = (28, 35, 58)
CARD_BORDER = (42, 53, 82)
TEXT_WHITE = (255, 255, 255)
TEXT_SUBTLE = (215, 225, 240)
TEXT_MUTED = (148, 163, 184)
TEXT_DIM = (100, 116, 139)

ACCENT_PURPLE = (139, 92, 246)
ACCENT_PURPLE_BG = (45, 32, 78)
ACCENT_CYAN = (6, 182, 212)
ACCENT_CYAN_BG = (10, 52, 70)
ACCENT_GREEN = (16, 185, 129)
ACCENT_GREEN_BG = (12, 54, 42)
ACCENT_ORANGE = (249, 115, 22)
ACCENT_ORANGE_BG = (64, 34, 16)
ACCENT_BLUE = (59, 130, 246)
ACCENT_BLUE_BG = (18, 42, 80)
ACCENT_AMBER = (245, 158, 11)

# Fonts
font_tag = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
font_headline = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 54)
font_subheadline = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 28)

font_phone_title = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 34)
font_card_title = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 25)
font_card_sub = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 20)
font_badge = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 18)
font_mono = ImageFont.truetype("C:/Windows/Fonts/consola.ttf", 21)
font_mono_bold = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf" if os.path.exists("C:/Windows/Fonts/consolab.ttf") else "C:/Windows/Fonts/consola.ttf", 23)
font_body = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
font_body_bold = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
font_time = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
font_btn = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 23)
font_hero = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 32)

ICON_PATH = "playstore_share_package/app_icon_512x512.png"
app_icon_orig = Image.open(ICON_PATH).convert("RGBA") if os.path.exists(ICON_PATH) else None

# Vector Icon Helpers
def draw_vector_lock(draw, x, y, size=18, color=(255, 255, 255)):
    bw = int(size * 0.8)
    bh = int(size * 0.6)
    bx = x + (size - bw) // 2
    by = y + int(size * 0.4)
    draw.rounded_rectangle([bx, by, bx + bw, by + bh], radius=3, fill=color)
    sw = int(size * 0.5)
    sh = int(size * 0.42)
    sx = x + (size - sw) // 2
    sy = y + 1
    draw.arc([sx, sy, sx + sw, sy + sh * 2], start=180, end=0, fill=color, width=2)

def draw_vector_check(draw, cx, cy, size=28, color=(10, 25, 20), width=4):
    p1 = (cx - size * 0.4, cy)
    p2 = (cx - size * 0.1, cy + size * 0.35)
    p3 = (cx + size * 0.45, cy - size * 0.35)
    draw.line([p1, p2], fill=color, width=width)
    draw.line([p2, p3], fill=color, width=width)

def draw_vector_search(draw, x, y, size=18, color=(148, 163, 184)):
    r = int(size * 0.35)
    cx = x + r + 1
    cy = y + r + 1
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=color, width=2)
    draw.line([cx + int(r * 0.7), cy + int(r * 0.7), x + size, y + size], fill=color, width=2)

def draw_vector_plus(draw, cx, cy, size=16, color=(255, 255, 255), width=3):
    hs = size // 2
    draw.line([(cx - hs, cy), (cx + hs, cy)], fill=color, width=width)
    draw.line([(cx, cy - hs), (cx, cy + hs)], fill=color, width=width)

def draw_vector_copy(draw, x, y, size=16, color=(148, 163, 184)):
    draw.rounded_rectangle([x + 4, y, x + size, y + size - 4], radius=2, outline=color, width=1)
    draw.rounded_rectangle([x, y + 4, x + size - 4, y + size], radius=2, fill=(24, 28, 42), outline=color, width=1)

def draw_vector_eye(draw, x, y, size=18, color=(148, 163, 184)):
    w = size
    h = int(size * 0.6)
    draw.arc([x, y - h//2, x + w, y + h*2], start=210, end=330, fill=color, width=2)
    draw.arc([x, y - h, x + w, y + h*1.5], start=30, end=150, fill=color, width=2)
    cx = x + w // 2
    cy = y + h // 2 + 1
    draw.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=color)

def draw_vector_star(draw, cx, cy, r=8, color=ACCENT_AMBER):
    pts = []
    for i in range(10):
        rad = r if i % 2 == 0 else r * 0.45
        angle = i * math.pi / 5 - math.pi / 2
        pts.append((cx + rad * math.cos(angle), cy + rad * math.sin(angle)))
    draw.polygon(pts, fill=color)

def draw_vector_lightning(draw, x, y, size=20, color=(10, 25, 20)):
    pts = [
        (x + int(size * 0.55), y),
        (x + int(size * 0.2), y + int(size * 0.55)),
        (x + int(size * 0.48), y + int(size * 0.55)),
        (x + int(size * 0.4), y + size),
        (x + int(size * 0.8), y + int(size * 0.42)),
        (x + int(size * 0.52), y + int(size * 0.42))
    ]
    draw.polygon(pts, fill=color)

def draw_vector_shield(draw, cx, cy, size=20, color=ACCENT_GREEN):
    w = size // 2
    h = size // 2
    pts = [
        (cx - w, cy - h),
        (cx + w, cy - h),
        (cx + w, cy + int(h * 0.2)),
        (cx, cy + h),
        (cx - w, cy + int(h * 0.2))
    ]
    draw.polygon(pts, fill=color)

def create_base_canvas(glow_type=1):
    base = Image.new("RGBA", (W, H), (10, 13, 22, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    g_draw = ImageDraw.Draw(glow)

    if glow_type == 1:
        g_draw.ellipse([80, -100, 680, 500], fill=(139, 92, 246, 65))
        g_draw.ellipse([450, 120, 1050, 720], fill=(6, 182, 212, 55))
        g_draw.ellipse([180, 1150, 880, 1850], fill=(139, 92, 246, 35))
    elif glow_type == 2:
        g_draw.ellipse([80, -100, 680, 500], fill=(16, 185, 129, 65))
        g_draw.ellipse([450, 120, 1050, 720], fill=(6, 182, 212, 55))
        g_draw.ellipse([180, 1150, 880, 1850], fill=(16, 185, 129, 35))
    else:
        g_draw.ellipse([80, -100, 680, 500], fill=(99, 102, 241, 70))
        g_draw.ellipse([450, 120, 1050, 720], fill=(168, 85, 247, 55))
        g_draw.ellipse([180, 1150, 880, 1850], fill=(6, 182, 212, 35))

    glow = glow.filter(ImageFilter.GaussianBlur(95))
    canvas = Image.alpha_composite(base, glow)

    grid_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    grid_draw = ImageDraw.Draw(grid_layer)
    for x in range(0, W, 40):
        grid_draw.line([(x, 0), (x, H)], fill=(255, 255, 255, 5), width=1)
    for y in range(0, H, 40):
        grid_draw.line([(0, y), (W, y)], fill=(255, 255, 255, 5), width=1)
    canvas = Image.alpha_composite(canvas, grid_layer)
    return canvas

def draw_header_banner(canvas, category_text, headline, subheadline, category_color=ACCENT_CYAN, category_bg=ACCENT_CYAN_BG, icon_type=None):
    draw = ImageDraw.Draw(canvas)

    extra_w = 34 if icon_type else 0
    text_w = draw.textlength(category_text, font=font_tag)
    pill_w = text_w + 46 + extra_w
    pill_h = 42
    pill_x = (W - pill_w) // 2
    pill_y = 65

    draw.rounded_rectangle([pill_x, pill_y, pill_x + pill_w, pill_y + pill_h], radius=21, fill=category_bg, outline=category_color, width=1)

    tx = pill_x + 22
    if icon_type == "lock":
        draw_vector_lock(draw, tx, pill_y + 11, size=18, color=category_color)
        tx += 26
    elif icon_type == "lightning":
        draw_vector_lightning(draw, tx, pill_y + 11, size=18, color=category_color)
        tx += 26

    draw.text((tx, pill_y + 8), category_text, fill=category_color, font=font_tag)

    hl_w = draw.textlength(headline, font=font_headline)
    hl_x = (W - hl_w) // 2
    hl_y = 125
    draw.text((hl_x, hl_y), headline, fill=TEXT_WHITE, font=font_headline)

    sub_w = draw.textlength(subheadline, font=font_subheadline)
    sub_x = (W - sub_w) // 2
    sub_y = 205
    draw.text((sub_x, sub_y), subheadline, fill=TEXT_MUTED, font=font_subheadline)

def draw_phone_mockup_container(canvas):
    phone_x1 = 70
    phone_y1 = 280
    phone_x2 = W - 70
    phone_y2 = H + 80
    phone_radius = 54
    bezel = 18

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    s_draw = ImageDraw.Draw(shadow)
    s_draw.rounded_rectangle([phone_x1 - 12, phone_y1 - 6, phone_x2 + 12, phone_y2 + 12], radius=phone_radius + 4, fill=(0, 0, 0, 190))
    shadow = shadow.filter(ImageFilter.GaussianBlur(32))
    canvas = Image.alpha_composite(canvas, shadow)

    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle([phone_x1, phone_y1, phone_x2, phone_y2], radius=phone_radius, fill=PHONE_BEZEL, outline=PHONE_BORDER, width=2)

    screen_x1 = phone_x1 + bezel
    screen_y1 = phone_y1 + bezel
    screen_x2 = phone_x2 - bezel
    screen_y2 = phone_y2
    screen_radius = phone_radius - 12

    screen_mask = Image.new("L", (W, H), 0)
    m_draw = ImageDraw.Draw(screen_mask)
    m_draw.rounded_rectangle([screen_x1, screen_y1, screen_x2, screen_y2], radius=screen_radius, fill=255)

    screen_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    scr_draw = ImageDraw.Draw(screen_img)
    scr_draw.rounded_rectangle([screen_x1, screen_y1, screen_x2, screen_y2], radius=screen_radius, fill=PHONE_SCREEN_BG)

    return canvas, screen_img, screen_mask, (screen_x1, screen_y1, screen_x2, screen_y2)

def draw_phone_status_bar(draw, box):
    x1, y1, x2, _ = box
    draw.text((x1 + 42, y1 + 18), "9:41", fill=TEXT_WHITE, font=font_time)

    cam_w = 120
    cam_h = 30
    cam_x = (x1 + x2 - cam_w) // 2
    cam_y = y1 + 14
    draw.rounded_rectangle([cam_x, cam_y, cam_x + cam_w, cam_y + cam_h], radius=15, fill=(8, 10, 15))

    rx = x2 - 130
    ry = y1 + 22
    for i in range(4):
        bh = 6 + i * 4
        draw.rectangle([rx + i * 6, ry + 16 - bh, rx + i * 6 + 4, ry + 16], fill=TEXT_WHITE)

    wx = rx + 36
    draw.arc([wx, ry + 2, wx + 18, ry + 20], start=210, end=330, fill=TEXT_WHITE, width=2)
    draw.arc([wx + 3, ry + 6, wx + 15, ry + 18], start=210, end=330, fill=TEXT_WHITE, width=2)
    draw.ellipse([wx + 7, ry + 13, wx + 11, ry + 17], fill=TEXT_WHITE)

    bx = rx + 70
    draw.rounded_rectangle([bx, ry + 2, bx + 36, ry + 18], radius=4, outline=TEXT_WHITE, width=2)
    draw.rectangle([bx + 37, ry + 6, bx + 39, ry + 14], fill=TEXT_WHITE)
    draw.rounded_rectangle([bx + 3, ry + 5, bx + 27, ry + 15], radius=2, fill=ACCENT_GREEN)

# ----------------------------------------------------
# SCREENSHOT 1: DASHBOARD / ZERO-KNOWLEDGE VAULT
# ----------------------------------------------------
def build_screenshot_1():
    canvas = create_base_canvas(glow_type=1)
    draw_header_banner(
        canvas,
        category_text="ZERO-KNOWLEDGE VAULT",
        headline="Secure Storage for AI Keys",
        subheadline="Hardware-backed AES-256-GCM local encryption",
        category_color=ACCENT_CYAN,
        category_bg=ACCENT_CYAN_BG,
        icon_type="lock"
    )

    canvas, screen_img, mask, (x1, y1, x2, y2) = draw_phone_mockup_container(canvas)
    draw = ImageDraw.Draw(screen_img)
    draw_phone_status_bar(draw, (x1, y1, x2, y2))

    # App Bar
    appbar_y = y1 + 65
    if app_icon_orig:
        icon_sm = app_icon_orig.resize((46, 46), Image.Resampling.LANCZOS)
        m = Image.new("L", (46, 46), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, 46, 46], radius=11, fill=255)
        r = Image.new("RGBA", (46, 46), (0, 0, 0, 0))
        r.paste(icon_sm, (0, 0), m)
        screen_img.paste(r, (x1 + 32, appbar_y), r)

    draw.text((x1 + 90, appbar_y + 4), "D's API Saver", fill=TEXT_WHITE, font=font_phone_title)

    # Status indicator: "Protected"
    btn_x = x2 - 32
    pill_w = 140
    draw.rounded_rectangle([btn_x - pill_w, appbar_y + 4, btn_x, appbar_y + 42], radius=19, fill=(35, 45, 75), outline=(55, 70, 110), width=1)
    draw_vector_lock(draw, btn_x - pill_w + 14, appbar_y + 12, size=16, color=ACCENT_CYAN)
    draw.text((btn_x - pill_w + 36, appbar_y + 10), "Protected", fill=ACCENT_CYAN, font=font_badge)

    # Filter Chips
    chips_y = appbar_y + 68
    chips = [
        ("All Keys (16)", True),
        ("Production", False),
        ("LLMs", False),
        ("Vision & Audio", False)
    ]
    cur_cx = x1 + 32
    for title, active in chips:
        cw = draw.textlength(title, font=font_badge) + 32
        if active:
            draw.rounded_rectangle([cur_cx, chips_y, cur_cx + cw, chips_y + 38], radius=19, fill=ACCENT_PURPLE, outline=None)
            draw.text((cur_cx + 16, chips_y + 9), title, fill=TEXT_WHITE, font=font_badge)
        else:
            draw.rounded_rectangle([cur_cx, chips_y, cur_cx + cw, chips_y + 38], radius=19, fill=CARD_BG, outline=CARD_BORDER, width=1)
            draw.text((cur_cx + 16, chips_y + 9), title, fill=TEXT_MUTED, font=font_badge)
        cur_cx += cw + 14

    # Search Bar
    search_y = chips_y + 54
    draw.rounded_rectangle([x1 + 32, search_y, x2 - 32, search_y + 52], radius=16, fill=(20, 25, 40), outline=(42, 52, 80), width=1)
    draw_vector_search(draw, x1 + 48, search_y + 16, size=20, color=TEXT_DIM)
    draw.text((x1 + 82, search_y + 14), "Search by key name, provider, or tag...", fill=TEXT_DIM, font=font_body)

    # 5 Key Cards
    cards_data = [
        {
            "service": "OpenAI Platform",
            "name": "Production GPT-4o Key",
            "key": "sk-proj-7a9X••••••••••••••••3L8v",
            "env": "PROD",
            "env_color": ACCENT_ORANGE,
            "status": "Active • 200 OK",
            "status_color": ACCENT_GREEN,
            "logo_bg": (16, 185, 129, 30),
            "logo_color": ACCENT_GREEN,
            "glyph": "OAI"
        },
        {
            "service": "Anthropic Claude",
            "name": "Claude 3.5 Sonnet Reasoning",
            "key": "sk-ant-api03-9K2m••••••••••••1N4z",
            "env": "STAGING",
            "env_color": ACCENT_PURPLE,
            "status": "Valid",
            "status_color": ACCENT_GREEN,
            "logo_bg": (139, 92, 246, 30),
            "logo_color": ACCENT_PURPLE,
            "glyph": "CLD"
        },
        {
            "service": "Google Gemini API",
            "name": "Gemini 1.5 Pro Flash Vision",
            "key": "AIzaSyD8v••••••••••••••••0X6m",
            "env": "PROD",
            "env_color": ACCENT_ORANGE,
            "status": "Active • 200 OK",
            "status_color": ACCENT_GREEN,
            "logo_bg": (6, 182, 212, 30),
            "logo_color": ACCENT_CYAN,
            "glyph": "GEM"
        },
        {
            "service": "Groq Cloud Inference",
            "name": "Llama 3.3 70B Fast Engine",
            "key": "gsk_4m9Q••••••••••••••••7F1t",
            "env": "DEV",
            "env_color": ACCENT_BLUE,
            "status": "Valid",
            "status_color": ACCENT_GREEN,
            "logo_bg": (245, 158, 11, 30),
            "logo_color": ACCENT_AMBER,
            "glyph": "GRQ"
        },
        {
            "service": "Mistral AI",
            "name": "Mistral Large 2 Agent",
            "key": "mis_8a2L••••••••••••••••9W4q",
            "env": "PROD",
            "env_color": ACCENT_ORANGE,
            "status": "Valid",
            "status_color": ACCENT_GREEN,
            "logo_bg": (239, 68, 68, 30),
            "logo_color": (239, 68, 68),
            "glyph": "MST"
        }
    ]

    card_y = search_y + 68
    card_h = 168
    card_gap = 16

    for c in cards_data:
        draw.rounded_rectangle([x1 + 32, card_y, x2 - 32, card_y + card_h], radius=18, fill=CARD_BG, outline=CARD_BORDER, width=1)

        # Provider Logo Circle
        logo_x = x1 + 52
        logo_y = card_y + 18
        draw.ellipse([logo_x, logo_y, logo_x + 44, logo_y + 44], fill=c["logo_bg"], outline=c["logo_color"], width=1)
        draw.text((logo_x + 7, logo_y + 11), c["glyph"], fill=c["logo_color"], font=font_badge)

        # Title & Service
        draw.text((logo_x + 58, logo_y), c["name"], fill=TEXT_WHITE, font=font_card_title)
        draw.text((logo_x + 58, logo_y + 25), c["service"], fill=TEXT_MUTED, font=font_card_sub)

        # Env pill
        env_w = draw.textlength(c["env"], font=font_badge) + 20
        env_x = x2 - 52 - env_w
        draw.rounded_rectangle([env_x, logo_y + 4, env_x + env_w, logo_y + 28], radius=12, fill=(c["env_color"][0], c["env_color"][1], c["env_color"][2], 35), outline=c["env_color"], width=1)
        draw.text((env_x + 10, logo_y + 6), c["env"], fill=c["env_color"], font=font_badge)

        # Masked Key Box
        keybox_y = card_y + 74
        draw.rounded_rectangle([x1 + 52, keybox_y, x2 - 52, keybox_y + 44], radius=11, fill=(16, 20, 34), outline=(35, 45, 70), width=1)
        draw.text((x1 + 68, keybox_y + 11), c["key"], fill=TEXT_SUBTLE, font=font_mono)

        # Action icons (Eye, Copy, Star)
        act_x = x2 - 145
        draw_vector_eye(draw, act_x, keybox_y + 13, size=18, color=TEXT_MUTED)
        draw_vector_copy(draw, act_x + 36, keybox_y + 13, size=16, color=TEXT_MUTED)
        draw_vector_star(draw, act_x + 76, keybox_y + 21, r=7, color=ACCENT_AMBER)

        # Bottom Bar: Status Dot + Text
        dot_x = x1 + 56
        dot_y = card_y + 134
        draw.ellipse([dot_x, dot_y, dot_x + 9, dot_y + 9], fill=c["status_color"])
        draw.text((dot_x + 16, dot_y - 4), c["status"], fill=c["status_color"], font=font_badge)

        draw.text((x2 - 195, dot_y - 4), "AES-256 Encrypted", fill=TEXT_DIM, font=font_badge)

        card_y += card_h + card_gap

    # Floating Action Button: "+ Add Key"
    fab_w = 195
    fab_h = 58
    fab_x = x2 - 32 - fab_w
    fab_y = y2 - 135
    draw.rounded_rectangle([fab_x, fab_y, fab_x + fab_w, fab_y + fab_h], radius=29, fill=ACCENT_PURPLE, outline=(180, 140, 255), width=2)
    draw_vector_plus(draw, fab_x + 34, fab_y + 29, size=18, color=TEXT_WHITE, width=3)
    draw.text((fab_x + 56, fab_y + 16), "Add Key", fill=TEXT_WHITE, font=font_btn)

    canvas.paste(screen_img, (0, 0), mask)
    final_rgb = Image.new("RGB", (W, H), BG_DARK)
    final_rgb.paste(canvas, (0, 0), canvas)
    return final_rgb

# ----------------------------------------------------
# SCREENSHOT 2: LIVE KEY TESTING & QUOTA CHECK
# ----------------------------------------------------
def build_screenshot_2():
    canvas = create_base_canvas(glow_type=2)
    draw_header_banner(
        canvas,
        category_text="INSTANT API VERIFICATION",
        headline="Live Key & Quota Testing",
        subheadline="Ping 9+ AI providers with one tap to check status",
        category_color=ACCENT_GREEN,
        category_bg=ACCENT_GREEN_BG,
        icon_type="lightning"
    )

    canvas, screen_img, mask, (x1, y1, x2, y2) = draw_phone_mockup_container(canvas)
    draw = ImageDraw.Draw(screen_img)
    draw_phone_status_bar(draw, (x1, y1, x2, y2))

    # App Bar: Back Arrow, "Key Details"
    appbar_y = y1 + 65
    draw.text((x1 + 36, appbar_y + 2), "<", fill=TEXT_WHITE, font=font_phone_title)
    draw.text((x1 + 80, appbar_y + 4), "Key Details", fill=TEXT_WHITE, font=font_phone_title)

    pill_w = 120
    draw.rounded_rectangle([x2 - 32 - pill_w, appbar_y + 4, x2 - 32, appbar_y + 42], radius=19, fill=(35, 45, 75), outline=(55, 70, 110), width=1)
    draw.text((x2 - 32 - pill_w + 24, appbar_y + 10), "Edit Key", fill=TEXT_SUBTLE, font=font_badge)

    # 1. Hero Status Card (Big Green Verification Card)
    hero_y = appbar_y + 65
    hero_h = 175
    draw.rounded_rectangle([x1 + 32, hero_y, x2 - 32, hero_y + hero_h], radius=22, fill=(14, 45, 38), outline=ACCENT_GREEN, width=2)

    chk_x = x1 + 60
    chk_y = hero_y + 35
    draw.ellipse([chk_x, chk_y, chk_x + 64, chk_y + 64], fill=ACCENT_GREEN)
    draw_vector_check(draw, chk_x + 32, chk_y + 32, size=32, color=(10, 25, 20), width=4)

    draw.text((chk_x + 85, chk_y - 2), "Key is Valid & Active", fill=TEXT_WHITE, font=font_hero)
    draw.text((chk_x + 85, chk_y + 40), "HTTP 200 OK • Ping latency: 164ms", fill=ACCENT_GREEN, font=font_body_bold)
    draw.text((chk_x + 85, chk_y + 70), "Provider: OpenAI Platform (api.openai.com)", fill=TEXT_MUTED, font=font_card_sub)

    # 2. Key Details Box
    box2_y = hero_y + hero_h + 18
    box2_h = 160
    draw.rounded_rectangle([x1 + 32, box2_y, x2 - 32, box2_y + box2_h], radius=20, fill=CARD_BG, outline=CARD_BORDER, width=1)

    draw.text((x1 + 52, box2_y + 18), "ENCRYPTED API KEY", fill=TEXT_DIM, font=font_badge)

    draw.rounded_rectangle([x1 + 52, box2_y + 48, x2 - 52, box2_y + 98], radius=12, fill=(16, 20, 34), outline=(35, 45, 70), width=1)
    draw.text((x1 + 70, box2_y + 60), "sk-proj-7a9X3m1k••••••••••••••••3L8v", fill=TEXT_SUBTLE, font=font_mono_bold)

    # Action row: Reveal, Copy (30s), Favorite
    act_btn_w = (x2 - x1 - 104 - 24) // 3
    bx = x1 + 52
    by = box2_y + 110

    buttons = [("Reveal Key", bx, "eye"), ("Copy (30s)", bx + act_btn_w + 12, "copy"), ("Favorite", bx + (act_btn_w + 12)*2, "star")]
    for btn_text, bx_pos, b_type in buttons:
        draw.rounded_rectangle([bx_pos, by, bx_pos + act_btn_w, by + 36], radius=10, fill=(30, 38, 62), outline=CARD_BORDER, width=1)
        tw = draw.textlength(btn_text, font=font_badge)
        total_w = tw + 24
        start_x = bx_pos + (act_btn_w - total_w) // 2

        if b_type == "eye":
            draw_vector_eye(draw, start_x, by + 9, size=16, color=TEXT_WHITE)
        elif b_type == "copy":
            draw_vector_copy(draw, start_x, by + 9, size=15, color=TEXT_WHITE)
        elif b_type == "star":
            draw_vector_star(draw, start_x + 7, by + 18, r=7, color=ACCENT_AMBER)

        draw.text((start_x + 24, by + 8), btn_text, fill=TEXT_WHITE, font=font_badge)

    # 3. Big CTA: "Test Key Connectivity"
    test_btn_y = box2_y + box2_h + 18
    draw.rounded_rectangle([x1 + 32, test_btn_y, x2 - 32, test_btn_y + 64], radius=18, fill=ACCENT_GREEN, outline=(120, 255, 200), width=2)
    cta_text = "Test Key Connectivity"
    cta_w = draw.textlength(cta_text, font=font_btn)
    cta_total_w = cta_w + 32
    cta_start_x = x1 + (x2 - x1 - cta_total_w) // 2
    draw_vector_lightning(draw, cta_start_x, test_btn_y + 21, size=22, color=(10, 25, 20))
    draw.text((cta_start_x + 32, test_btn_y + 18), cta_text, fill=(10, 25, 20), font=font_btn)

    # 4. Metadata 2x2 Grid
    grid_y = test_btn_y + 82
    grid_w = (x2 - x1 - 64 - 16) // 2
    grid_h = 95

    items = [
        ("AI PROVIDER", "OpenAI", ACCENT_CYAN, x1 + 32, grid_y),
        ("ENVIRONMENT", "Production", ACCENT_ORANGE, x1 + 32 + grid_w + 16, grid_y),
        ("STORAGE VAULT", "Primary Vault", ACCENT_PURPLE, x1 + 32, grid_y + grid_h + 14),
        ("EXPIRATION DATE", "Dec 31, 2026 (Active)", ACCENT_GREEN, x1 + 32 + grid_w + 16, grid_y + grid_h + 14)
    ]

    for label, val, col, gx, gy in items:
        draw.rounded_rectangle([gx, gy, gx + grid_w, gy + grid_h], radius=16, fill=CARD_BG, outline=CARD_BORDER, width=1)
        draw.text((gx + 20, gy + 16), label, fill=TEXT_DIM, font=font_badge)
        draw.text((gx + 20, gy + 45), val, fill=TEXT_WHITE, font=font_body_bold)

    # 5. Live Activity & Audit Log
    log_y = grid_y + (grid_h * 2) + 38
    draw.text((x1 + 36, log_y), "Activity & Audit Log", fill=TEXT_WHITE, font=font_card_title)

    logs = [
        ("Just now", "Live Key Ping: 200 OK (Latency: 164ms)", ACCENT_GREEN),
        ("14 mins ago", "Copied to Clipboard (30s auto-cleared)", ACCENT_CYAN),
        ("Yesterday", "Live Key Ping: 200 OK (Latency: 182ms)", ACCENT_GREEN),
        ("Sep 12", "Key Created & Encrypted with AES-256-GCM", ACCENT_PURPLE)
    ]

    cur_ly = log_y + 36
    for t_str, desc, col in logs:
        draw.rounded_rectangle([x1 + 32, cur_ly, x2 - 32, cur_ly + 50], radius=12, fill=(18, 23, 38), outline=(32, 42, 65), width=1)
        draw.ellipse([x1 + 48, cur_ly + 20, x1 + 58, cur_ly + 30], fill=col)
        draw.text((x1 + 68, cur_ly + 14), t_str, fill=col, font=font_badge)
        draw.text((x1 + 185, cur_ly + 14), desc, fill=TEXT_MUTED, font=font_badge)
        cur_ly += 58

    # 6. Supported Providers Section & Live Diagnostic Badge
    diag_y = cur_ly + 16
    draw.rounded_rectangle([x1 + 32, diag_y, x2 - 32, diag_y + 90], radius=16, fill=(16, 22, 38), outline=CARD_BORDER, width=1)
    draw.text((x1 + 50, diag_y + 14), "SUPPORTED PROVIDER ENDPOINTS", fill=TEXT_DIM, font=font_badge)
    provs = ["OpenAI", "Claude", "Gemini", "Groq", "Mistral", "Cohere", "GitHub"]
    px = x1 + 50
    for p in provs:
        pw = draw.textlength(p, font=font_badge) + 18
        draw.rounded_rectangle([px, diag_y + 44, px + pw, diag_y + 74], radius=10, fill=(26, 34, 56), outline=(48, 62, 96), width=1)
        draw.text((px + 9, diag_y + 49), p, fill=TEXT_SUBTLE, font=font_badge)
        px += pw + 8

    canvas.paste(screen_img, (0, 0), mask)
    final_rgb = Image.new("RGB", (W, H), BG_DARK)
    final_rgb.paste(canvas, (0, 0), canvas)
    return final_rgb

# ----------------------------------------------------
# SCREENSHOT 3: BIOMETRIC SECURITY & HARDWARE PRIVACY
# ----------------------------------------------------
def build_screenshot_3():
    canvas = create_base_canvas(glow_type=3)
    draw_header_banner(
        canvas,
        category_text="HARDWARE PRIVACY & SECURITY",
        headline="Biometric Lock & Privacy",
        subheadline="Fingerprint unlock, clipboard wiper & dead-man switch",
        category_color=ACCENT_PURPLE,
        category_bg=ACCENT_PURPLE_BG,
        icon_type="lock"
    )

    canvas, screen_img, mask, (x1, y1, x2, y2) = draw_phone_mockup_container(canvas)
    draw = ImageDraw.Draw(screen_img)
    draw_phone_status_bar(draw, (x1, y1, x2, y2))

    appbar_y = y1 + 75
    center_x = (x1 + x2) // 2

    icon_size = 88
    if app_icon_orig:
        icon_res = app_icon_orig.resize((icon_size, icon_size), Image.Resampling.LANCZOS)
        m = Image.new("L", (icon_size, icon_size), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, icon_size, icon_size], radius=22, fill=255)
        r = Image.new("RGBA", (icon_size, icon_size), (0, 0, 0, 0))
        r.paste(icon_res, (0, 0), m)

        draw.ellipse([center_x - 62, appbar_y - 14, center_x + 62, appbar_y + 110], outline=(139, 92, 246, 120), width=3)
        draw.ellipse([center_x - 74, appbar_y - 26, center_x + 74, appbar_y + 122], outline=(6, 182, 212, 60), width=2)
        screen_img.paste(r, (center_x - icon_size//2, appbar_y), r)

    title_w = draw.textlength("Vault Locked", font=font_hero)
    draw.text((center_x - title_w//2, appbar_y + 105), "Vault Locked", fill=TEXT_WHITE, font=font_hero)
    sub_w = draw.textlength("Protected by Argon2id & AES-256-GCM", font=font_card_sub)
    draw.text((center_x - sub_w//2, appbar_y + 148), "Protected by Argon2id & AES-256-GCM", fill=TEXT_MUTED, font=font_card_sub)

    # Biometric Fingerprint Box
    fp_box_y = appbar_y + 195
    fp_box_h = 240
    draw.rounded_rectangle([x1 + 32, fp_box_y, x2 - 32, fp_box_y + fp_box_h], radius=22, fill=CARD_BG, outline=CARD_BORDER, width=1)

    fpx = center_x
    fpy = fp_box_y + 75
    for rad, start_a, end_a in [
        (18, 140, 400),
        (28, 130, 410),
        (38, 120, 420),
        (48, 135, 405),
        (58, 140, 400)
    ]:
        draw.arc([fpx - rad, fpy - rad, fpx + rad, fpy + rad], start=start_a, end=end_a, fill=ACCENT_CYAN, width=3)
    draw.ellipse([fpx - 6, fpy - 6, fpx + 6, fpy + 6], fill=ACCENT_CYAN)

    t1 = "Touch Fingerprint Sensor"
    t1_w = draw.textlength(t1, font=font_body_bold)
    draw.text((center_x - t1_w//2, fp_box_y + 155), t1, fill=TEXT_WHITE, font=font_body_bold)

    t2 = "or unlock with Master Password"
    t2_w = draw.textlength(t2, font=font_card_sub)
    draw.text((center_x - t2_w//2, fp_box_y + 188), t2, fill=TEXT_MUTED, font=font_card_sub)

    # Master password input mockup
    pwd_y = fp_box_y + fp_box_h + 18
    pwd_h = 60
    draw.rounded_rectangle([x1 + 32, pwd_y, x2 - 32, pwd_y + pwd_h], radius=16, fill=(16, 20, 34), outline=CARD_BORDER, width=1)
    dots = "●  ●  ●  ●  ●  ●  ●  ●  ●  ●"
    draw.text((x1 + 56, pwd_y + 18), dots, fill=ACCENT_CYAN, font=font_body_bold)

    unlock_btn_w = 170
    draw.rounded_rectangle([x2 - 32 - unlock_btn_w - 6, pwd_y + 8, x2 - 38, pwd_y + pwd_h - 8], radius=12, fill=ACCENT_PURPLE, outline=None)
    ub_text = "Unlock Vault"
    ub_w = draw.textlength(ub_text, font=font_badge)
    draw.text((x2 - 32 - unlock_btn_w - 6 + (unlock_btn_w - ub_w)//2, pwd_y + 14), ub_text, fill=TEXT_WHITE, font=font_badge)

    # 4 Security Pillars Cards with Proper Word Wrapping
    features = [
        (
            "Zero-Knowledge Local Encryption",
            "Master password derived via Argon2id with 64MB memory cost. Keys are encrypted with AES-256-GCM directly on hardware.",
            ACCENT_PURPLE,
            ACCENT_PURPLE_BG,
            "01"
        ),
        (
            "30-Second Clipboard Auto-Purge",
            "Sensitive keys copied to clipboard are securely wiped automatically after 30 seconds to prevent clipboard snooping.",
            ACCENT_CYAN,
            ACCENT_CYAN_BG,
            "02"
        ),
        (
            "Configurable Dead-Man Switch",
            "Permanently wipes local vault storage if unopened for your configured safety period (30, 60, 90, or 365 days).",
            ACCENT_ORANGE,
            ACCENT_ORANGE_BG,
            "03"
        ),
        (
            "100% Offline & Zero Telemetry",
            "No cloud syncing, no third-party tracking SDKs, and no account requirements. Secrets never leave your device.",
            ACCENT_GREEN,
            ACCENT_GREEN_BG,
            "04"
        )
    ]

    card_y = pwd_y + pwd_h + 20
    card_h = 120
    gap = 14

    for title, desc, col, bg_col, num in features:
        draw.rounded_rectangle([x1 + 32, card_y, x2 - 32, card_y + card_h], radius=18, fill=(18, 23, 38), outline=CARD_BORDER, width=1)

        draw.rounded_rectangle([x1 + 46, card_y + 18, x1 + 82, card_y + 44], radius=8, fill=bg_col, outline=col, width=1)
        draw.text((x1 + 54, card_y + 21), num, fill=col, font=font_badge)

        draw.text((x1 + 96, card_y + 18), title, fill=TEXT_WHITE, font=font_card_title)

        # Word wrap cleanly
        lines = textwrap.wrap(desc, width=62)
        line_y = card_y + 52
        for l in lines[:2]:
            draw.text((x1 + 96, line_y), l, fill=TEXT_MUTED, font=font_card_sub)
            line_y += 24

        card_y += card_h + gap

    # 5. Security Architecture Compliance Footer Banner
    sec_y = card_y + 8
    draw.rounded_rectangle([x1 + 32, sec_y, x2 - 32, sec_y + 86], radius=16, fill=(16, 24, 38), outline=(36, 56, 84), width=1)
    draw_vector_shield(draw, x1 + 68, sec_y + 43, size=32, color=ACCENT_GREEN)
    draw.text((x1 + 104, sec_y + 18), "HARDWARE SECURITY ARCHITECTURE", fill=ACCENT_CYAN, font=font_badge)
    draw.text((x1 + 104, sec_y + 46), "Argon2id KDF • AES-256-GCM • Android Biometrics • Zero Cloud", fill=TEXT_SUBTLE, font=font_card_sub)

    canvas.paste(screen_img, (0, 0), mask)
    final_rgb = Image.new("RGB", (W, H), BG_DARK)
    final_rgb.paste(canvas, (0, 0), canvas)
    return final_rgb

# ----------------------------------------------------
# MAIN RUNNER
# ----------------------------------------------------
if __name__ == "__main__":
    out_dir = "playstore_share_package"
    os.makedirs(out_dir, exist_ok=True)

    print("Generating Screenshot 1: Vault & Dashboard...")
    s1 = build_screenshot_1()
    s1_path = os.path.join(out_dir, "screenshot_1_vault.png")
    s1.save(s1_path, "PNG", optimize=True)
    print(f"Saved: {s1_path} ({s1.size}, mode={s1.mode})")

    print("Generating Screenshot 2: Live Testing...")
    s2 = build_screenshot_2()
    s2_path = os.path.join(out_dir, "screenshot_2_testing.png")
    s2.save(s2_path, "PNG", optimize=True)
    print(f"Saved: {s2_path} ({s2.size}, mode={s2.mode})")

    print("Generating Screenshot 3: Biometric Security...")
    s3 = build_screenshot_3()
    s3_path = os.path.join(out_dir, "screenshot_3_security.png")
    s3.save(s3_path, "PNG", optimize=True)
    print(f"Saved: {s3_path} ({s3.size}, mode={s3.mode})")

    print("All 3 Play Store screenshots successfully generated!")
