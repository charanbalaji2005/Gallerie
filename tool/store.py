"""Keep the gallery's pictures in Postgres (Neon).

  python tool/store.py push [folder]           save new pictures and update existing ones
  python tool/store.py push [folder] --new     save only pictures the database does not have
  python tool/store.py export <folder> <url>   write catalog.json and photos/ for GitHub Pages
  python tool/store.py list                    show what is stored

Reads DATABASE_URL from the environment or from .env. Everything lives in the
"gallerie" schema; no other schema is read or changed. The app never connects to
the database: it downloads what "export" publishes. Needs: pip install -r tool/requirements.txt
"""
import datetime, hashlib, io, json, os, pathlib, sys
from PIL import Image
import psycopg

ROOT = pathlib.Path(__file__).resolve().parent.parent
FIELDS = ['key', 'name', 'artist', 'date', 'museum', 'page', 'credit', 'photo', 'series', 'rights', 'added', 'rgb']
OPEN = {'CC0', 'Public domain', 'Public domain (US)'}
SCHEMA = """
create schema if not exists gallerie;
create table if not exists gallerie.pictures (
  key text primary key check (key ~ '^[a-zA-Z0-9_-]+$'),
  name text not null, artist text not null, date text not null, museum text not null,
  page text not null check (page like 'https://%'),
  credit text not null,
  photo text not null check (photo like 'https://%'),
  series text not null,
  rights text not null check (rights in ('CC0', 'Public domain', 'Public domain (US)')),
  added text not null, rgb text not null,
  width int not null, height int not null,
  sha256 text not null,
  image bytea not null,
  updated_at timestamptz not null default now()
);
"""


def database_url():
    if os.environ.get('DATABASE_URL'):
        return os.environ['DATABASE_URL']
    env = ROOT / '.env'
    if env.exists():
        for line in env.read_text(encoding='utf8').splitlines():
            if line.startswith('DATABASE_URL='):
                return line.split('=', 1)[1].strip()
    raise SystemExit('Set DATABASE_URL, or put it in .env')


def connect():
    return psycopg.connect(database_url(), connect_timeout=30)


def push(folder, only_new):
    works = json.loads((folder / 'catalog.json').read_text(encoding='utf8'))
    today = datetime.date.today().isoformat()
    columns = FIELDS + ['width', 'height', 'sha256', 'image']
    changes = ', '.join(f'{c} = excluded.{c}' for c in columns if c != 'key')
    clash = 'do nothing' if only_new else f'do update set {changes}, updated_at = now()'
    sql = (f"insert into gallerie.pictures ({', '.join(columns)}) values ({', '.join(['%s'] * len(columns))}) "
           f'on conflict (key) {clash}')
    saved = 0
    with connect() as db:
        # A publishing role may write pictures without being allowed to create tables.
        if db.execute("select to_regclass('gallerie.pictures')").fetchone()[0] is None:
            db.execute(SCHEMA)
        for work in works:
            if work['rights'] not in OPEN:
                raise SystemExit(f"{work['key']}: rights are {work['rights']!r}, not open")
            # The start page has sharper copies of some pictures. Prefer those.
            sharp = ROOT / 'assets/start' / f"{work['key']}.jpg"
            data = (sharp if sharp.exists() else folder / 'photos' / f"{work['key']}.jpg").read_bytes()
            with Image.open(io.BytesIO(data)) as image:
                width, height = image.size
                average = image.convert('RGB').resize((1, 1), Image.Resampling.BOX).getpixel((0, 0))
            row = {'added': today, 'rgb': '%02x%02x%02x' % average, **work,
                   'width': width, 'height': height, 'sha256': hashlib.sha256(data).hexdigest(), 'image': data}
            saved += db.execute(sql, [row[c] for c in columns]).rowcount
    print(f'{saved} of {len(works)} pictures saved')


def export(folder, url):
    if not url.startswith('https://'):
        raise SystemExit('The address must start with https://')
    (folder / 'photos').mkdir(parents=True, exist_ok=True)
    works = []
    with connect() as db, db.cursor(name='pictures') as rows:
        rows.itersize = 10  # a few pictures in memory at a time
        rows.execute(f"select {', '.join(FIELDS)}, sha256, image from gallerie.pictures order by added desc, key")
        for *values, digest, data in rows:
            work = dict(zip(FIELDS, values))
            if hashlib.sha256(data).hexdigest() != digest:
                raise SystemExit(f"{work['key']}: the stored picture is damaged")
            (folder / 'photos' / f"{work['key']}.jpg").write_bytes(data)
            works.append({**work, 'photo': f"{url.rstrip('/')}/photos/{work['key']}.jpg"})
    if len(works) < 3:
        raise SystemExit('Too few pictures in the database to publish')
    (folder / 'catalog.json').write_text(json.dumps(works, ensure_ascii=False, indent=2), encoding='utf8')
    print(f'{len(works)} pictures written to {folder}')


def show():
    with connect() as db:
        for row in db.execute('select key, width, height, length(image) / 1024, name from gallerie.pictures order by key'):
            print('%-16s %5d x %-5d %5d KB  %s' % row)
        print(db.execute("select count(*) || ' pictures, ' || pg_size_pretty(pg_total_relation_size('gallerie.pictures')) "
                         'from gallerie.pictures').fetchone()[0])


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--new']
    match args:
        case ['push']: push(ROOT / 'assets', '--new' in sys.argv)
        case ['push', folder]: push(pathlib.Path(folder), '--new' in sys.argv)
        case ['export', folder, url]: export(pathlib.Path(folder), url)
        case ['list']: show()
        case _: raise SystemExit(__doc__)
