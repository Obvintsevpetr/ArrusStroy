#!/usr/bin/env python3
"""Собирает игру в один самодостаточный index.html (Three.js + код игры внутри)."""
import pathlib
d = pathlib.Path(__file__).parent
t = (d / 'src/template.html').read_text(encoding='utf-8')
t = t.replace('/*THREE*/', (d / 'src/three.min.js').read_text(encoding='utf-8'), 1)
t = t.replace('/*GAME*/', (d / 'src/game.js').read_text(encoding='utf-8'), 1)
(d / 'index.html').write_text(t, encoding='utf-8')
print('index.html', len(t) // 1024, 'KB')
