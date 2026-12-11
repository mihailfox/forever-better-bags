#!/usr/bin/env python3
"""Validate a WoW addon TOC and optionally build a clean ZIP package."""

from __future__ import annotations

import argparse
import re
import sys
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path, PurePosixPath

REQUIRED_METADATA = ("Interface", "Title", "Version", "SavedVariables")
EXPECTED_SAVED_VARIABLE = "ForeverBetterBagsDB"
EXPECTED_FIRST_FILE = "Core.lua"
ADDON_FOLDER = "ForeverBetterBags"
EXPECTED_BINDINGS = (
    "FBB_TOGGLE_ITEM_LOCK",
    "FBB_TOGGLE_ITEM_TRASH",
    "FBB_TOGGLE_ITEM_BANK",
)


class TocValidationError(Exception):
    """Raised when the addon manifest is inconsistent."""


def parse_toc(toc_path: Path) -> tuple[dict[str, str], list[str]]:
    metadata: dict[str, str] = {}
    files: list[str] = []
    try:
        lines = toc_path.read_text(encoding="utf-8-sig").splitlines()
    except OSError as exc:
        raise TocValidationError(f"Cannot read {toc_path}: {exc}") from exc

    for line_number, raw_line in enumerate(lines, start=1):
        line = raw_line.strip()
        if not line or line.startswith("#"):
            if line.startswith("##"):
                key, separator, value = line[2:].partition(":")
                if not separator or not key.strip():
                    raise TocValidationError(
                        f"{toc_path}:{line_number}: malformed metadata line"
                    )
                key = key.strip()
                if key in metadata:
                    raise TocValidationError(
                        f"{toc_path}:{line_number}: duplicate metadata key {key!r}"
                    )
                metadata[key] = value.strip()
            continue

        normalized = line.replace("\\", "/")
        manifest_path = PurePosixPath(normalized)
        if manifest_path.is_absolute() or ".." in manifest_path.parts:
            raise TocValidationError(
                f"{toc_path}:{line_number}: unsafe manifest path {line!r}"
            )
        files.append(normalized.removeprefix("./"))

    return metadata, files


def validate_bindings(bindings_path: Path) -> None:
    try:
        bindings_root = ET.parse(bindings_path).getroot()
    except ET.ParseError as exc:
        raise TocValidationError(f"Invalid Bindings.xml: {exc}") from exc

    if bindings_root.tag != "Bindings":
        raise TocValidationError("Bindings.xml must have a Bindings root element")

    bindings = bindings_root.findall("Binding")
    binding_names = []
    for index, binding in enumerate(bindings):
        name = binding.get("name")
        if not name or name in binding_names or not (binding.text or "").strip():
            raise TocValidationError(
                "Bindings.xml contains an unnamed, duplicate or empty binding"
            )
        binding_names.append(name)

        if binding.get("category") != "ADDONS":
            raise TocValidationError(
                f"Binding {name} must use category='ADDONS' on the Forever client"
            )

        expected_header = "FBB" if index == 0 else None
        if binding.get("header") != expected_header:
            raise TocValidationError(
                "The Better Bags header must be declared once on the first binding"
            )

    if tuple(binding_names) != EXPECTED_BINDINGS:
        raise TocValidationError(
            "Bindings.xml must define exactly the three Better Bags item-state shortcuts"
        )


def validate_toc(toc_path: Path) -> list[str]:
    if not toc_path.is_file():
        raise TocValidationError(f"TOC file does not exist: {toc_path}")

    metadata, files = parse_toc(toc_path)
    root = toc_path.resolve().parent
    missing = [key for key in REQUIRED_METADATA if not metadata.get(key)]
    if missing:
        raise TocValidationError("Missing metadata: " + ", ".join(missing))

    if not re.fullmatch(r"\d+(?:\s*,\s*\d+)*", metadata["Interface"]):
        raise TocValidationError(f"Invalid Interface metadata: {metadata['Interface']!r}")
    if EXPECTED_SAVED_VARIABLE not in metadata["SavedVariables"].split():
        raise TocValidationError(f"SavedVariables must include {EXPECTED_SAVED_VARIABLE}")
    if not re.fullmatch(r"\d+\.\d+\.\d+", metadata["Version"]):
        raise TocValidationError(f"Invalid semantic version: {metadata['Version']!r}")
    if not files:
        raise TocValidationError("TOC does not reference any files")
    if files[0] != EXPECTED_FIRST_FILE:
        raise TocValidationError(f"{EXPECTED_FIRST_FILE} must be the first TOC file entry")
    if len({entry.casefold() for entry in files}) != len(files):
        raise TocValidationError("Duplicate TOC file entries")

    bindings_path = root / "Bindings.xml"
    if not bindings_path.is_file():
        raise TocValidationError("Bindings.xml is missing")
    validate_bindings(bindings_path)

    for entry in files:
        candidate = (root / Path(*PurePosixPath(entry).parts)).resolve()
        try:
            candidate.relative_to(root)
        except ValueError as exc:
            raise TocValidationError(f"Manifest entry escapes addon directory: {entry!r}") from exc
        if not candidate.is_file():
            raise TocValidationError(f"Referenced file does not exist: {entry}")

    manifest_lua = {
        entry.casefold() for entry in files
        if PurePosixPath(entry).suffix.lower() == ".lua"
    }
    unreferenced = sorted(
        path.name for path in root.glob("*.lua")
        if not path.name.startswith(".") and path.name.casefold() not in manifest_lua
    )
    if unreferenced:
        raise TocValidationError("Top-level Lua files missing from TOC: " + ", ".join(unreferenced))

    return files


def build_package(toc_path: Path, files: list[str], output_path: Path) -> None:
    root = toc_path.resolve().parent
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        archive.write(toc_path, f"{ADDON_FOLDER}/{toc_path.name}")
        for entry in files:
            source = root / Path(*PurePosixPath(entry).parts)
            archive.write(source, f"{ADDON_FOLDER}/{entry}")
        archive.write(root / "Bindings.xml", f"{ADDON_FOLDER}/Bindings.xml")
        corrupt_member = archive.testzip()
        if corrupt_member is not None:
            raise TocValidationError(f"Generated ZIP failed integrity check at {corrupt_member}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--toc", type=Path, default=Path("ForeverBetterBags.toc"))
    parser.add_argument("--package-output", type=Path)
    args = parser.parse_args()
    try:
        files = validate_toc(args.toc)
        print(f"TOC validation passed: {args.toc} ({len(files)} referenced files)")
        if args.package_output:
            build_package(args.toc, files, args.package_output)
            print(f"Addon package created: {args.package_output}")
    except TocValidationError as exc:
        print(f"TOC validation failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
