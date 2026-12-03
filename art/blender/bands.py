"""Material families per tier band (1..6) for each naming line."""
import cabinet as cb

_cache = {}


def _get(key, make):
    if key not in _cache:
        _cache[key] = make()
    return _cache[key]


def reset():
    _cache.clear()


METAL = [
    ("copper", lambda: cb.metal("b_copper", (0.82, 0.4, 0.24), 0.32)),
    ("bronze", lambda: cb.metal("b_bronze", (0.66, 0.42, 0.18), 0.3)),
    ("iron", lambda: cb.metal("b_iron", (0.34, 0.34, 0.35), 0.5, 0.2)),
    ("steel", lambda: cb.metal("b_steel", (0.74, 0.75, 0.77), 0.2)),
    ("watered", lambda: cb.watered_steel("b_watered")),
    ("wootz", lambda: cb.watered_steel("b_wootz", base=(0.55, 0.55, 0.58), dark=(0.16, 0.16, 0.18), scale=34)),
]
TRIM = [
    ("t_bronze", lambda: cb.metal("t_bronze", (0.6, 0.38, 0.16), 0.35)),
    ("t_iron", lambda: cb.metal("t_iron", (0.3, 0.3, 0.31), 0.45)),
    ("t_brass", lambda: cb.metal("t_brass", (0.86, 0.62, 0.27), 0.25)),
    ("t_brass2", lambda: cb.metal("t_brass2", (0.86, 0.62, 0.27), 0.2)),
    ("t_silver", lambda: cb.metal("t_silver", (0.92, 0.92, 0.94), 0.16)),
    ("t_gilt", lambda: cb.metal("t_gilt", (1.0, 0.76, 0.34), 0.16, 0.06)),
]
WOOD = [
    ("w_poplar", lambda: cb.wood("w_poplar", (0.42, 0.3, 0.15), (0.72, 0.56, 0.32))),
    ("w_pine", lambda: cb.wood("w_pine", (0.4, 0.24, 0.1), (0.72, 0.5, 0.25), ring_scale=5)),
    ("w_walnut", lambda: cb.wood("w_walnut", (0.09, 0.045, 0.02), (0.26, 0.14, 0.07))),
    ("w_cedar", lambda: cb.wood("w_cedar", (0.3, 0.11, 0.05), (0.58, 0.28, 0.12))),
    ("w_rosewood", lambda: cb.wood("w_rosewood", (0.12, 0.03, 0.02), (0.36, 0.1, 0.05), roughness=0.3, coat=0.5)),
    ("w_ebony", lambda: cb.wood("w_ebony", (0.012, 0.01, 0.009), (0.07, 0.05, 0.04), roughness=0.28, coat=0.6)),
]
TEXTILE = [
    ("c_linen", lambda: cb.cloth("c_linen", (0.7, 0.62, 0.48), 0.4)),
    ("c_wool", lambda: cb.cloth("c_wool", (0.38, 0.3, 0.22), 0.3)),
    ("c_tussar", lambda: cb.cloth("c_tussar", (0.62, 0.44, 0.16))),
    ("c_crimson", lambda: cb.cloth("c_crimson", (0.42, 0.04, 0.04))),
    ("c_indigo", lambda: cb.cloth("c_indigo", (0.05, 0.08, 0.28))),
    ("c_purple", lambda: cb.cloth("c_purple", (0.22, 0.04, 0.2))),
]
LEATHER = [
    ("l_rawhide", lambda: cb.leather("l_rawhide", (0.55, 0.38, 0.2))),
    ("l_ox", lambda: cb.leather("l_ox", (0.32, 0.17, 0.08))),
    ("l_buff", lambda: cb.leather("l_buff", (0.42, 0.28, 0.14))),
    ("l_morocco", lambda: cb.leather("l_morocco", (0.36, 0.06, 0.04))),
    ("l_shagreen", lambda: cb.leather("l_shagreen", (0.2, 0.26, 0.2))),
    ("l_gilt", lambda: cb.leather("l_gilt", (0.12, 0.04, 0.05))),
]
GLASS = [
    ("g_green", lambda: cb.solid("g_green", (0.5, 0.75, 0.45), 0.05, transmission=1)),
    ("g_clear", lambda: cb.solid("g_clear", (0.9, 0.95, 0.92), 0.02, transmission=1)),
    ("g_cobalt", lambda: cb.solid("g_cobalt", (0.15, 0.3, 0.9), 0.03, transmission=1)),
    ("g_amber", lambda: cb.solid("g_amber", (0.95, 0.6, 0.2), 0.03, transmission=1)),
    ("g_crystal", lambda: cb.solid("g_crystal", (0.97, 0.98, 1.0), 0.0, transmission=1, ior=1.55)),
    ("g_gilded", lambda: cb.solid("g_gilded", (0.98, 0.85, 0.6), 0.0, transmission=1, ior=1.55)),
]
CERAMIC = [
    ("k_earth", lambda: cb.solid("k_earth", (0.42, 0.2, 0.1), 0.75)),
    ("k_slip", lambda: cb.solid("k_slip", (0.78, 0.66, 0.48), 0.5, coat=0.3)),
    ("k_tin", lambda: cb.solid("k_tin", (0.88, 0.86, 0.8), 0.25, coat=0.5)),
    ("k_lustre", lambda: cb.solid("k_lustre", (0.72, 0.52, 0.22), 0.2, metallic=0.5, coat=0.6)),
    ("k_celadon", lambda: cb.solid("k_celadon", (0.45, 0.62, 0.52), 0.12, coat=0.8, sss=0.1)),
    ("k_blue", lambda: cb.solid("k_blue", (0.12, 0.2, 0.55), 0.1, coat=0.9)),
]
STONE = [
    ("s_mud", lambda: cb.solid("s_mud", (0.48, 0.34, 0.22), 0.9)),
    ("s_sand", lambda: cb.solid("s_sand", (0.72, 0.56, 0.36), 0.85)),
    ("s_granite", lambda: cb.solid("s_granite", (0.42, 0.41, 0.4), 0.7)),
    ("s_marble", lambda: cb.solid("s_marble", (0.88, 0.86, 0.82), 0.3, sss=0.1)),
    ("s_porphyry", lambda: cb.solid("s_porphyry", (0.38, 0.1, 0.1), 0.35)),
    ("s_imperial", lambda: cb.solid("s_imperial", (0.26, 0.08, 0.2), 0.25, coat=0.3)),
]
PAPER = [
    ("p_rag", lambda: cb.solid("p_rag", (0.78, 0.72, 0.58), 0.9)),
    ("p_hemp", lambda: cb.solid("p_hemp", (0.72, 0.64, 0.46), 0.9)),
    ("p_sized", lambda: cb.solid("p_sized", (0.86, 0.8, 0.64), 0.6)),
    ("p_marbled", lambda: cb.solid("p_marbled", (0.62, 0.5, 0.62), 0.5)),
    ("p_gold", lambda: cb.solid("p_gold", (0.9, 0.82, 0.6), 0.4, metallic=0.2)),
    ("p_folio", lambda: cb.solid("p_folio", (0.95, 0.9, 0.78), 0.4)),
]

LINES = {"metal": METAL, "wood": WOOD, "textile": TEXTILE, "leather": LEATHER, "glass": GLASS,
         "ceramic": CERAMIC, "stone": STONE, "paper": PAPER, "chart": PAPER, "dye": TEXTILE}


def mat(line, band):
    key, make = LINES.get(line, METAL)[max(1, min(6, band)) - 1]
    return _get(key, make)


def trim(band):
    key, make = TRIM[max(1, min(6, band)) - 1]
    return _get(key, make)


def named(key, make):
    return _get(key, make)
