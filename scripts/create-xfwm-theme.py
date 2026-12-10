#!/usr/bin/env python3
import ast
import json
import re
import sys
from pathlib import Path


SCALE_NUMERATOR = 3
SCALE_DENOMINATOR = 2
XPM_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')


def scale_xpm(source: Path, target: Path) -> None:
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
        scale_xpm(source, target_dir / source.name)
    (target_dir / "themerc").write_bytes((source_dir / "themerc").read_bytes())
    print(f"Created 1.5x XFWM theme with {len(xpm_files)} XPM assets at {target_dir}")


if __name__ == "__main__":
    main()
