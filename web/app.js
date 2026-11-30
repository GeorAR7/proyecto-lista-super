// Interfaz: solo hace fetch y dibuja. Todo cálculo (costos, faltantes, filtros,
// orden, combinaciones) lo resuelve Prolog en el servidor.
'use strict';

const $ = (sel) => document.querySelector(sel);

// el('td', {class: 'num'}, 'texto', otroNodo): crea nodos sin innerHTML (evita inyección).
function el(etiqueta, atributos = {}, ...hijos) {
  const nodo = document.createElement(etiqueta);
  for (const [k, v] of Object.entries(atributos)) {
    if (k.startsWith('on')) nodo.addEventListener(k.slice(2), v);
    else if (k === 'disabled') nodo.disabled = v;
    else nodo.setAttribute(k, v);
  }
  for (const h of hijos) nodo.append(h);
  return nodo;
}

const bonito = (atomo) => String(atomo).replaceAll('_', ' ');
const consulta = (id, texto) => { $(id).textContent = `?- ${texto}.`; };

// GET si cuerpo es undefined; POST (con o sin cuerpo JSON) en otro caso.
async function api(ruta, cuerpo) {
  const opciones = cuerpo === undefined ? {} : { method: 'POST' };
  if (cuerpo) {
    opciones.headers = { 'Content-Type': 'application/json' };
    opciones.body = JSON.stringify(cuerpo);
  }
  let resp;
  try { resp = await fetch(ruta, opciones); }
  catch { throw new Error('No se pudo conectar con el servidor Prolog. ¿Está corriendo swipl servidor.pl?'); }
  const json = await resp.json().catch(() => null);
  if (!json || !json.ok) throw new Error(json?.error || `Error del servidor (HTTP ${resp.status})`);
  return json;
}

// ---------- Avisos ----------
function mostrarError(err) {
  $('#aviso-texto').textContent = err.message;
  $('#aviso').hidden = false;
}
let temporizadorExito;
function mostrarExito(texto) {
  $('#aviso').hidden = true;
  $('#exito').textContent = `?- ${texto}.   true.`;
  $('#exito').hidden = false;
  clearTimeout(temporizadorExito);
  temporizadorExito = setTimeout(() => { $('#exito').hidden = true; }, 4000);
}

// Ejecuta una acción POST, avisa y recarga los datos.
async function accion(ruta, cuerpo) {
  try {
    const r = await api(ruta, cuerpo);
    mostrarExito(r.consulta);
    await recargar();
    return true;
  } catch (e) { mostrarError(e); return false; }
}

// ---------- Pestañas ----------
function mostrarPestana(nombre) {
  document.querySelectorAll('[role=tab]').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.tab === nombre)));
  document.querySelectorAll('[role=tabpanel]').forEach((p) => { p.hidden = p.id !== nombre; });
}
document.querySelectorAll('[role=tab]').forEach((b) => b.addEventListener('click', () => mostrarPestana(b.dataset.tab)));

// ---------- Despensa ----------
function dibujarDespensa({ consulta: q, datos }) {
  consulta('#q-despensa', q);
  const cont = $('#tabla-despensa');
  cont.replaceChildren();
  if (datos.despensa.length === 0) { cont.append(el('p', { class: 'vacio' }, 'La despensa está vacía.')); }
  else {
    const filas = datos.despensa.map((d) => el('tr', {},
      el('td', {}, bonito(d.producto)),
      el('td', { class: 'num' }, String(d.cantidad)),
      el('td', {}, d.unidad),
      el('td', {}, bonito(d.pasillo)),
      el('td', {}, el('button', {
        type: 'button', class: 'btn btn-chico', 'aria-label': `Eliminar ${bonito(d.producto)}`,
        onclick: () => accion('/api/despensa/eliminar', { producto: d.producto }),
      }, 'Eliminar'))));
    cont.append(el('table', {},
      el('thead', {}, el('tr', {},
        el('th', {}, 'Producto'), el('th', { class: 'num' }, 'Cantidad'),
        el('th', {}, 'Unidad'), el('th', {}, 'Pasillo'), el('th', {}, ''))),
      el('tbody', {}, ...filas)));
  }
  // Consumir: solo lo que hay en la despensa (lista que ya mandó Prolog).
  llenarSelect('#consumir-producto', datos.despensa.map((d) => [d.producto, `${bonito(d.producto)} (${d.unidad})`]));
}

function llenarSelect(sel, opciones) {
  const s = $(sel);
  const previo = s.value;
  s.replaceChildren(...opciones.map(([valor, texto]) => el('option', { value: valor }, texto)));
  if (opciones.some(([v]) => v === previo)) s.value = previo;
}

function dibujarCatalogo({ datos }) {
  llenarSelect('#agregar-producto', datos.productos.map((p) => [p.nombre, `${bonito(p.nombre)} (${p.unidad})`]));
}

$('#form-agregar').addEventListener('submit', (ev) => {
  ev.preventDefault();
  accion('/api/despensa/agregar', { producto: $('#agregar-producto').value, cantidad: Number($('#agregar-cantidad').value) });
});
$('#form-consumir').addEventListener('submit', (ev) => {
  ev.preventDefault();
  accion('/api/despensa/consumir', { producto: $('#consumir-producto').value, cantidad: Number($('#consumir-cantidad').value) });
});

// ---------- Recetas y menú ----------

function dibujarRecetas({ consulta: q, datos }, menu) {
  consulta('#q-recetas', q);
  $('#menu-actual').textContent = menu.length ? menu.map(bonito).join(', ') : '(vacío)';
  $('#tarjetas-recetas').replaceChildren(...datos.recetas.map((r) => {
    const insignias = el('div', { class: 'insignias' });
    if (r.puede_preparar) insignias.append(el('span', { class: 'insignia insignia-ok' }, 'Se puede preparar'));
    else insignias.append(el('span', { class: 'insignia insignia-falta' }, `Le falta: ${r.faltantes.map((f) => f.texto).join(', ')}`));
    if (r.en_menu) insignias.append(el('span', { class: 'insignia insignia-menu' }, 'En el menú'));
    return el('article', { class: 'tarjeta' },
      el('h3', {}, bonito(r.nombre)),
      insignias,
      el('ul', {}, ...r.ingredientes.map((i) => el('li', {}, i.texto))),
      el('div', { class: 'botones' },
        r.en_menu
          ? el('button', { type: 'button', class: 'btn', onclick: () => accion('/api/menu/quitar', { receta: r.nombre }) }, 'Quitar del menú')
          : el('button', { type: 'button', class: 'btn', onclick: () => accion('/api/menu/agregar', { receta: r.nombre }) }, 'Agregar al menú'),
        el('button', {
          type: 'button', class: 'btn btn-primario', disabled: !r.puede_preparar,
          title: r.puede_preparar ? '' : 'Faltan ingredientes',
          onclick: () => accion('/api/cocinar', { receta: r.nombre }),
        }, 'Cocinar')));
  }));
}

// ---------- Lista de compras ----------
function dibujarLista({ consulta: q, datos }) {
  consulta('#q-lista', q);
  const cont = $('#contenido-lista');
  cont.replaceChildren();
  if (datos.pasillos.length === 0) {
    cont.append(el('p', { class: 'vacio tarjeta' }, 'No hace falta comprar nada.'));
    return;
  }
  for (const pa of datos.pasillos) {
    const filas = pa.productos.map((p) => el('tr', {},
      el('td', {}, p.texto),
      el('td', {}, p.paquetes.map((k) => `${k.n} × ${k.descripcion}`).join(' + ')),
      el('td', { class: 'num' }, `$${p.costo}`)));
    cont.append(el('div', { class: 'pasillo' },
      el('h3', {}, bonito(pa.pasillo)),
      el('table', { class: 'compras' },
        el('colgroup', {}, el('col', { class: 'c-prod' }), el('col'), el('col', { class: 'c-costo' })),
        el('thead', {}, el('tr', {},
          el('th', {}, 'Hay que comprar'),
          el('th', {}, 'Paquetes sugeridos'), el('th', { class: 'num' }, 'Costo'))),
        el('tbody', {}, ...filas))));
  }
  cont.append(el('p', { class: 'total' }, `Total: $${datos.total}`));
}

// ---------- Planeador ----------
$('#form-planear').addEventListener('submit', async (ev) => {
  ev.preventDefault();
  const cont = $('#resultados-planeador');
  try {
    const r = await api('/api/planear', {
      n: Number($('#plan-n').value),
      presupuesto: Number($('#plan-presupuesto').value),
      max: Number($('#plan-max').value),
    });
    $('#aviso').hidden = true;
    consulta('#q-planeador', r.consulta);
    if (r.datos.menus.length === 0) {
      cont.replaceChildren(el('p', { class: 'vacio tarjeta' }, 'Ningún menú cabe en ese presupuesto.'));
      return;
    }
    cont.replaceChildren(...r.datos.menus.map((m) => el('article', { class: 'tarjeta' },
      el('p', { class: 'costo-menu' }, `$${m.costo}`),
      el('ul', {}, ...m.recetas.map((x) => el('li', {}, bonito(x)))),
      el('button', {
        type: 'button', class: 'btn btn-primario',
        onclick: async () => {
          if (await accion('/api/menu/reemplazar', { recetas: m.recetas })) mostrarPestana('lista');
        },
      }, 'Usar este menú'))));
  } catch (e) { mostrarError(e); }
});

// ---------- Sugerencias ----------
function dibujarSugerencias({ consulta: q, datos }) {
  consulta('#q-sugerencias', q);
  const puede = datos.puede_preparar.map((r) => el('li', {}, bonito(r)));
  const casi = datos.casi_puede.map((c) => el('li', {}, `${bonito(c.receta)} — compra ${bonito(c.producto)}`));
  $('#lista-puede').replaceChildren(...(puede.length ? puede : [el('li', {}, 'Ninguna por ahora')]));
  $('#lista-casi').replaceChildren(...(casi.length ? casi : [el('li', {}, 'Ninguna por ahora')]));
}

// ---------- Reiniciar (confirmación dentro de la página) ----------
$('#btn-reiniciar').addEventListener('click', () => { $('#confirmar-reinicio').hidden = false; $('#btn-reiniciar-no').focus(); });
$('#btn-reiniciar-no').addEventListener('click', () => { $('#confirmar-reinicio').hidden = true; });
$('#btn-reiniciar-si').addEventListener('click', async () => {
  $('#confirmar-reinicio').hidden = true;
  await accion('/api/reiniciar', null);
});
$('#aviso-cerrar').addEventListener('click', () => { $('#aviso').hidden = true; });

// ---------- Carga ----------
async function recargar() {
  try {
    const [estado, recetas, lista, sugerencias] = await Promise.all([
      api('/api/estado'), api('/api/recetas'), api('/api/lista'), api('/api/sugerencias'),
    ]);
    dibujarDespensa(estado);
    dibujarRecetas(recetas, estado.datos.menu);
    dibujarLista(lista);
    dibujarSugerencias(sugerencias);
  } catch (e) { mostrarError(e); }
}

(async () => {
  try { dibujarCatalogo(await api('/api/catalogo')); } catch (e) { mostrarError(e); }
  await recargar();
})();
