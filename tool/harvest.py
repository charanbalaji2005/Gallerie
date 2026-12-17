"""Collect open images directly from institutional services. Python 3.11+."""
import csv, json, io, concurrent.futures, urllib.request, pathlib, sys, random, datetime
from urllib.parse import urlparse
out = pathlib.Path(sys.argv[1] if len(sys.argv)>1 else 'assets')
(out/'photos').mkdir(exist_ok=True,parents=True)
csv.field_size_limit(10**7)
def fetch(url):
    if urlparse(url).scheme!='https': raise ValueError(url)
    return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0 (compatible; MyWallsGallery/1.0)'}),timeout=65)
def get(url):
    with fetch(url) as f: return json.load(f)
def record(key,title,artist,date,source,link,credit,url,group,license='CC0'):
    return dict(key=key,name=title,artist=artist or 'Unrecorded',date=date or 'Undated',museum=source,
        page=link,credit=credit or source,photo=url,series=group,rights=license)
def met():
    for n in [436535,437133,436121,45434,436105,437984,436965,437112,436532,436801,436528,436529]:
        try:
            a=get(f'https://collectionapi.metmuseum.org/public/collection/v1/objects/{n}')
            if a['isPublicDomain'] and a['primaryImageSmall']:
                yield record(f'm{n}',a['title'],a['artistDisplayName'],a['objectDate'],'The Met',a['objectURL'],a['creditLine'],a['primaryImageSmall'],'Painted hours')
        except Exception as e: print(n,e)
def chicago():
    for n in [9,11,16,19,22,23,27992,28560]:
        try:
            a=get(f'https://raw.githubusercontent.com/art-institute-of-chicago/api-data/main/json/artworks/{n}.json') if n<30 else get(f'https://api.artic.edu/api/v1/artworks/{n}')['data']
            if a['is_public_domain'] and a['image_id']:
                yield record(f'a{n}',a['title'],a['artist_title'],a['date_display'],'Art Institute of Chicago',f'https://www.artic.edu/artworks/{n}',a['credit_line'],f"https://www.artic.edu/iiif/2/{a['image_id']}/full/1686,/0/default.jpg",'Slow light')
        except Exception as e: print(n,e)
def cleveland():
    for a in get('https://openaccess-api.clevelandart.org/api/artworks/?cc0=1&has_image=1&type=Painting&limit=18')['data']:
        if a['share_license_status']=='CC0' and a.get('images',{}).get('web'):
            yield record('c'+str(a['id']),a['title'],', '.join(c['description'] for c in a['creators']),a['creation_date'],'Cleveland Museum of Art',a['url'],a['creditline'],a['images']['web']['url'],'Quiet rooms')
def nasa():
    # Reviewed US government Apollo crew photographs only. No third-party feeds.
    for n,crew in [('AS17-148-22727','Apollo 17'),('AS08-14-2383','Apollo 8'),('AS11-44-6552','Apollo 11')]:
        try:
            for entry in get('https://images-api.nasa.gov/search?nasa_id='+n)['collection']['items']:
                a=entry['data'][0]
                if a['nasa_id'].upper()!=n or a['center']!='JSC' or a['media_type']!='image': continue
                if any(t in str(a).lower() for t in ('copyright','©','getty')): continue
                pic=next(l['href'] for l in entry['links'] if l['rel']=='preview')
                yield record(n,a['title'],crew+' crew',a['date_created'][:10],'NASA','https://images.nasa.gov/details/'+a['nasa_id'],'NASA / '+crew,pic.replace('~thumb','~medium'),'Beyond blue','Public domain (US)')
        except Exception as e: print(n,e)
def national():
    def rows(file):
        with fetch('https://raw.githubusercontent.com/NationalGalleryOfArt/opendata/main/data/'+file+'.csv') as f:
            yield from csv.DictReader(io.TextIOWrapper(f,encoding='utf-8-sig'))
    gallery={}
    for a in rows('objects'):
        if a['classification']=='Painting' and int(a['endyear'] or 9999)<1900:
            gallery[a['objectid']]=a
    for p in rows('published_images'):
        k=p['depictstmsobjectid']
        if k in gallery and p['openaccess'].lower() in ['1','true','t','yes'] and int(p['height'])>int(p['width']):
            a=gallery.pop(k)
            yield record('g'+k,a['title'],a['attribution'],a['displaydate'],'National Gallery of Art',f'https://www.nga.gov/artworks/{k}',a['creditline'],p['iiifurl']+'/full/1200,/0/default.jpg','Gilded air','Public domain')
def rijksmuseum():
    # A fixed record: the Rijksmuseum painting on the app's start page.
    yield record('rSK-A-175','The Floating Feather',"Melchior d'Hondecoeter",'c. 1680','Rijksmuseum','https://www.rijksmuseum.nl/en/collection/SK-A-175','Rijksmuseum, Amsterdam','https://upload.wikimedia.org/wikipedia/commons/c/c9/Een_pelikaan_en_ander_gevogelte_bij_een_waterbassin%2C_bekend_als_%E2%80%98Het_drijvend_veertje%E2%80%99_Rijksmuseum_SK-A-175.jpeg','Old Masters','Public domain')
def collect(provider):
    found=[]
    try:
        for a in provider():
            if len(found)>=6: break
            try:
                if not a['page'].startswith('https://'): continue
                with fetch(a['photo']) as f: data=f.read(12000000)
                if not data.startswith(b'\xff\xd8') or not data.rstrip().endswith(b'\xff\xd9'): continue
                (out/'photos'/(a['key']+'.jpg')).write_bytes(data)
                found.append(a)
            except Exception as e: print(a['key'],e)
    except Exception as e: print(provider.__name__,e)
    print(provider.__name__,len(found),flush=True)
    return found
with concurrent.futures.ThreadPoolExecutor(6) as pool:
    groups=list(pool.map(collect,[met,chicago,cleveland,nasa,national,rijksmuseum]))
works=sum(groups,[])
if len(works)<3: raise SystemExit('Insufficient verified images')
random.Random(datetime.date.today().isocalendar()[:2].__str__()).shuffle(works)
(out/'catalog.json').write_text(json.dumps(works,ensure_ascii=False,indent=2),encoding='utf8')

