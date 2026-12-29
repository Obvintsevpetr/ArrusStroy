#!/usr/bin/env python3
"""Собирает игру в один самодостаточный index.html (Three.js + код игры внутри)."""
import pathlib
d = pathlib.Path(__file__).parent
parts = sorted((d / 'src/js').glob('*.js'), key=lambda p: p.name)
game = '"use strict";\n(() => {\n' + '\n'.join(p.read_text(encoding='utf-8') for p in parts) + '\n})();\n'
t = (d / 'src/template.html').read_text(encoding='utf-8')
t = t.replace('/*THREE*/', (d / 'src/three.min.js').read_text(encoding='utf-8'), 1)
t = t.replace('/*PEER*/', (d / 'src/peerjs.min.js').read_text(encoding='utf-8'), 1)
t = t.replace('/*GAME*/', game, 1)
(d / 'index.html').write_text(t, encoding='utf-8')
(d / 'build').mkdir(exist_ok=True)
(d / 'build/game.js').write_text(game, encoding='utf-8')
# artifact variant: the same document without PeerJS (WebRTC is blocked there), plus the search description
SEARCH = ('Браузерная 3D-игра от первого лица с открытым миром «Неон-Сити»: сюжет из шести миссий, машины, танк, истребитель и гонка по кольцам, рыбалка, магазины с подробными товарами, заправки, все здания из блоков с обстановкой внутри и настоящим обрушением, заросший зеленью город, летающие машины, полёты на аэромобиле, дикая природа с высокой травой, мультиплеер — всё в одном мире. '
          'Здания разрушаются по кусочкам из гранатомёта, взрывчатки, кувалды и танка и могут рухнуть целиком. '
          'Горы, фьорд, море, стеклянные башни, облака; погода, смена дня и ночи, мокрый асфальт и отражения. First-person open-world sandbox with destructible voxel buildings.')
a = (d / 'src/template.html').read_text(encoding='utf-8').replace('<script>/*PEER*/</script>\n', '', 1)
assert '/*PEER*/' not in a
a = a.replace('</title>', '</title>\n<meta name="claude:search" content="' + SEARCH + '">\n<meta name="claude:viewport-fit-sides" content="cover">', 1)
a = a.replace(',viewport-fit=cover', '', 1)
art = a.replace('/*THREE*/', (d / 'src/three.min.js').read_text(encoding='utf-8'), 1).replace('/*GAME*/', game, 1)
(d / 'build/artifact.html').write_text(art, encoding='utf-8')
print('index.html', len(t) // 1024, 'KB from', len(parts), 'modules')
