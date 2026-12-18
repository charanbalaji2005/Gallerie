const http = require('node:http');
const { Pool } = require('pg');
const origin = new URL(process.env.RENDER_EXTERNAL_URL || 'http://localhost:8080').origin;
const url = new URL(process.env.DATABASE_URL);
if (url.username !== 'gallerie_web') throw Error('Use the read-only gallery login');
url.search = '';
const db = new Pool({
  connectionString: url.href, max: 4, connectionTimeoutMillis: 15000,
  ssl: {rejectUnauthorized: true, servername: url.hostname}
});
db.on('error', e => console.error('Connection closed', e.code));
const visible = "status='published' and added<=to_char(now() at time zone 'Asia/Kolkata','YYYY-MM-DD')";
http.createServer(async (req, res) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  if (!['GET','HEAD'].includes(req.method)) return res.writeHead(405).end();
  const path = req.url.split('?')[0];
  if (path === '/health') return res.end('ok');
  try {
    if (path === '/catalog.json' || path === '/') {
      const {rows} = await db.query(`select key,name,artist,date,museum,page,credit,series,rights,added,rgb,
        width::text,height::text,tags,description,sha256 from gallerie.pictures where ${visible} order by added desc,key`);
      for(const item of rows) {
        item.photo = origin + '/photos/' + item.key + '.jpg?v=' + item.sha256;
        item.page ||= item.photo;
        item.name = item.name.trim() || 'Untitled';
        item.series = item.series.trim() || 'Unsorted';
      }
      return res.writeHead(200,{'Content-Type':'application/json','Cache-Control':'no-cache'}).end(JSON.stringify(rows));
    }
    const match = /^\/photos\/([\w-]{1,150})\.jpg$/.exec(path);
    if(match) {
      const {rows:[picture]} = await db.query('select image,sha256 from gallerie.pictures where key=$1 and '+visible,[match[1]]);
      if(picture) {
        const etag = '"' + picture.sha256 + '"';
        res.setHeader('ETag',etag);
        res.setHeader('Cache-Control','no-cache');
        if(req.headers['if-none-match']===etag) return res.writeHead(304).end();
        return res.writeHead(200,{'Content-Type':'image/jpeg'}).end(picture.image);
      }
    }
    res.writeHead(404).end();
  } catch(e) {
    console.error('Gallery request failed',e.code);
    res.writeHead(503).end('Gallery temporarily unavailable');
  }
}).listen(Number(process.env.PORT || 8080),'0.0.0.0');
