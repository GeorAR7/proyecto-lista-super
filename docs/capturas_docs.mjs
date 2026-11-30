// Capturas de la web (estado inicial) con Edge headless vía Chrome DevTools Protocol.
// Requisitos: Node >= 22 (WebSocket nativo), Microsoft Edge y el servidor corriendo
// (swipl servidor.pl). Uso, desde la raíz del proyecto:
//   node docs/capturas_docs.mjs [dir_salida]        (por defecto docs/capturas)
// Otra ruta del navegador (Edge o Chrome): variable de entorno NAVEGADOR.
// Ojo: llama a /api/reiniciar al inicio y al final (deja el estado inicial).
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = process.argv[2] ?? join(dirname(fileURLToPath(import.meta.url)), 'capturas');
const PERFIL = mkdtempSync(join(tmpdir(), 'capturas-edge-'));
const NAVEGADOR = process.env.NAVEGADOR ?? 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const W = 1600, H = 1000, URL = 'http://localhost:8080';
mkdirSync(OUT, { recursive: true });
const edge = spawn(NAVEGADOR, [
  '--headless=new', '--remote-debugging-port=9334', `--user-data-dir=${PERFIL}`,
  `--window-size=${W},${H}`, 'about:blank']);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let ws;
for (let i = 0; i < 40 && !ws; i++) {
  await sleep(250);
  try {
    const p = (await (await fetch('http://127.0.0.1:9334/json')).json()).find((x) => x.type === 'page');
    if (p) ws = new WebSocket(p.webSocketDebuggerUrl);
  } catch {}
}
if (!ws) { console.error('No se pudo abrir el navegador en modo headless:', NAVEGADOR); edge.kill(); process.exit(1); }
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const pend = new Map(); const errores = [];
ws.addEventListener('message', (m) => {
  const d = JSON.parse(m.data);
  if (d.id && pend.has(d.id)) { pend.get(d.id)(d); pend.delete(d.id); }
  if (d.method === 'Runtime.exceptionThrown') errores.push(d.params.exceptionDetails.exception?.description);
});
const cdp = (method, params = {}) => new Promise((r) => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async (expr) => (await cdp('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;
const metricas = (alto) => cdp('Emulation.setDeviceMetricsOverride', { width: W, height: alto, deviceScaleFactor: 1, mobile: false });
// foto(nombre): 1600x1000. foto(nombre, true): altura completa de la página (el viewport se
// estira a la altura del documento para que no aparezca barra de desplazamiento).
const foto = async (nombre, completa = false) => {
  await ev('window.scrollTo(0,0)');
  let alto = H;
  if (completa) {
    alto = Math.max(H, await ev('document.documentElement.scrollHeight'));
    await metricas(alto); await sleep(300);
  }
  const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: W, height: alto, scale: 1 } });
  if (completa) await metricas(H);
  writeFileSync(join(OUT, nombre), Buffer.from(r.result.data, 'base64'));
  console.log('ok', nombre, `${W}x${alto}`);
};
const pestana = (t) => ev(`document.querySelector('[data-tab=${t}]').click()`);

await fetch(`${URL}/api/reiniciar`, { method: 'POST' });
await cdp('Runtime.enable'); await cdp('Page.enable');
await metricas(H);
await cdp('Page.navigate', { url: `${URL}/` });
await sleep(1500);

await pestana('despensa');    await sleep(300); await foto('01_despensa.png');
await pestana('recetas');     await sleep(300); await foto('02_recetas.png', true);
await pestana('lista');       await sleep(300); await foto('03_lista_compras.png', true);
await pestana('planeador');
await ev(`document.querySelector('#plan-n').value=3; document.querySelector('#plan-presupuesto').value=150;
          document.querySelector('#plan-max').value=5; document.querySelector('#form-planear').requestSubmit()`);
await sleep(800);                               await foto('04_planeador.png');
await pestana('sugerencias'); await sleep(300); await foto('05_sugerencias.png');
await pestana('despensa');
await ev(`document.querySelector('#consumir-producto').value='aceite'; document.querySelector('#consumir-cantidad').value=99999;
          document.querySelector('#form-consumir').requestSubmit()`);
await sleep(600);                               await foto('06_error_validacion.png');
console.log('aviso:', await ev(`document.querySelector('#aviso-texto').textContent`));
await ev(`document.querySelector('#aviso').hidden = true`);
await pestana('planeador');
await ev(`document.querySelector('#resultados-planeador article button').click()`);
await sleep(1000);                              await foto('07_lista_tras_usar_menu.png');
console.log('pestaña:', await ev(`document.querySelector('[aria-selected=true]').dataset.tab`),
            '| menú:', await ev(`document.querySelector('#menu-actual').textContent`),
            '|', await ev(`document.querySelector('.total')?.textContent`));

const r = await (await fetch(`${URL}/api/reiniciar`, { method: 'POST' })).json();
console.log('reiniciar:', r.ok, '| menú:', r.datos.menu.join(', '));
console.log('errores JS:', errores.length ? errores : 'ninguno');
ws.close(); edge.kill();
await sleep(500);
try { rmSync(PERFIL, { recursive: true, force: true }); } catch {}
process.exit(0);
