#!/usr/bin/env python3
"""
iTerm2-zh: Content-aware NIB patcher for iTerm2 Chinese localization.

Unlike position-based patching, this script matches strings by content,
making it resilient across iTerm2 version updates.
"""

import json
import os
import sys
import struct

try:
    from nibarchive import NIBArchiveParser, NIBValueType
except ImportError:
    print("Error: nibarchive not installed. Run: pip install nibarchive")
    sys.exit(1)


def extract_strings(nib_path: str) -> list[tuple[int, str, str]]:
    """Extract (obj_idx, key_name, string_content) from a NIB file."""
    parser = NIBArchiveParser()
    with open(nib_path, "rb") as f:
        nib = parser.parse(f)

    results = []
    for obj_idx, obj in enumerate(nib.objects):
        for val in nib.get_object_values(obj):
            key_name = nib.keys[val.key_index].name
            if val.type == NIBValueType.DATA and isinstance(val.data, bytes):
                try:
                    text = val.data.decode("utf-8")
                    if text:
                        results.append((obj_idx, key_name, text))
                except UnicodeDecodeError:
                    pass
    return results


def encode_varint(value: int) -> bytes:
    """Encode varint using NIBArchive convention (high bit = last byte)."""
    if value < 0x80:
        return bytes([value | 0x80])

    result = bytearray()
    while value > 0:
        byte = value & 0x7F
        value >>= 7
        if value == 0:
            byte |= 0x80
        result.append(byte)
    return bytes(result)


def serialize_nib(nib) -> bytes:
    """Serialize a NIBArchive back to binary format."""
    objects_buf = bytearray()
    for obj in nib.objects:
        objects_buf += encode_varint(obj.class_name_index)
        objects_buf += encode_varint(obj.values_index)
        objects_buf += encode_varint(obj.value_count)

    keys_buf = bytearray()
    for key in nib.keys:
        key_bytes = key.name.encode("utf-8")
        keys_buf += encode_varint(len(key_bytes))
        keys_buf += key_bytes

    values_buf = bytearray()
    for val in nib.values:
        values_buf += encode_varint(val.key_index)

        vtype = val.type
        if vtype == NIBValueType.NIBARCHIVE:
            vtype = NIBValueType.DATA
            nested_data = serialize_nib(val.data)
            values_buf += bytes([vtype.value])
            values_buf += encode_varint(len(nested_data))
            values_buf += nested_data
            continue

        values_buf += bytes([vtype.value])

        if vtype == NIBValueType.INT8:
            values_buf += bytes([val.data & 0xFF])
        elif vtype == NIBValueType.INT16:
            values_buf += struct.pack("<h", val.data)
        elif vtype == NIBValueType.INT32:
            values_buf += struct.pack("<i", val.data)
        elif vtype == NIBValueType.INT64:
            values_buf += struct.pack("<q", val.data)
        elif vtype in (NIBValueType.BOOL_TRUE, NIBValueType.BOOL_FALSE, NIBValueType.NIL):
            pass
        elif vtype == NIBValueType.FLOAT:
            values_buf += struct.pack("<f", val.data)
        elif vtype == NIBValueType.DOUBLE:
            values_buf += struct.pack("<d", val.data)
        elif vtype == NIBValueType.DATA:
            if isinstance(val.data, bytes):
                values_buf += encode_varint(len(val.data))
                values_buf += val.data
            elif isinstance(val.data, list):
                if len(val.data) == 2:
                    packed = bytes([0x07]) + struct.pack("<dd", *val.data)
                elif len(val.data) == 4:
                    packed = bytes([0x07]) + struct.pack("<dddd", *val.data)
                else:
                    packed = bytes(val.data)
                values_buf += encode_varint(len(packed))
                values_buf += packed
            else:
                values_buf += encode_varint(0)
        elif vtype == NIBValueType.OBJECT_REF:
            values_buf += struct.pack("<i", val.data)

    classnames_buf = bytearray()
    for cn in nib.class_names:
        name_bytes = cn.name.encode("utf-8") + b"\x00"
        classnames_buf += encode_varint(len(name_bytes))
        classnames_buf += encode_varint(cn.extras_count)
        classnames_buf += struct.pack(f"<{'i' * cn.extras_count}", *cn.extras)
        classnames_buf += name_bytes

    header_size = 50
    offset_objects = header_size
    offset_keys = offset_objects + len(objects_buf)
    offset_values = offset_keys + len(keys_buf)
    offset_classnames = offset_values + len(values_buf)

    header = bytearray()
    header += b"NIBArchive"
    header += struct.pack(
        "<iiiiiiiiii",
        nib.header.unknown_1,
        nib.header.unknown_2,
        len(nib.objects),
        offset_objects,
        len(nib.keys),
        offset_keys,
        len(nib.values),
        offset_values,
        len(nib.class_names),
        offset_classnames,
    )

    return bytes(header) + bytes(objects_buf) + bytes(keys_buf) + bytes(values_buf) + bytes(classnames_buf)


def build_translation_map(
    old_nib_path: str,
    new_nib_path: str,
    translations: dict[str, str],
) -> dict[str, str]:
    """
    Build a translation map for the new NIB by matching string content.

    This is the core innovation: instead of relying on object indices
    (which change between versions), we match by the actual English text.
    """
    old_strings = extract_strings(old_nib_path)
    new_strings = extract_strings(new_nib_path)

    old_map = {(o, k): t for o, k, t in old_strings}

    new_by_text: dict[str, list[tuple[int, str]]] = {}
    for o, k, t in new_strings:
        new_by_text.setdefault(t, []).append((o, k))

    new_trans: dict[str, str] = {}
    used_new: set[str] = set()

    for old_key, chinese in translations.items():
        parts = old_key.split(".", 1)
        oid = int(parts[0])
        kn = parts[1]
        old_eng = old_map.get((oid, kn))
        if not old_eng:
            continue

        # Strategy 1: same position, same content (fast path)
        new_eng_at_pos = None
        for o, k, t in new_strings:
            if o == oid and k == kn:
                new_eng_at_pos = t
                break
        if new_eng_at_pos == old_eng:
            nk = f"{oid}.{kn}"
            if nk not in used_new:
                new_trans[nk] = chinese
                used_new.add(nk)
                continue

        # Strategy 2: content match (cross-version)
        if old_eng in new_by_text:
            for o, k in new_by_text[old_eng]:
                nk = f"{o}.{k}"
                if nk not in used_new:
                    new_trans[nk] = chinese
                    used_new.add(nk)
                    break

    return new_trans


def patch_nib(nib_path: str, translations: dict[str, str], output_path: str) -> int:
    """Apply translations to a NIB file. Returns number of strings patched."""
    parser = NIBArchiveParser()
    with open(nib_path, "rb") as f:
        nib = parser.parse(f)

    trans_lookup: dict[tuple[int, str], str] = {}
    for k, v in translations.items():
        parts = k.split(".", 1)
        trans_lookup[(int(parts[0]), parts[1])] = v

    patched = 0
    for obj_idx, obj in enumerate(nib.objects):
        for val in nib.get_object_values(obj):
            key_name = nib.keys[val.key_index].name
            lookup_key = (obj_idx, key_name)

            if lookup_key in trans_lookup and val.type == NIBValueType.DATA:
                if isinstance(val.data, bytes):
                    val.data = trans_lookup[lookup_key].encode("utf-8")
                    patched += 1

    output = serialize_nib(nib)
    with open(output_path, "wb") as f:
        f.write(output)

    return patched


def main():
    if len(sys.argv) < 4:
        print(f"Usage: {sys.argv[0]} <original.nib> <translated.nib> <translations.json>")
        print("  original.nib:     NIB from the version that matches translations.json")
        print("  translated.nib:   NIB from the target version to patch")
        print("  translations.json: Translation data (old position -> Chinese)")
        sys.exit(1)

    old_nib = sys.argv[1]
    new_nib = sys.argv[2]
    trans_path = sys.argv[3]

    with open(trans_path) as f:
        translations = json.load(f)

    # Flatten: all nib translations into one dict for this nib
    nib_name = os.path.basename(old_nib)
    nib_trans = translations.get(nib_name, {})
    if not nib_trans:
        print(f"No translations found for {nib_name}")
        sys.exit(0)

    new_trans = build_translation_map(old_nib, new_nib, nib_trans)
    count = patch_nib(new_nib, new_trans, new_nib)
    print(f"Patched {count} strings in {nib_name}")


if __name__ == "__main__":
    main()
