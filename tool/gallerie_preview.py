from pathlib import Path
from base64 import b64encode
from zipfile import ZipFile
out=Path('previews/Gallerie')
icon=Path('previews/Gallerie.svg')
pages=['Today','Explore','Fit','Adjust','Style','Apply','Colors']
html="""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1"><title>Gallerie</title><style>body{background:#101115;color:#fcf5e8;margin:5vw;font-family:system-ui}h1{display:flex;gap:18px;align-items:center;font-size:36px}svg{width:76px;height:76px}article{display:grid;grid-template-columns:repeat(auto-fit,minmax(245px,1fr));gap:22px}img{width:100%;border-radius:22px;border:1px solid #38393d}h2{font-size:16px;color:#f4bb4f}section:target{grid-column:1/-1;max-width:440px;margin:auto}a{color:inherit;text-decoration:none}</style><h1>"""+icon.read_text()+'Gallerie</h1><article>'
with ZipFile(out/'Gallerie-screens.zip','w') as z:
 z.write(icon,icon.name)
 for name in pages:
  p=out/(name+'.png')
  z.write(p,p.name)
  html+=f'<section id="{name}"><h2>{name}</h2><a href="#{name}"><img alt="{name}" src="data:image/png;base64,{b64encode(p.read_bytes()).decode()}"></a></section>'
(out/'index.html').write_text(html+'</article></html>',encoding='utf8')
