#!/usr/bin/env python3
import ast
import json
import re
import sys
from pathlib import Path


SCALE_NUMERATOR = 3
SCALE_DENOMINATOR = 2
XPM_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')
MACOS_BUTTONS = {
    "close": ("#FF6058", "#D94B45", "#FFA19A", "#5C1F19"),
    "hide": ("#FEBC2E", "#D49A1B", "#FFE18A", "#63440C"),
    "maximize": ("#28C840", "#1FA334", "#7CE790", "#0E4E1A"),
}
PRESSED_BUTTONS = {
    "close": ("#E24F48", "#C5413B", "#F07872", "#5C1F19"),
    "hide": ("#E5A91F", "#B98715", "#F6C84B", "#63440C"),
    "maximize": ("#22AA36", "#17852A", "#5FCF70", "#0E4E1A"),
}
INACTIVE_BUTTON = ("#B8BEC4", "#8E959C", "#DEE2E5", "#626970")


def scale_xpm(source: Path, target: Path) -> tuple[int, int]:
    text = source.read_text(encoding="utf-8")
    values = [ast.literal_eval(f'"{value}"') for value in XPM_STRING.findall(text)]
    if not values:
        raise ValueError(f"No XPM strings found in {source}")

    header = values[0].split()
    if len(header) < 4:
        raise ValueError(f"Invalid XPM header in {source}")

    width, height, color_count, chars_per_pixel = map(int, header[:4])
    output_width = (width * SCALE_NUMERATOR + SCALE_DENOMINATOR - 1) // SCALE_DENOMINATOR
    output_height = (height * SCALE_NUMERATOR + SCALE_DENOMINATOR - 1) // SCALE_DENOMINATOR
    color_start = 1
    row_start = color_start + color_count
    rows = values[row_start:row_start + height]
    # The built-in menu-state XPMs omit their final border row.
    if len(rows) == height - 1 and rows and all(
        len(row) == width * chars_per_pixel for row in rows
    ):
        rows.append(rows[-1])
    if len(rows) != height or any(len(row) != width * chars_per_pixel for row in rows):
        raise ValueError(f"Invalid XPM pixel data in {source}")

    scaled_rows = []
    for y in range(output_height):
        source_row = rows[min(y * SCALE_DENOMINATOR // SCALE_NUMERATOR, height - 1)]
        scaled_rows.append(
            "".join(
                source_row[
                    min(x * SCALE_DENOMINATOR // SCALE_NUMERATOR, width - 1)
                    * chars_per_pixel:
                    (min(x * SCALE_DENOMINATOR // SCALE_NUMERATOR, width - 1) + 1)
                    * chars_per_pixel
                ]
                for x in range(output_width)
            )
        )

    header[0] = str(output_width)
    header[1] = str(output_height)
    output_values = [
        " ".join(header),
        *values[color_start:row_start],
        *scaled_rows,
        *values[row_start + height:],
    ]
    output = "/* XPM */\nstatic char * scaled_xfwm[] = {\n"
    output += ",\n".join(json.dumps(value) for value in output_values)
    output += "\n};\n"
    target.write_text(output, encoding="ascii")
    return output_width, output_height


def has_control_mark(control: str, state: str, dx: int, dy: int, radius: int) -> bool:
    if "prelight" not in state and "pressed" not in state:
        return False

    if control == "close":
        return (
            2 <= abs(dx) <= round(radius * 0.48)
            and abs(abs(dx) - abs(dy)) <= 1
        )

    if control == "hide":
        return abs(dy) <= 1 and abs(dx) <= round(radius * 0.48)

    if "toggled" in state:
        half = max(3, round(radius * 0.3))
        for offset in (-2, 2):
            relative_x = dx - offset
            relative_y = dy - offset
            if (
                abs(relative_x) <= half
                and abs(relative_y) <= half
                and (
                    abs(abs(relative_x) - half) <= 1
                    or abs(abs(relative_y) - half) <= 1
                )
            ):
                return True
        return False

    half = max(3, round(radius * 0.38))
    return (
        (abs(abs(dx) - half) <= 1 or abs(abs(dy) - half) <= 1)
        and abs(dx) <= half
        and abs(dy) <= half
    )


def write_macos_button(
    target: Path, control: str, state: str, width: int, height: int
) -> None:
    inactive = "inactive" in state
    pressed = "pressed" in state
    if inactive:
        colors = INACTIVE_BUTTON
    elif pressed:
        colors = PRESSED_BUTTONS[control]
    else:
        colors = MACOS_BUTTONS[control]
    fill, border, highlight, icon = colors
    center_x = width // 2
    center_y = height // 2
    radius = max(4, round(min(width, height) * 0.27))
    rows = []

    for y in range(height):
        row = []
        for x in range(width):
            dx = x - center_x
            dy = y - center_y
            distance_squared = dx * dx + dy * dy
            if distance_squared > radius * radius:
                pixel = " "
            elif has_control_mark(control, state, dx, dy, radius):
                pixel = "#"
            elif distance_squared >= (radius - 1.5) ** 2:
                pixel = "@"
            elif dy < -radius * 0.35 and abs(dx) < radius * 0.55:
                pixel = "+"
            else:
                pixel = "."
            row.append(pixel)
        rows.append("".join(row))

    colors_xpm = [
        "  c None",
        f"@ c {border}",
        f". c {fill}",
        f"+ c {highlight}",
        f"# c {icon}",
    ]
    values = [f"{width} {height} {len(colors_xpm)} 1", *colors_xpm, *rows]
    output = "/* XPM */\nstatic char * macos_button[] = {\n"
    output += ",\n".join(json.dumps(value) for value in values)
    output += "\n};\n"
    target.write_text(output, encoding="ascii")


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("usage: create-xfwm-theme.py SOURCE_XFWM_DIR TARGET_XFWM_DIR")

    source_dir = Path(sys.argv[1])
    target_dir = Path(sys.argv[2])
    xpm_files = sorted(source_dir.glob("*.xpm"))
    if not xpm_files or not (source_dir / "themerc").is_file():
        raise SystemExit(f"Incomplete XFWM theme source: {source_dir}")

    target_dir.mkdir(parents=True, exist_ok=True)
    for source in xpm_files:
        target = target_dir / source.name
        width, height = scale_xpm(source, target)
        control = source.stem.split("-", 1)[0]
        if control in MACOS_BUTTONS:
            state = source.stem[len(control):].lstrip("-")
            write_macos_button(target, control, state, width, height)
    (target_dir / "themerc").write_bytes((source_dir / "themerc").read_bytes())
    print(
        f"Created 1.5x macOS-style XFWM theme with {len(xpm_files)} XPM assets "
        f"at {target_dir}"
    )


if __name__ == "__main__":
    main()
