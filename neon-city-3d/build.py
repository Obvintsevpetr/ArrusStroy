#!/usr/bin/env python3
"""Собирает игру в один самодостаточный index.html (Three.js + код игры внутри)."""
import pathlib
d = pathlib.Path(__file__).parent
parts = sorted((d / 'src/js').glob('*.js'))
game = '"use strict";\n(() => {\n' + '\n'.join(p.read_text(encoding='utf-8') for p in parts) + '\n})();\n'
t = (d / 'src/template.html').read_text(encoding='utf-8')
t = t.replace('/*THREE*/', (d / 'src/three.min.js').read_text(encoding='utf-8'), 1)
t = t.replace('/*PEER*/', (d / 'src/peerjs.min.js').read_text(encoding='utf-8'), 1)
t = t.replace('/*GAME*/', game, 1)
(d / 'index.html').write_text(t, encoding='utf-8')
(d / 'build').mkdir(exist_ok=True)
(d / 'build/game.js').write_text(game, encoding='utf-8')
print('index.html', len(t) // 1024, 'KB from', len(parts), 'modules')
