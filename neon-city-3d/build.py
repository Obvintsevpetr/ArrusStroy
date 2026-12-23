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
# artifact variant: body content only (the artifact host adds the document skeleton); no PeerJS (WebRTC is blocked there)
a = (d / 'src/template.html').read_text(encoding='utf-8')
head_end = a.index('</head>')
head = a[:head_end]
title = head[head.index('<title>'):head.index('</title>') + 8]
style = head[head.index('<style>'):head.index('</style>') + 8]
body = a[a.index('<body>') + 6:a.index('</body>')]
body = body.replace('<script>/*PEER*/</script>\n', '')
art = title + '\n<meta name="claude:viewport-fit-sides" content="cover">\n' + style + body
art = art.replace('/*THREE*/', (d / 'src/three.min.js').read_text(encoding='utf-8'), 1).replace('/*GAME*/', game, 1)
(d / 'build/artifact.html').write_text(art, encoding='utf-8')
print('index.html', len(t) // 1024, 'KB from', len(parts), 'modules')
