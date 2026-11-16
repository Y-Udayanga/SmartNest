"""One-off migration of hardcoded light surfaces onto SmartNestPalette."""
import os
import re

ROOT = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(ROOT, "lib")

TOKEN_MAP = [
    ("AppColors.backgroundCream", "context.palette.background"),
    ("AppColors.cardSurface", "context.palette.card"),
    ("AppColors.cardBorder", "context.palette.border"),
    ("AppColors.cardShadow", "context.palette.shadow"),
    ("AppColors.primaryText", "context.palette.textPrimary"),
    ("AppColors.textPrimary", "context.palette.textPrimary"),
    ("AppColors.textSecondary", "context.palette.textSecondary"),
    ("AppColors.textMuted", "context.palette.textMuted"),
    ("AppColors.skyBlueLight", "context.palette.skyTint"),
    ("AppColors.mintGreenLight", "context.palette.mintTint"),
    ("AppColors.peachLight", "context.palette.peachTint"),
    ("AppColors.lavenderLight", "context.palette.lavenderTint"),
    ("AppColors.yellowLight", "context.palette.yellowTint"),
]

SURFACE_CALLEES = {
    "BoxDecoration",
    "Material",
    "Container",
    "ColoredBox",
    "DecoratedBox",
    "PhysicalModel",
    "Ink",
    "Card",
}

ROLE_FALLBACK = {
    "AppColors.primaryText": "SmartNestPalette.active.textPrimary",
    "AppColors.textPrimary": "SmartNestPalette.active.textPrimary",
    "AppColors.textSecondary": "SmartNestPalette.active.textSecondary",
    "AppColors.textMuted": "SmartNestPalette.active.textMuted",
}

SKIP_DIR_PARTS = {os.path.join("lib", "core", "theme"), os.path.join("lib", "data")}
SKIP_NAMES = {
    "smartnest_brand_widget.dart",
    "animated_logo_component.dart",
    "splash_illustration.dart",
}


def skip_file(path: str) -> bool:
    rel = os.path.relpath(path, ROOT)
    for part in SKIP_DIR_PARTS:
        if rel.startswith(part):
            return True
    name = os.path.basename(path)
    if "illustration" in name or name in SKIP_NAMES:
        return True
    return False


def transform_text_styles(src: str) -> str:
    parts = re.split(r"(?=static TextStyle )", src)
    out = []
    for part in parts:
        match = re.search(
            r"Color color = (AppColors\.(?:primaryText|textPrimary|textSecondary|textMuted))",
            part,
        )
        if not match:
            out.append(part)
            continue
        fallback = ROLE_FALLBACK[match.group(1)]
        part = part.replace(match.group(0), "Color? color", 1)
        part = part.replace("color: color", f"color: color ?? {fallback}")
        out.append(part)
    text = "".join(out)
    if "SmartNestPalette" in text and "smart_nest_palette.dart" not in text:
        text = text.replace(
            "import 'app_colors.dart';\n",
            "import 'app_colors.dart';\nimport 'smart_nest_palette.dart';\n",
        )
    if "AppColors." not in text:
        text = text.replace("import 'app_colors.dart';\n", "")
    return text


def enclosing_callee(src: str, pos: int) -> str | None:
    depth = 0
    i = pos
    while i >= 0:
        c = src[i]
        if c == ")":
            depth += 1
        elif c == "(":
            if depth == 0:
                j = i - 1
                while j >= 0 and src[j] in " \t\n\r":
                    j -= 1
                end = j + 1
                while j >= 0 and (src[j].isalnum() or src[j] == "_"):
                    j -= 1
                name = src[j + 1 : end]
                return name or None
            depth -= 1
        i -= 1
    return None


def replace_white_surfaces(src: str) -> str:
    src = src.replace("backgroundColor: Colors.white", "backgroundColor: context.palette.card")
    src = src.replace("fillColor: Colors.white", "fillColor: context.palette.card")
    needle = "color: Colors.white"
    pieces = []
    i = 0
    while True:
        idx = src.find(needle, i)
        if idx == -1:
            pieces.append(src[i:])
            break
        prefix = src[max(0, idx - 20) : idx]
        if prefix.endswith("background") or prefix.endswith("foreground") or prefix.endswith("fill"):
            pieces.append(src[i : idx + len(needle)])
            i = idx + len(needle)
            continue
        callee = enclosing_callee(src, idx)
        replacement = needle
        if callee in SURFACE_CALLEES:
            replacement = "color: context.palette.card"
        pieces.append(src[i:idx])
        pieces.append(replacement)
        i = idx + len(needle)
    return "".join(pieces)


def expr_end(src: str, start: int) -> int:
    i = start
    depth_paren = depth_brack = depth_brace = 0
    started = False
    while i < len(src):
        c = src[i]
        if c in "\"'":
            quote = c
            i += 1
            while i < len(src) and src[i] != quote:
                if src[i] == "\\":
                    i += 2
                    continue
                i += 1
            i += 1
            continue
        if c == "(":
            depth_paren += 1
            started = True
        elif c == ")":
            if depth_paren == 0:
                break
            depth_paren -= 1
        elif c == "[":
            depth_brack += 1
            started = True
        elif c == "]":
            if depth_brack == 0:
                break
            depth_brack -= 1
        elif c == "{":
            depth_brace += 1
            started = True
        elif c == "}":
            if depth_brace == 0:
                break
            depth_brace -= 1
        elif c in ",;" and depth_paren == depth_brack == depth_brace == 0 and started:
            break
        i += 1
        if started and depth_paren == depth_brack == depth_brace == 0:
            if i < len(src) and src[i] not in ".":
                return i
    return i


def strip_invalid_const(src: str) -> str:
    out = []
    i = 0
    while True:
        idx = src.find("const", i)
        if idx == -1:
            out.append(src[i:])
            break
        prev = src[idx - 1] if idx > 0 else " "
        nxt = src[idx + 5] if idx + 5 < len(src) else " "
        if prev.isalnum() or prev == "_" or nxt.isalnum() or nxt == "_":
            out.append(src[i : idx + 5])
            i = idx + 5
            continue
        line_start = src.rfind("\n", 0, idx) + 1
        if "//" in src[line_start:idx]:
            out.append(src[i : idx + 5])
            i = idx + 5
            continue
        j = idx + 5
        while j < len(src) and src[j] in " \t\n\r":
            j += 1
        end = expr_end(src, j)
        expr = src[idx:end]
        if "context.palette" in expr:
            out.append(src[i:idx])
            i = idx + 5
            continue
        out.append(src[i : idx + 5])
        i = idx + 5
    return "".join(out)


def add_import(src: str, path: str) -> str:
    if "context.palette" not in src or "smart_nest_palette.dart" in src:
        return src
    if "package:smartnest/" in src:
        line = "import 'package:smartnest/core/theme/smart_nest_palette.dart';\n"
    else:
        target = os.path.join(LIB, "core", "theme", "smart_nest_palette.dart")
        rel = os.path.relpath(target, os.path.dirname(path)).replace("\\", "/")
        line = f"import '{rel}';\n"
    match = list(re.finditer(r"^import .+;\n", src, flags=re.M))
    if not match:
        return line + src
    last = match[-1]
    return src[: last.end()] + line + src[last.end() :]


def drop_unused_color_import(src: str) -> str:
    if "AppColors." in src:
        return src
    return re.sub(r"^import ['\"].*app_colors\.dart['\"];\n", "", src, flags=re.M)


def process_screen(path: str, src: str) -> str:
    original = src
    for old, new in TOKEN_MAP:
        src = src.replace(old, new)
    src = replace_white_surfaces(src)
    if src == original:
        return src
    src = strip_invalid_const(src)
    src = add_import(src, path)
    src = drop_unused_color_import(src)
    return src


def main() -> None:
    theme_dir = os.path.join(LIB, "core", "theme")
    for name in (
        "app_text_styles.dart",
        "auth_text_styles.dart",
        "teacher_text_styles.dart",
        "admin_text_styles.dart",
    ):
        path = os.path.join(theme_dir, name)
        with open(path, encoding="utf-8") as handle:
            src = handle.read()
        updated = transform_text_styles(src)
        if updated != src:
            with open(path, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(updated)
            print("text", name)

    for dirpath, _, filenames in os.walk(LIB):
        for name in filenames:
            if not name.endswith(".dart"):
                continue
            path = os.path.join(dirpath, name)
            if skip_file(path):
                continue
            with open(path, encoding="utf-8") as handle:
                src = handle.read()
            updated = process_screen(path, src)
            if updated != src:
                with open(path, "w", encoding="utf-8", newline="\n") as handle:
                    handle.write(updated)
                print("screen", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
