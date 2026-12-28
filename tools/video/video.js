// Dibuja el video cuadro a cuadro. dibujar(t) depende solo de t, así que cada proceso puede hacer su parte.
import { LARGO, CORTO } from './guion.js';

const vertical = new URLSearchParams(location.search).has('vertical');
const W = vertical ? 1080 : 1920, H = vertical ? 1920 : 1080;
const PULSO = 60 / 112;
const C = {
  tinta: '#1B1F1D', tintaSuave: '#3A423E', apoyo: '#56605B', fondo: '#F4F5F2', blanco: '#FFFFFF', borde: '#D7DBD8', linea: '#B4BBB6',
  marca: '#1F4FD1', marcaClara: '#8FB0FF', noche: '#1B1F1D', asfalto: '#262B28', apoyoNoche: '#AAB4AE',
  verde: '#2F7D43', verdeFondo: '#E6F4EA', labrado: '#6FCF87', amarillo: '#B7791F', rojo: '#C2410C',
};
const lienzo = document.getElementById('c');
lienzo.width = W; lienzo.height = H;
const x = lienzo.getContext('2d', { alpha: false });

const acotar = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const sale = (t) => 1 - (1 - acotar(t)) ** 4; // llega rápido y frena
const entra = (t) => acotar(t) ** 3;
const suave = (t) => { t = acotar(t); return t < 0.5 ? 4 * t ** 3 : 1 - (-2 * t + 2) ** 3 / 2; };
const mezcla = (a, b, t) => a + (b - a) * t;
const letra = (peso, px, familia = 'Inter') => `${peso} ${px}px ${familia === 'Inter' ? 'Inter' : '"Space Grotesk"'}`;

// ---- Imágenes ------------------------------------------------------------------------------------------------------------------
const cache = new Map();
async function cuadro(clip, n) {
  const k = `${clip}/${String(n).padStart(4, '0')}`;
  let i = cache.get(k);
  if (!i) {
    i = await createImageBitmap(await (await fetch(`/clips/${k}.jpg`)).blob());
    cache.set(k, i);
    if (cache.size > 48) { const [v, im] = cache.entries().next().value; cache.delete(v); im.close(); }
  }
  return i;
}
const json = async (u) => (await fetch(u)).json();

// ---- Línea de tiempo -----------------------------------------------------------------------------------------------------------
const señales = []; // para la música: toques, cambios de escena
async function armar(guion) {
  let t = 0;
  const escenas = [];
  for (const g of guion) {
    const e = { ...g, t0: t };
    if (g.pasos) {
      const { pasos } = await json(`/clips/${g.clip}/pasos.json`);
      let a = 0.45;
      e.linea = pasos.map((p, i) => {
        const o = g.pasos[i] ?? {}, espera = o.e ?? 0, dura = (p.hasta - p.desde + 1) / 30 / (o.v ?? 1);
        const r = { ...o, ...p, a, toca: a + espera, b: a + espera + dura, fin: a + espera + dura + (o.p ?? 0) };
        if (p.toque) {
          if (p.que.startsWith('escribir')) for (let k = 0; k < p.que.length - 9; k++) señales.push([t + r.toca + (k * dura) / (p.que.length - 9), 'tecla']);
          else señales.push([t + r.toca, 'toque']);
        }
        if (o.corta) señales.push([t + r.toca + 0.1, 'corta']);
        if (o.vuelve) señales.push([t + r.toca + 0.1, 'vuelve']);
        a = r.fin;
        return r;
      });
      e.dura = Math.ceil((a + 0.3) / PULSO) * PULSO; // las escenas cambian con la música
    } else {
      e.dura = (g.pulsos ?? g.partes.length * 1.5) * PULSO;
    }
    for (const p of g.partes ?? []) if (p.clip) p.pasos = (await json(`/clips/${p.clip}/pasos.json`)).cuadros;
    señales.push([t, 'escena', g.tipo ?? g.clip]);
    if (g.tipo === 'gancho') señales.push([e.dura - PULSO * 5.5, 'alarma']);
    if (g.tipo === 'cierre') señales.push([t + PULSO * (vertical ? 5 : 7), 'final']);
    t += e.dura;
    escenas.push(e);
  }
  return { escenas, dura: t };
}

// ---- Piezas de dibujo ----------------------------------------------------------------------------------------------------------
function caja(a, b, w, h, r) { x.beginPath(); x.roundRect(a, b, w, h, r); }

/** Renglones que suben desde una línea invisible y se van igual. */
function renglones(lineas, px, py, tam, color, t, fin, { alto = 1.06, familia = 'Space', peso = 700, centro = false } = {}) {
  x.font = letra(peso, tam, familia);
  x.textBaseline = 'alphabetic';
  x.textAlign = centro ? 'center' : 'left';
  x.fillStyle = color;
  lineas.forEach((l, i) => {
    const y = py + i * tam * alto, d = sale((t - i * 0.08) / 0.55), f = entra((t - fin + 0.28 - i * 0.03) / 0.26);
    if (t < i * 0.08 || f >= 1) return;
    x.save();
    x.beginPath(); x.rect(0, y - tam * 0.95, W, tam * 1.24); x.clip();
    x.fillText(l, px, y + (1 - d) * tam * 1.25 - f * tam * 1.25);
    x.restore();
  });
}

/** El celular. cam = [x, y, acercamiento]; (ax, ay) es el punto de la pantalla del video donde queda (x, y). */
function celular(img, ax, ay, s0, cam, noche, toque) {
  const s = s0 * cam[2], w = 360 * s, h = 760 * s, a = ax - cam[0] * s, b = ay - cam[1] * s, m = 9 * s, r = 34 * s;
  x.fillStyle = noche ? '#4A534E' : C.tinta;
  caja(a - m, b - m, w + 2 * m, h + 2 * m, r + m); x.fill();
  x.save();
  caja(a, b, w, h, r); x.clip();
  x.imageSmoothingQuality = 'high';
  x.drawImage(img, a, b, w, h);
  x.restore();
  if (!toque) return;
  const { px, py, llega, onda } = toque, cx = a + px * s, cy = b + py * s;
  if (onda > 0 && onda < 1) {
    x.strokeStyle = C.marca; x.globalAlpha = 1 - onda; x.lineWidth = 5 * s0;
    x.beginPath(); x.arc(cx, cy, (22 + 34 * sale(onda)) * s0, 0, 7); x.stroke(); x.globalAlpha = 1;
  }
  const v = llega * (1 - acotar((onda - 0.55) / 0.4));
  if (v > 0) {
    x.globalAlpha = 0.9 * v; x.fillStyle = C.marca;
    x.beginPath(); x.arc(cx, cy + (1 - sale(llega)) * 60 * s0, (onda > 0 ? 17 : 22) * s0, 0, 7); x.fill();
    x.globalAlpha = v; x.strokeStyle = C.blanco; x.lineWidth = 3 * s0; x.stroke(); x.globalAlpha = 1;
  }
}

let plantilla;
const COLOR_ESTADO = { rojo: C.rojo, amarillo: C.amarillo };
/** El tracto del diagrama de la app, visto desde arriba, con las llantas rodando. */
function tracto(marcas, rueda) {
  x.fillStyle = C.linea;
  for (const v of [125, 170]) x.fillRect(v, 60, 5, 316);
  x.lineWidth = 1.5; x.strokeStyle = C.linea; x.fillStyle = C.blanco;
  x.beginPath(); x.moveTo(76, 138); x.lineTo(76, 34); x.quadraticCurveTo(76, 16, 96, 14); x.lineTo(204, 14);
  x.quadraticCurveTo(224, 16, 224, 34); x.lineTo(224, 138); x.closePath(); x.fill(); x.stroke();
  caja(66, 128, 168, 94, 12); x.fill(); x.stroke();
  const piezas = plantilla.posiciones.filter((p) => p.unidad === 'T' && p.forma);
  const ejes = {};
  for (const p of piezas) if (p.tipo === 'LLA') (ejes[p.eje] ??= []).push(p.forma);
  x.fillStyle = C.linea;
  for (const l of Object.values(ejes)) {
    const a = Math.min(...l.map((f) => f.x)) + 6, b = Math.max(...l.map((f) => f.x + f.w)) - 6;
    x.fillRect(a, l[0].y + l[0].h / 2 - 3, b - a, 6);
  }
  for (const p of piezas) {
    const f = p.forma, llanta = p.tipo === 'LLA', m = marcas[p.codigo] ?? 0;
    caja(f.x, f.y, f.w, f.h, llanta ? 6 : 4);
    x.fillStyle = llanta ? '#101312' : C.verdeFondo; x.fill();
    if (!llanta) { x.strokeStyle = C.verde; x.stroke(); }
    if (m > 0) { x.globalAlpha = m; x.fillStyle = C.rojo; x.fill(); x.globalAlpha = 1; }
    if (llanta) {
      x.save(); x.clip();
      x.strokeStyle = m > 0.5 ? 'rgba(255,255,255,.45)' : C.labrado; x.lineWidth = 2; x.setLineDash([9, 5]); x.lineDashOffset = -rueda;
      for (const d of [9, 19]) { x.beginPath(); x.moveTo(f.x + d, f.y); x.lineTo(f.x + d, f.y + f.h); x.stroke(); }
      x.restore();
    }
    if (m > 0.6) {
      const cx = f.x + f.w / 2, cy = f.y + f.h / 2;
      x.fillStyle = C.blanco; caja(cx - 2.6, cy - 10, 5.2, 13, 2); x.fill();
      x.beginPath(); x.arc(cx, cy + 8, 3, 0, 7); x.fill();
    }
  }
}

const miles = (n) => String(Math.floor(n)).replace(/\B(?=(\d{3})+$)/g, '.');
/** Cifras que ruedan como en el tablero. */
function odometro(km, px, py, tam, color) {
  x.font = letra(700, tam, 'Space'); x.textAlign = 'center'; x.textBaseline = 'alphabetic';
  const paso = tam * 0.66;
  let cx = px + paso / 2;
  const cifras = miles(km).split('');
  let quedan = cifras.filter((c) => c !== '.').length;
  x.save(); x.beginPath(); x.rect(0, py - tam * 0.84, W, tam * 1.0); x.clip();
  for (const c of cifras) {
    x.fillStyle = color;
    if (c === '.') { x.fillText('.', cx - paso * 0.2, py); cx += paso * 0.6; continue; }
    quedan--;
    const p = 10 ** quedan, v = km / p, resto = p === 1 ? v % 1 : acotar(((km % p) - (p - 1)) );
    const d = Math.floor(v) % 10;
    x.fillText(d, cx, py - resto * tam); x.fillText((d + 1) % 10, cx, py + tam - resto * tam);
    cx += paso;
  }
  x.restore();
  x.font = letra(600, tam * 0.36); x.textAlign = 'left'; x.fillStyle = C.apoyoNoche; x.fillText('km', cx, py);
}

const LOGO = {
  piezas: [[38, 8, 20, 80], [20, 8, 14, 32], [62, 8, 14, 32], [80, 8, 14, 32]],
  marcada: 'M6 8h6a4 4 0 0 1 4 4v24a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V12a4 4 0 0 1 4-4ZM9 12.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 0 0 0-7Z',
};
async function cargarLogo() {
  const svg = await (await fetch('/repo/diseno/logo/logo-negativo.svg')).text();
  LOGO.nombre = new Path2D(svg.match(/d="(M0 8\.5[^"]+)"/)[1]);
}
/** El logo se arma: chasis, llantas y, de última, la marcada. El nombre está dibujado, no escrito. */
function logo(cx, cy, ancho, t) {
  const s = ancho / 453.4;
  x.save(); x.translate(cx - ancho / 2, cy - 52 * s); x.scale(s, s); x.translate(0, 2);
  x.fillStyle = C.blanco;
  LOGO.piezas.forEach(([a, b, w, h], i) => {
    const k = sale((t - i * 0.09) / 0.4);
    if (t < i * 0.09) return;
    x.globalAlpha = k; caja(a, b + (1 - k) * 46, w, h, 4); x.fill();
  });
  const k = sale((t - 0.5) / 0.4);
  if (t > 0.5) { x.globalAlpha = k; x.save(); x.translate((k - 1) * 70, 0); x.fillStyle = C.marcaClara; x.fill(new Path2D(LOGO.marcada), 'evenodd'); x.restore(); }
  x.globalAlpha = 1;
  const n = acotar((t - 0.55) / 0.55);
  if (n > 0) {
    x.save(); x.beginPath(); x.rect(108, 0, 352 * suave(n), 110); x.clip();
    x.translate(112, 22); x.strokeStyle = C.blanco; x.lineWidth = 9; x.stroke(LOGO.nombre); x.restore();
  }
  x.restore();
}

/** Barras de señal junto al título. */
function senal(px, py, viva) {
  for (let i = 0; i < 4; i++) {
    const h = 22 + i * 17, a = px + i * 27;
    x.fillStyle = viva > i / 4 ? C.labrado : '#4A534E'; caja(a, py - h, 18, h, 4); x.fill();
  }
  if (viva < 0.2) {
    x.strokeStyle = '#FFB4A2'; x.lineWidth = 7; x.lineCap = 'round';
    x.beginPath(); x.moveTo(px - 8, py + 6); x.lineTo(px + 108, py - 84); x.stroke(); x.lineCap = 'butt';
  }
}

// ---- Escenas -------------------------------------------------------------------------------------------------------------------
const MARGEN = vertical ? 80 : 130;
const TITULO = vertical ? 96 : 104;

async function escenaClip(e, t) {
  let k = e.linea.findIndex((p) => t < p.fin);
  if (k < 0) k = e.linea.length - 1;
  const p = e.linea[k];
  const n = t < p.toca ? Math.max(0, p.desde - (k ? 1 : 0)) : Math.min(p.hasta, p.desde + (p.salta ?? 0) + Math.floor(((t - p.toca) / (p.b - p.toca)) * (p.hasta - p.desde + 1 - (p.salta ?? 0))));
  const img = await cuadro(e.clip, n);
  // La cámara va de un encuadre al siguiente.
  const base = [180, 380, 1];
  let cam = base;
  for (const q of e.linea) {
    if (q.cam && t > q.a) { const f = suave((t - q.a) / 0.75), de = cam; cam = q.cam.map((v, i) => mezcla(de[i], v, f)); }
  }
  if (vertical) cam = [cam[0], mezcla(380, cam[1], 0.6), 1 + (cam[2] - 1) * 0.55];
  const llega = sale(t / 0.6), va = entra((t - e.dura + 0.24) / 0.24);
  const izq = e.lado === 'i';
  const ax = vertical ? W / 2 : izq ? 500 : W - 500, s0 = vertical ? 1.74 : 1.24;
  const ay = (vertical ? 1260 : H / 2) + (1 - llega) * H * 0.75 - va * H * 0.9;
  let toque;
  const q = e.linea.find((o) => o.toque && t > o.a - 0.05 && t < o.toca + 0.7);
  if (q) toque = { px: q.toque[0], py: q.toque[1], llega: acotar((t - q.toca + 0.32) / 0.28), onda: t < q.toca ? 0 : (t - q.toca) / 0.55 };
  celular(img, ax, ay, s0, cam, e.noche, toque);

  if (vertical) { // el título siempre se lee: el celular se desvanece debajo
    const g = x.createLinearGradient(0, 470, 0, 560), f = e.noche ? '27,31,29' : '244,245,242';
    g.addColorStop(0, `rgba(${f},1)`); g.addColorStop(1, `rgba(${f},0)`);
    x.fillStyle = g; x.fillRect(0, 0, W, 560);
  }
  const px = vertical ? MARGEN : izq ? 960 : MARGEN, py = vertical ? 210 : 500;
  renglones(e.titulo, px, py, TITULO, e.noche ? C.blanco : C.tinta, t - 0.08, e.dura - 0.08);
  // La frase del paso.
  const pies = e.linea.filter((o) => o.pie);
  pies.forEach((o, i) => {
    const a = i ? o.a : 0.25, b = pies[i + 1]?.a ?? e.dura;
    if (t >= a && t < b + 0.02) renglones([o.pie], px, py + TITULO * 1.06 + (vertical ? 80 : 82), vertical ? 44 : 46, e.noche ? C.apoyoNoche : C.apoyo, t - a, b - a + 0.05, { familia: 'Inter', peso: 500 });
  });
  if (e.senal) {
    const c = e.linea.find((o) => o.corta), v = e.linea.find((o) => o.vuelve);
    let viva = 1 - acotar((t - c.toca - 0.1) / 0.35);
    if (t > v.toca) viva = acotar((t - v.toca - 0.1) / 0.45);
    x.globalAlpha = acotar(t / 0.3) * (1 - va);
    senal(vertical ? W - 190 : px, vertical ? 205 : 340, viva); x.globalAlpha = 1;
  }
}

function gancho(e, t) {
  const LLANTA = plantilla.posiciones.find((p) => p.codigo === 'T2-I-LLA-EXT').forma;
  const f = t / e.dura, corre = PULSO * 3, frena = e.dura - PULSO * 5.5;
  const u = suave((t - corre) / (frena - corre)), km = mezcla(845060, 845200, u);
  const avance = t * 900;
  // La carretera, y el camión hacia la derecha.
  x.fillStyle = C.asfalto; x.fillRect(0, 0, W, H);
  x.save();
  if (vertical) {
    const z = mezcla(5.6, 2.75, suave(t / (e.dura * 0.7)));
    x.fillStyle = '#4A534E';
    for (const c of [70, W - 88]) for (let i = -1; i < 8; i++) x.fillRect(c, i * 330 + (avance % 330), 18, 170);
    x.translate(W / 2 + Math.sin(t * 9) * 1.5, 1290); x.scale(z, z);
    x.translate(-mezcla(LLANTA.x + 60, 150, suave(t / (e.dura * 0.7))), -mezcla(LLANTA.y + 40, 200, suave(t / (e.dura * 0.7))));
  } else {
    const c = suave(t / (e.dura * 0.72)), z = mezcla(6.6, 3.2, c);
    x.fillStyle = '#4A534E';
    for (const y of [28, H - 46]) for (let i = 0; i < 8; i++) x.fillRect(W - i * 330 - (avance % 330), y, 170, 18);
    x.translate(mezcla(1500, 1340, c), mezcla(430, H / 2, c) + Math.sin(t * 9) * 1.5); x.rotate(Math.PI / 2); x.scale(z, z);
    x.translate(-mezcla(LLANTA.x + 24, 150, c), -mezcla(LLANTA.y + LLANTA.h / 2, 205, c));
  }
  const alarma = acotar((t - frena) / 0.12), late = alarma * (0.82 + 0.18 * Math.cos((t - frena) * Math.PI * 2 / PULSO));
  tracto({ 'T2-I-LLA-EXT': late }, avance / 6);
  x.restore();
  // Sombra para leer el texto encima.
  const g = vertical ? x.createLinearGradient(0, 0, 0, 900) : x.createLinearGradient(0, 0, 1000, 0);
  g.addColorStop(0, 'rgba(27,31,29,1)'); g.addColorStop(vertical ? 0.62 : 0.5, `rgba(27,31,29,${vertical ? 0.94 : 0.8})`); g.addColorStop(1, 'rgba(27,31,29,0)');
  x.fillStyle = g; x.fillRect(0, 0, W, H);
  const px = MARGEN, py = vertical ? 250 : 420, tam = vertical ? 92 : 96;
  odometro(km, px, vertical ? 640 : 800, vertical ? 120 : 128, alarma > 0 ? '#FFB4A2' : C.blanco);
  renglones(vertical ? ['Aquí tocaba apretar', 'estas tuercas'] : ['Aquí tocaba', 'apretar estas', 'tuercas'], px, vertical ? py : 340, vertical ? 88 : 104, C.blanco, t + 0.25, corre + PULSO * 2);
  const a = corre + PULSO * 2;
  if (t > a) renglones(['Pasaron', '140 kilómetros'], px, py, vertical ? tam : 86, C.blanco, t - a, frena + PULSO * 1.5 - a);
  const b = frena + PULSO * 1.5;
  if (t > b) renglones(['Nadie', 'lo anotó'], px, py, tam, C.blanco, t - b, e.dura - b);
}

function marca(e, t) {
  x.fillStyle = C.noche; x.fillRect(0, 0, W, H);
  const va = entra((t - e.dura + 0.25) / 0.25);
  x.save(); x.translate(0, -va * H * 0.6);
  logo(W / 2, H / 2 - 40, vertical ? 820 : 900, t);
  x.restore();
  renglones([e.frase], W / 2, H / 2 + (vertical ? 170 : 160), vertical ? 50 : 46, C.apoyoNoche, t - 0.9, e.dura - 0.9, { familia: 'Inter', peso: 500, centro: true });
}

async function trio(e, t) {
  const turno = (e.dura - 0.5) / 3, va = entra((t - e.dura + 0.24) / 0.24);
  renglones([e.titulo], W / 2, 150, 76, C.tinta, t, e.dura, { centro: true });
  for (const [i, p] of e.partes.entries()) {
    const a = 0.2 + i * turno, activo = suave((t - a) / 0.4) * (i < 2 ? 1 - suave((t - a - turno) / 0.4) : 1);
    let n = 0;
    if (t > a + 0.5) n = Math.min(p.pasos - 1, Math.floor((t - a - 0.5) * (p.clip === '11-compras' ? 27 : 20)));
    const llega = sale((t - i * 0.12) / 0.6);
    const s = mezcla(0.88, 1.02, activo);
    x.globalAlpha = mezcla(0.45, 1, activo);
    celular(await cuadro(p.clip, n), W / 2 + (i - 1) * 520, 640 + (1 - llega) * H - va * H, s, [180, 380, 1]);
    x.globalAlpha = 1;
    if (t > a) renglones([p.pie], W / 2 + (i - 1) * 520, 222, 34, C.apoyo, t - a, (i < 2 ? turno : e.dura - a), { familia: 'Inter', peso: 600, centro: true });
  }
}

async function vehiculos(e, t) {
  renglones([e.titulo], W / 2, 190, 84, C.tinta, t, e.dura, { centro: true });
  const va = entra((t - e.dura + 0.24) / 0.24);
  for (const [i, [clip, nombre]] of e.partes.entries()) {
    const k = sale((t - 0.25 - i * PULSO * 0.75) / 0.6), cx = W / 2 + (i - 1.5) * 430, w = 400, alto = w * (330 / 300);
    if (k <= 0) continue;
    const img = await cuadro(clip, 0);
    x.globalAlpha = k;
    x.drawImage(img, 45 * 3, 72 * 3, 300 * 3, 318 * 3, cx - w / 2, 330 + (1 - k) * 260 - va * H, w, w * 1.06);
    x.globalAlpha = 1;
    renglones([nombre], cx, 860, 42, C.tinta, t - 0.45 - i * PULSO * 0.75, e.dura - 0.45 - i * PULSO * 0.75, { centro: true });
  }
}

async function idiomas(e, t) {
  const i = Math.min(e.partes.length - 1, Math.floor(t / (PULSO * 1.5))), [clip, palabra, nombre] = e.partes[i], u = t - i * PULSO * 1.5;
  const oscuro = clip === '22-oscuro';
  if (oscuro) { x.fillStyle = C.noche; x.fillRect(0, 0, W, H); }
  const va = i === e.partes.length - 1 ? entra((t - e.dura + 0.24) / 0.24) : 0;
  celular(await cuadro(clip, 0), W - 500, H / 2 + (1 - sale(t / 0.6)) * H * 0.75 - va * H * 0.9, 1.2, [180, 380, 1 + 0.02 * (1 - sale(u / 0.3))], oscuro);
  renglones([palabra], MARGEN, 560, 190, oscuro ? C.blanco : C.tinta, u, PULSO * 1.5 + (i === e.partes.length - 1 ? 0 : 0.12));
  renglones([nombre], MARGEN, 650, 46, oscuro ? C.apoyoNoche : C.apoyo, u - 0.05, PULSO * 1.5, { familia: 'Inter', peso: 500 });
  renglones([e.titulo], MARGEN, 330, 46, oscuro ? C.apoyoNoche : C.apoyo, t, e.dura, { familia: 'Inter', peso: 500 });
}

let qr;
function cierre(e, t) {
  x.fillStyle = C.noche; x.fillRect(0, 0, W, H);
  const cambio = PULSO * (vertical ? 5 : 7);
  renglones(vertical ? ['¿Cuál de sus', 'camiones pondría', 'primero?'] : ['¿Cuál de sus camiones', 'pondría primero?'], W / 2, H / 2 - (vertical ? 80 : 20), vertical ? 108 : 124, C.blanco, t, cambio, { centro: true });
  if (t < cambio) return;
  const u = t - cambio, n = qr.length, lado = vertical ? 460 : 400, k = sale((u - 0.7) / 0.5);
  const cx = vertical ? W / 2 : W - 480, cy = vertical ? 1130 : H / 2;
  logo(vertical ? W / 2 : 560, vertical ? 440 : 400, vertical ? 800 : 780, u);
  const px = vertical ? W / 2 : 170;
  renglones(['Pruebe la demo', 'en su Android'], px, vertical ? 660 : 620, vertical ? 84 : 80, C.blanco, u - 0.6, 99, { centro: vertical });
  renglones(['Gratis, sin crear cuenta', 'y con una flota de ejemplo'], px, vertical ? 1500 : 790, 42, C.apoyoNoche, u - 0.8, 99, { familia: 'Inter', peso: 500, alto: 1.35, centro: vertical });
  if (k > 0) {
    x.globalAlpha = k; x.fillStyle = C.blanco;
    const a = cx - lado / 2, b = cy - lado / 2 + (1 - k) * 80, m = 36, c = (lado - 2 * m) / n;
    caja(a, b, lado, lado, 28); x.fill(); x.fillStyle = C.tinta;
    qr.forEach((f, j) => f.forEach((v, i) => v && x.fillRect(a + m + i * c, b + m + j * c, c + 0.6, c + 0.6)));
    x.globalAlpha = 1;
  }
}

// ---- Todo junto ----------------------------------------------------------------------------------------------------------------
const TIPOS = { gancho, marca, trio, vehiculos, idiomas, cierre };
const oscura = (e) => e.noche || ['gancho', 'marca', 'cierre'].includes(e.tipo);

async function dibujar(t) {
  const i = Math.max(0, obra.escenas.findLastIndex((e) => t >= e.t0)), e = obra.escenas[i], u = t - e.t0;
  // El fondo claro y el oscuro se cambian con una subida, como el resto.
  const antes = obra.escenas[i - 1], ahora = oscura(e) ? C.noche : C.fondo;
  const previo = !antes ? ahora : oscura(antes) || antes.tipo === 'idiomas' ? C.noche : C.fondo;
  x.fillStyle = previo; x.fillRect(0, 0, W, H);
  x.save();
  if (previo !== ahora && u < 0.4) { x.beginPath(); x.rect(0, H * (1 - sale(u / 0.4)), W, H); x.clip(); }
  x.fillStyle = ahora; x.fillRect(0, 0, W, H);
  await (TIPOS[e.tipo] ?? escenaClip)(e, u);
  x.restore();
  if (t > obra.dura - 0.4) { x.fillStyle = `rgba(27,31,29,${acotar((t - obra.dura + 0.4) / 0.35)})`; x.fillRect(0, 0, W, H); }
}

[plantilla, qr] = await Promise.all([json('/repo/plantillas/3s2.json'), json('/repo/tools/video/qr.json'), cargarLogo()]);
await Promise.all(['700 80px "Space Grotesk"', '500 40px Inter', '600 40px Inter'].map((f) => document.fonts.load(f)));
const obra = await armar(vertical ? CORTO : LARGO);
Object.assign(window, {
  datos: { dura: obra.dura, pulso: PULSO, señales: señales.sort((a, b) => a[0] - b[0]), escenas: obra.escenas.map((e) => ({ id: e.tipo ?? e.clip, t0: e.t0, dura: e.dura })) },
  async cuadroJpg(t) {
    await dibujar(t);
    const b = await new Promise((r) => lienzo.toBlob(r, 'image/jpeg', 0.95));
    return new Uint8Array(await b.arrayBuffer());
  },
  dibujar,
  lista: true,
});
if (new URLSearchParams(location.search).has('ver')) { const t0 = performance.now(); (async function r() { await dibujar(((performance.now() - t0) / 1000) % obra.dura); requestAnimationFrame(r); })(); }
