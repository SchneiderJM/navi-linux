#!/usr/bin/env python3
"""Small ALSA control helper for Navi audio initialization.

Uses libasound through ctypes so BYTES controls (TAS2563 calibration data) and
regular mixer controls can be read/written by name without depending on fragile
simple-mixer name parsing in amixer.
"""
from __future__ import annotations

import ctypes
import ctypes.util
import os
import re
import subprocess


SNDRV_CTL_ELEM_IFACE_MIXER = 2
SNDRV_CTL_ELEM_TYPE_BOOLEAN = 1
SNDRV_CTL_ELEM_TYPE_INTEGER = 2
SNDRV_CTL_ELEM_TYPE_ENUMERATED = 3
SNDRV_CTL_ELEM_TYPE_BYTES = 4
SNDRV_CTL_ELEM_TYPE_IEC958 = 5
SNDRV_CTL_ELEM_TYPE_INTEGER64 = 6


class AlsaError(RuntimeError):
    pass


def _load_libasound():
    name = ctypes.util.find_library("asound") or "libasound.so.2"
    lib = ctypes.CDLL(name, use_errno=True)
    p = ctypes.c_void_p
    pp = ctypes.POINTER(ctypes.c_void_p)

    lib.snd_strerror.argtypes = [ctypes.c_int]
    lib.snd_strerror.restype = ctypes.c_char_p
    lib.snd_ctl_open.argtypes = [pp, ctypes.c_char_p, ctypes.c_int]
    lib.snd_ctl_open.restype = ctypes.c_int
    lib.snd_ctl_close.argtypes = [p]
    lib.snd_ctl_close.restype = ctypes.c_int

    lib.snd_ctl_elem_id_malloc.argtypes = [pp]
    lib.snd_ctl_elem_id_malloc.restype = ctypes.c_int
    lib.snd_ctl_elem_id_free.argtypes = [p]
    lib.snd_ctl_elem_id_set_interface.argtypes = [p, ctypes.c_int]
    lib.snd_ctl_elem_id_set_name.argtypes = [p, ctypes.c_char_p]
    lib.snd_ctl_elem_id_set_index.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_id_set_device.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_id_set_subdevice.argtypes = [p, ctypes.c_uint]

    lib.snd_ctl_elem_info_malloc.argtypes = [pp]
    lib.snd_ctl_elem_info_malloc.restype = ctypes.c_int
    lib.snd_ctl_elem_info_free.argtypes = [p]
    lib.snd_ctl_elem_info_set_id.argtypes = [p, p]
    lib.snd_ctl_elem_info.argtypes = [p, p]
    lib.snd_ctl_elem_info.restype = ctypes.c_int
    lib.snd_ctl_elem_info_get_type.argtypes = [p]
    lib.snd_ctl_elem_info_get_type.restype = ctypes.c_int
    lib.snd_ctl_elem_info_get_count.argtypes = [p]
    lib.snd_ctl_elem_info_get_count.restype = ctypes.c_uint
    lib.snd_ctl_elem_info_get_items.argtypes = [p]
    lib.snd_ctl_elem_info_get_items.restype = ctypes.c_uint
    lib.snd_ctl_elem_info_set_item.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_info_get_item_name.argtypes = [p]
    lib.snd_ctl_elem_info_get_item_name.restype = ctypes.c_char_p

    lib.snd_ctl_elem_value_malloc.argtypes = [pp]
    lib.snd_ctl_elem_value_malloc.restype = ctypes.c_int
    lib.snd_ctl_elem_value_free.argtypes = [p]
    lib.snd_ctl_elem_value_set_id.argtypes = [p, p]
    lib.snd_ctl_elem_read.argtypes = [p, p]
    lib.snd_ctl_elem_read.restype = ctypes.c_int
    lib.snd_ctl_elem_write.argtypes = [p, p]
    lib.snd_ctl_elem_write.restype = ctypes.c_int
    lib.snd_ctl_elem_value_set_boolean.argtypes = [p, ctypes.c_uint, ctypes.c_long]
    lib.snd_ctl_elem_value_set_integer.argtypes = [p, ctypes.c_uint, ctypes.c_long]
    lib.snd_ctl_elem_value_set_enumerated.argtypes = [p, ctypes.c_uint, ctypes.c_uint]
    lib.snd_ctl_elem_value_set_byte.argtypes = [p, ctypes.c_uint, ctypes.c_ubyte]
    lib.snd_ctl_elem_value_get_boolean.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_value_get_boolean.restype = ctypes.c_int
    lib.snd_ctl_elem_value_get_integer.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_value_get_integer.restype = ctypes.c_long
    lib.snd_ctl_elem_value_get_enumerated.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_value_get_enumerated.restype = ctypes.c_uint
    lib.snd_ctl_elem_value_get_byte.argtypes = [p, ctypes.c_uint]
    lib.snd_ctl_elem_value_get_byte.restype = ctypes.c_ubyte
    return lib


lib = _load_libasound()


def _strerror(rc: int) -> str:
    s = lib.snd_strerror(rc)
    return s.decode() if s else f"error {rc}"


def find_card(preferred: int | None = None) -> int:
    """Find the Navi MT8196 Tas2563/Rt5682s sound card number."""
    if preferred is not None:
        if os.path.exists(f"/proc/asound/card{preferred}"):
            return preferred
        raise AlsaError(f"sound card {preferred} not found")
    try:
        with open("/proc/asound/cards", "r", encoding="utf-8") as f:
            cards = f.read().splitlines()
    except OSError as e:
        raise AlsaError(f"cannot read /proc/asound/cards: {e}") from e
    candidates = []
    for line in cards:
        m = re.match(r"\s*(\d+)\s+\[([^\]]+)\]:\s*(.*)", line)
        if m:
            num = int(m.group(1))
            ident = m.group(2)
            desc = m.group(3)
            if "mt8196" in ident.lower() or "tas2563" in desc.lower():
                candidates.append(num)
    if candidates:
        return candidates[0]
    # Fallback only if a single card exists (keeps local testing convenient).
    if len([l for l in cards if re.match(r"\s*\d+\s+\[", l)]) == 1:
        for line in cards:
            m = re.match(r"\s*(\d+)\s+\[", line)
            if m:
                return int(m.group(1))
    raise AlsaError("Navi MT8196 sound card not found in /proc/asound/cards")


class AlsaCtl:
    def __init__(self, card: int):
        self.card = card
        self.ctl = ctypes.c_void_p()
        rc = lib.snd_ctl_open(ctypes.byref(self.ctl), f"hw:{card}".encode(), 0)
        if rc < 0:
            raise AlsaError(f"snd_ctl_open(hw:{card}): {_strerror(rc)}")

    def close(self):
        if getattr(self, "ctl", None):
            lib.snd_ctl_close(self.ctl)
            self.ctl = ctypes.c_void_p()

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()

    def _id(self, name: str):
        idp = ctypes.c_void_p()
        rc = lib.snd_ctl_elem_id_malloc(ctypes.byref(idp))
        if rc < 0:
            raise AlsaError(f"id_malloc: {_strerror(rc)}")
        lib.snd_ctl_elem_id_set_interface(idp, SNDRV_CTL_ELEM_IFACE_MIXER)
        lib.snd_ctl_elem_id_set_name(idp, name.encode())
        lib.snd_ctl_elem_id_set_index(idp, 0)
        lib.snd_ctl_elem_id_set_device(idp, 0)
        lib.snd_ctl_elem_id_set_subdevice(idp, 0)
        return idp

    def info(self, name: str):
        idp = self._id(name)
        infop = ctypes.c_void_p()
        try:
            rc = lib.snd_ctl_elem_info_malloc(ctypes.byref(infop))
            if rc < 0:
                raise AlsaError(f"info_malloc: {_strerror(rc)}")
            lib.snd_ctl_elem_info_set_id(infop, idp)
            rc = lib.snd_ctl_elem_info(self.ctl, infop)
            if rc < 0:
                raise AlsaError(f"control {name!r}: {_strerror(rc)}")
            typ = lib.snd_ctl_elem_info_get_type(infop)
            cnt = lib.snd_ctl_elem_info_get_count(infop)
            info = {"type": typ, "count": cnt, "items": []}
            if typ == SNDRV_CTL_ELEM_TYPE_ENUMERATED:
                for i in range(lib.snd_ctl_elem_info_get_items(infop)):
                    lib.snd_ctl_elem_info_set_item(infop, i)
                    raw = lib.snd_ctl_elem_info_get_item_name(infop)
                    info["items"].append(raw.decode(errors="replace") if raw else "")
            return info
        finally:
            if infop:
                lib.snd_ctl_elem_info_free(infop)
            lib.snd_ctl_elem_id_free(idp)

    def has(self, name: str) -> bool:
        try:
            self.info(name)
            return True
        except AlsaError:
            return False

    def read(self, name: str):
        info = self.info(name)
        idp = self._id(name)
        val = ctypes.c_void_p()
        try:
            rc = lib.snd_ctl_elem_value_malloc(ctypes.byref(val))
            if rc < 0:
                raise AlsaError(f"value_malloc: {_strerror(rc)}")
            lib.snd_ctl_elem_value_set_id(val, idp)
            rc = lib.snd_ctl_elem_read(self.ctl, val)
            if rc < 0:
                raise AlsaError(f"read {name!r}: {_strerror(rc)}")
            typ = info["type"]
            count = info["count"]
            if typ == SNDRV_CTL_ELEM_TYPE_BYTES:
                return bytes(lib.snd_ctl_elem_value_get_byte(val, i) for i in range(count))
            if typ == SNDRV_CTL_ELEM_TYPE_BOOLEAN:
                return [bool(lib.snd_ctl_elem_value_get_boolean(val, i)) for i in range(count)]
            if typ == SNDRV_CTL_ELEM_TYPE_INTEGER:
                return [int(lib.snd_ctl_elem_value_get_integer(val, i)) for i in range(count)]
            if typ == SNDRV_CTL_ELEM_TYPE_ENUMERATED:
                return [int(lib.snd_ctl_elem_value_get_enumerated(val, i)) for i in range(count)]
            raise AlsaError(f"unsupported read type {typ} for {name!r}")
        finally:
            if val:
                lib.snd_ctl_elem_value_free(val)
            lib.snd_ctl_elem_id_free(idp)

    def write(self, name: str, values):
        info = self.info(name)
        typ = info["type"]
        count = info["count"]
        idp = self._id(name)
        val = ctypes.c_void_p()
        try:
            rc = lib.snd_ctl_elem_value_malloc(ctypes.byref(val))
            if rc < 0:
                raise AlsaError(f"value_malloc: {_strerror(rc)}")
            lib.snd_ctl_elem_value_set_id(val, idp)
            if typ == SNDRV_CTL_ELEM_TYPE_BYTES:
                data = bytes(values)
                if len(data) != count:
                    raise AlsaError(f"{name!r}: expected {count} bytes, got {len(data)}")
                for i, b in enumerate(data):
                    lib.snd_ctl_elem_value_set_byte(val, i, b)
            elif typ == SNDRV_CTL_ELEM_TYPE_BOOLEAN:
                if isinstance(values, (bool, int)):
                    vals = [bool(values)] * count
                else:
                    vals = [bool(v) for v in values]
                if len(vals) != count:
                    raise AlsaError(f"{name!r}: expected {count} values, got {len(vals)}")
                for i, v in enumerate(vals):
                    lib.snd_ctl_elem_value_set_boolean(val, i, 1 if v else 0)
            elif typ == SNDRV_CTL_ELEM_TYPE_INTEGER:
                if isinstance(values, int):
                    vals = [values] * count
                else:
                    vals = [int(v) for v in values]
                if len(vals) != count:
                    raise AlsaError(f"{name!r}: expected {count} values, got {len(vals)}")
                for i, v in enumerate(vals):
                    lib.snd_ctl_elem_value_set_integer(val, i, v)
            elif typ == SNDRV_CTL_ELEM_TYPE_ENUMERATED:
                if isinstance(values, int):
                    vals = [values] * count
                else:
                    vals = [int(v) for v in values]
                if len(vals) != count:
                    raise AlsaError(f"{name!r}: expected {count} values, got {len(vals)}")
                for i, v in enumerate(vals):
                    lib.snd_ctl_elem_value_set_enumerated(val, i, v)
            else:
                raise AlsaError(f"unsupported write type {typ} for {name!r}")
            rc = lib.snd_ctl_elem_write(self.ctl, val)
            if rc < 0:
                raise AlsaError(f"write {name!r}: {_strerror(rc)}")
        finally:
            if val:
                lib.snd_ctl_elem_value_free(val)
            lib.snd_ctl_elem_id_free(idp)


def list_control_names(card: int) -> list[str]:
    """List mixer control names using amixer (only used for route cleanup)."""
    try:
        out = subprocess.check_output(
            ["amixer", "-c", str(card), "controls"],
            stderr=subprocess.DEVNULL,
            text=True,
        )
    except (OSError, subprocess.CalledProcessError):
        return []
    return re.findall(r"name='([^']+)'", out)
