"""Publish the local Flutter capture output as an offline HTML gallery."""
from pathlib import Path
from base64 import b64encode
from html import escape
import zipfile
root=Path('previews')
items=sorted(root.glob('[0-9][0-9]-*.png'))
effects=sorted(root.glob('f[0-9][0-9]-*.png'))
html="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>My Walls · Screens and effects</title>
<style>
*{box-sizing:border-box}body{background:#0a0b0f;color:#f5f5fa;font:16px system-ui;margin:0 auto;padding:4vw;max-width:1600px}
h1{font-size:clamp(40px,7vw,94px);margin:15px 0;letter-spacing:-.05em}h2{margin:48px 0 22px;font-size:28px}
p{color:#b3b9c7;line-height:1.65}a{color:#adc1ff;margin-right:24px}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(235px,100%),1fr));gap:28px 16px}
button{border:0;background:none;color:inherit;text-align:left;font:inherit;cursor:zoom-in;padding:0}img{width:100%;border-radius:20px;border:1px solid #292e3b;display:block;margin-bottom:12px}
button:hover img{border-color:#adc1ff}small{color:#9db4ff;letter-spacing:.15em}dialog{background:transparent;border:0;color:white;padding:0}dialog img{height:89vh;width:auto;max-width:92vw;object-fit:contain;cursor:zoom-out}dialog::backdrop{background:#060810ea}
</style><small>ANDROID &nbsp; / &nbsp; MY WALLS</small><h1>My Walls</h1><p>Flutter screen captures with example favorites. Select an image to enlarge it.</p>
<a href="#screens">App screens</a><a href="#effects">Effects</a>
<dialog onclick="this.close()"><img alt="Expanded capture"></dialog>"""
labels=['Home','Browse','Favorites','Picture viewer','Picture credits','Studio','Duotone','Adjust','Crop and fit','Lock preview','Home preview','Text and symbols','Apply','Presets','Rotation','Settings','Generator','Artwork sources','Privacy','Licenses','Color filter','Search','Export','Rotation interval']
for name,title,paths in [('screens','App screens',items),('effects','Filter comparisons',effects)]:
    html+=f'<h2 id="{name}">{title} · {len(paths)}</h2><section>'
    for i,path in enumerate(paths):
        label=labels[int(path.stem[:2])-1] if name=='screens' else path.stem.split('-',1)[1]
        data=b64encode(path.read_bytes()).decode()
        html+=f'<button><img loading="lazy" src="data:image/png;base64,{data}" alt="{escape(label)}"><small>{i+1:02}</small> &nbsp;{escape(label)}</button>'
    html+='</section>'
html+="""<script>const d=document.querySelector('dialog');document.querySelectorAll('button').forEach(b=>b.onclick=()=>{d.firstChild.src=b.firstChild.src;d.showModal()})</script></html>"""
(root/'My-Walls.html').write_text(html,encoding='utf8')
with zipfile.ZipFile(root/'My-Walls-PNG.zip','w') as z:
    for path in items+effects:z.write(path,path.name)
print(len(items),len(effects))
