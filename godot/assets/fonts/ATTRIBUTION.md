# Fonts

| File | Font | License | Source | SHA-256 |
|---|---|---|---|---|
| `Fredoka-Variable.ttf` | Fredoka (variable: wdth, wght), Copyright 2016 The Fredoka Project Authors | SIL Open Font License 1.1 (`OFL.txt`) | `https://github.com/google/fonts/raw/main/ofl/fredoka/Fredoka%5Bwdth,wght%5D.ttf`, downloaded 2026-12-17 by Claude | 2ba02e68b152868aef9ba28e24b3648c7d457fe6f25c761f2c2c53fb61a73fc8 |

Chosen by Rui on 2026-12-17 from a side-by-side sample (`evidence/a10-fonts/font-compare.png`, Fredoka vs
Baloo 2). Rui's reason: *(to be written by Rui)*. The font is used unmodified.

A10 run 7 uses it through two FontVariation resources written by hand, which set only the `wght` axis:
`fredoka_body.tres` (500, the project's `gui/theme/custom_font`) and `fredoka_heading.tres` (600, the
title, the screen headings and the result banner).
