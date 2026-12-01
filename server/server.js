// Servidor do placar web (sem dependências, só Node 18+).
//
//   App (controle)  --POST /api/placar-->  servidor  --SSE /events-->  TV (navegador)
//
// A TV só RECEBE o estado da partida; ela não tem botões nem envia nada.
// Quem altera o placar é apenas o app, que precisa do TOKEN (se configurado).
//
// Uso:  TOKEN=minhasenha PORT=3000 node server.js

const http = require('http');
const fs = require('fs');
const os = require('os');
const path = require('path');

const PORT = Number(process.env.PORT) || 3000;
const TOKEN = process.env.TOKEN || '';
const LIMITE_CORPO = 64 * 1024;

let estado = null; // último retrato da partida enviado pelo app
const telas = new Set(); // conexões SSE abertas (TVs)

const paginaTv = path.join(__dirname, 'public', 'index.html');

function cors(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
}

function json(res, codigo, corpo) {
  res.writeHead(codigo, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(corpo));
}

function autorizado(req) {
  if (!TOKEN) return true;
  return (req.headers.authorization || '') === `Bearer ${TOKEN}`;
}

function transmitir(retrato) {
  const msg = `data: ${JSON.stringify(retrato)}\n\n`;
  for (const t of telas) t.write(msg);
}

function lerCorpo(req) {
  return new Promise((resolve, reject) => {
    let tamanho = 0;
    const partes = [];
    req.on('data', (c) => {
      tamanho += c.length;
      if (tamanho > LIMITE_CORPO) {
        reject(new Error('grande'));
        req.destroy();
        return;
      }
      partes.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(partes).toString('utf8')));
    req.on('error', reject);
  });
}

function retratoValido(o) {
  return (
    o && typeof o === 'object' &&
    typeof o.esporte === 'string' &&
    o.timeA && o.timeB &&
    typeof o.timeA.nome === 'string' && typeof o.timeB.nome === 'string'
  );
}

const servidor = http.createServer(async (req, res) => {
  cors(res);
  const url = new URL(req.url, 'http://x');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    return res.end();
  }

  // ---- App envia o estado da partida
  if (url.pathname === '/api/placar' && req.method === 'POST') {
    if (!autorizado(req)) return json(res, 401, { erro: 'token inválido' });
    try {
      const retrato = JSON.parse(await lerCorpo(req));
      if (!retratoValido(retrato)) return json(res, 400, { erro: 'formato inválido' });
      estado = retrato;
      transmitir(estado);
      return json(res, 200, { ok: true, telas: telas.size });
    } catch (e) {
      return json(res, 400, { erro: 'JSON inválido ou grande demais' });
    }
  }

  // ---- Consulta o último estado (útil para testar no navegador)
  if (url.pathname === '/api/placar' && req.method === 'GET') {
    return json(res, 200, estado);
  }

  // ---- TV se conecta aqui e recebe cada atualização
  if (url.pathname === '/events' && req.method === 'GET') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      Connection: 'keep-alive',
      'X-Accel-Buffering': 'no',
    });
    res.write('retry: 2000\n\n');
    if (estado) res.write(`data: ${JSON.stringify(estado)}\n\n`);
    telas.add(res);
    const batida = setInterval(() => res.write(': batida\n\n'), 20000);
    req.on('close', () => {
      clearInterval(batida);
      telas.delete(res);
    });
    return;
  }

  if (url.pathname === '/health') return json(res, 200, { ok: true, telas: telas.size });

  // ---- Página do placar (a que vai na televisão)
  if (url.pathname === '/' || url.pathname === '/index.html') {
    fs.readFile(paginaTv, (err, dados) => {
      if (err) return json(res, 500, { erro: 'página não encontrada' });
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-cache' });
      res.end(dados);
    });
    return;
  }

  json(res, 404, { erro: 'não encontrado' });
});

servidor.listen(PORT, '0.0.0.0', () => {
  console.log('Placar web no ar.\n');
  console.log('  Abra na TV:');
  for (const lista of Object.values(os.networkInterfaces())) {
    for (const i of lista || []) {
      if (i.family === 'IPv4' && !i.internal) console.log(`    http://${i.address}:${PORT}/`);
    }
  }
  console.log('\n  No app (ícone de rede), use a URL:');
  console.log(`    http://<IP-acima>:${PORT}/api/placar`);
  console.log(TOKEN ? '  Token exigido (variável TOKEN).' : '  Sem token (defina TOKEN=... para proteger).');
});
