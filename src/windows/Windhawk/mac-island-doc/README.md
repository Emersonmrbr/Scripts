# Mac Island & Dock: local fork (multiple network adapters)

Local fork of the Windhawk mod **Mac Island & Dock** (`mac-island-dock`, by caliberda), based on
upstream **3.4.0**. The fork lets the Control center's *Wi-Fi / network* bubble work with more than
one Wi-Fi adapter, and show one row per physical network cable.

- Spec, plan and tasks: [specs/001-multi-adapter-network-bubble/](../../../../specs/001-multi-adapter-network-bubble/)
- Discovery notes: [Mac-island-dock-multi-adapter-discovery.md](Mac-island-dock-multi-adapter-discovery.md)
- Source: [mod.wh.cpp](mod.wh.cpp) (single file)

## Build and test

Windhawk mods are compiled and tested only in Windhawk (constitution, principle VI):

1. Windhawk → the forked mod → **Edit** → paste `mod.wh.cpp` → **Compile**.
2. **Exit editing mode**. To see the logs (`Wi-Fi adapters: N, using "..."`): mod → **Details** →
   **Advanced** → **Debug logging** = **Mod logs** → **Show log output**.
3. Run the scenarios in [quickstart.md](../../../../specs/001-multi-adapter-network-bubble/quickstart.md).

The upstream file is at the size limit of Windhawk's 32-bit compiler. If a stage no longer
compiles, keep its diff in `patches/` for the upstream issue (plan B).

## Patches for upstream

[patches/](patches/) holds one diff per stage against upstream `mac-island-dock.wh.cpp` 3.4.0,
without the fork's renamed header, to attach to an issue in `ramensoftware/windhawk-mods`:

- `01-wifi-adapters.patch`: several Wi-Fi adapters (stage 1).
- `02-network-cables.patch`: one row per network cable (stage 2, applies after 01).

Apply with `git apply` from the folder holding `mac-island-dock.wh.cpp`.

## Footprint

| Stage | Lines | Bytes | Compiles in Windhawk 1.7.3 |
| --- | --- | --- | --- |
| Base 3.4.0 | 163,752 | 9,133,191 | yes (T002) |
| Stage 1: Wi-Fi adapters | 163,893 (+141) | 9,138,971 (+5,780) | yes (T016) |
| Stage 2: cables | 163,903 (+10) | 9,139,542 (+571) | yes (T023) |

Keep the upstream brace style: reformatting the file (e.g. format-on-save) adds ~71 KB.
