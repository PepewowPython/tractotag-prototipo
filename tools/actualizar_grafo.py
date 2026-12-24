#!/usr/bin/env python3
"""Actualiza graphify-out/ con la estructura del código actual (solo biblioteca estándar).

Graphify (https://github.com/safishamsi/graphify) hace dos capas: el AST del código y una capa semántica
de los documentos que extrae un modelo de lenguaje. Este script rehace la capa de código con reglas
fijas, sin modelo, y conserva tal cual la capa semántica (nodos de documentos y conceptos, y los
hiperenlaces) del graph.json anterior. Así el grafo se puede actualizar en CI o en cualquier máquina.

Qué extrae:
  * SQL (db/migrations): tablas, llaves foráneas, funciones, vistas, triggers, RLS y qué migración define qué.
  * API (apps/api/src): archivos, clases, imports, inyección por constructor, rutas HTTP y funciones SQL que llaman.
  * Contrato (contracts/openapi.yaml): cada operación, y si alguna ruta de la API la implementa.
  * Pruebas, semillas, scripts, docker-compose y CI: qué ejecuta, prueba o usa cada uno.
  * Herramientas en Python: funciones e imports.

Uso:  python3 tools/actualizar_grafo.py          (escribe graph.json, graph.html y GRAPH_REPORT.md)
"""
from __future__ import annotations

import json
import math
import re
import sys
from collections import Counter, defaultdict
from datetime import date
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "graphify-out"
PALETA = ['#4E79A7', '#F28E2B', '#E15759', '#76B7B2', '#59A14F', '#EDC948', '#B07AA1', '#FF9DA7', '#9C755F', '#BAB0AC']

nodos: dict[str, dict] = {}
enlaces: list[dict] = []
_vistos: set[tuple] = set()


def slug(*partes: str) -> str:
    return re.sub(r'[^a-z0-9]+', '_', '_'.join(partes).lower()).strip('_')


def nodo(id_: str, etiqueta: str, tipo: str, grupo: str, archivo: str = '', **extra) -> str:
    if id_ not in nodos:
        nodos[id_] = {'id': id_, 'label': etiqueta, 'file_type': tipo, 'grupo': grupo,
                      'source_file': archivo, 'norm_label': etiqueta.lower(), '_origin': 'ast', **extra}
    return id_


def enlace(a: str, b: str, relacion: str, confianza: str = 'EXTRACTED', **extra) -> None:
    if a == b or (a, b, relacion) in _vistos:
        return
    _vistos.add((a, b, relacion))
    enlaces.append({'source': a, 'target': b, 'relation': relacion, 'confidence': confianza,
                    'confidence_score': 1.0 if confianza == 'EXTRACTED' else 0.9, 'weight': 1.0, '_origin': 'ast', **extra})


def rel(p: Path) -> str:
    return p.relative_to(RAIZ).as_posix()


def archivo(p: Path, grupo: str) -> str:
    return nodo(slug('f', rel(p)), rel(p), 'code', grupo, rel(p))


def leer(p: Path) -> str:
    return p.read_text(encoding='utf-8')


# ---------------------------------------------------------------------------
# SQL
# ---------------------------------------------------------------------------
TABLAS: set[str] = set()
FUNCIONES: set[str] = set()


def tabla(n: str) -> str:
    return f'tt.{n}'


def fn(n: str) -> str:
    return f'tt.{n}()'


def extraer_sql() -> None:
    migraciones = sorted((RAIZ / 'db/migrations').glob('*.sql'))
    # Las migraciones nuevas escriben tt.nombre y las primeras no: se quita el prefijo donde se define o usa.
    textos = {m: re.sub(r'\btt\.(?=\w)', '', leer(m).split('-- migrate:down')[0]) for m in migraciones}
    # Primero los nombres, para reconocer referencias sin prefijo tt.
    for t in textos.values():
        TABLAS.update(re.findall(r'CREATE TABLE (\w+)', t))
        TABLAS.update(re.findall(r'CREATE (?:OR REPLACE )?VIEW (\w+)', t))
        FUNCIONES.update(re.findall(r'CREATE (?:OR REPLACE )?FUNCTION (\w+)\(', t))

    for m, t in textos.items():
        grupo = 'Base de datos: sincronización y login' if '000003' in m.name else 'Base de datos: esquema'
        fm = archivo(m, grupo)
        for nombre, cuerpo in re.findall(r'CREATE TABLE (\w+) \((.*?)\n\);', t, re.S):
            nt = nodo(tabla(nombre), tabla(nombre), 'code', 'Base de datos: esquema', rel(m), kind='tabla')
            enlace(fm, nt, 'defines')
            for destino in re.findall(r'REFERENCES (\w+)\(', cuerpo):
                enlace(nt, tabla(destino), 'references')
        for nombre in re.findall(r'CREATE (?:OR REPLACE )?VIEW (\w+)', t):
            nv = nodo(tabla(nombre), tabla(nombre), 'code', 'Base de datos: esquema', rel(m), kind='vista')
            enlace(fm, nv, 'defines')
            cuerpo = t.split(f'VIEW {nombre}', 1)[1].split(';\n', 1)[0]
            for usada in set(re.findall(r'\b(\w+)\b', cuerpo)) & TABLAS - {nombre}:
                enlace(nv, tabla(usada), 'reads')
        for nombre, cuerpo in re.findall(r'CREATE (?:OR REPLACE )?FUNCTION (\w+)\(.*?\$\$(.*?)\$\$;', t, re.S):
            nf = nodo(fn(nombre), fn(nombre), 'code', grupo, rel(m), kind='funcion')
            enlace(fm, nf, 'defines')
            palabras = set(re.findall(r'\b(\w+)\b', cuerpo))
            for usada in palabras & TABLAS:
                enlace(nf, tabla(usada), 'uses')
            for llamada in set(re.findall(r'\b(\w+)\(', cuerpo)) & FUNCIONES - {nombre}:
                enlace(nf, fn(llamada), 'calls')
        for nombre in re.findall(r'ALTER TABLE (\w+) ADD COLUMN', t):
            enlace(fm, tabla(nombre), 'alters')
        for nombre in re.findall(r'CREATE POLICY \w+ ON (\w+)', t):
            enlace(tabla(nombre), fm, 'policy_in')
        # Triggers y RLS creados en bucles FOREACH ... END LOOP sobre listas de tablas.
        for bucle in re.findall(r'FOREACH t IN ARRAY ARRAY\[(.*?)\]\s*LOOP(.*?)END LOOP', t, re.S):
            lista = re.findall(r"'(\w+)'", bucle[0])
            for usada in set(re.findall(r'\b(\w+)\(\)', bucle[1])) & FUNCIONES:
                relacion = 'rls_filter' if usada == 'empresa_actual' else 'trigger'
                for tb in lista:
                    enlace(tabla(tb), fn(usada), relacion)
        for tb, f in re.findall(r'CREATE TRIGGER \w+\s+(?:BEFORE|AFTER) [\w ]+? ON (\w+)\s+FOR EACH ROW\s+(?:WHEN \([^;]*?\)\s+)?EXECUTE FUNCTION (\w+)\(', t):
            enlace(tabla(tb), fn(f), 'trigger')
        if 'ENABLE ROW LEVEL SECURITY' in t:
            enlace(tabla('empresas'), fn('empresa_actual'), 'rls_filter')

    schema = RAIZ / 'db/schema.sql'
    fs = archivo(schema, 'Base de datos: esquema')
    for m in migraciones:
        enlace(fs, slug('f', rel(m)), 'mirrors')


def sql_referencias(texto: str) -> tuple[set[str], set[str]]:
    funciones = set(re.findall(r'tt\.(\w+)\(', texto)) & FUNCIONES
    tablas = set(re.findall(r'tt\.(\w+)\b(?!\()', texto)) & TABLAS
    return funciones, tablas


def extraer_pruebas_y_semillas() -> None:
    for p in sorted((RAIZ / 'db').glob('pruebas*.sql')):
        fp = archivo(p, 'Pruebas')
        funciones, tablas = sql_referencias(leer(p))
        for f in funciones:
            enlace(fp, fn(f), 'tests')
        for t in tablas:
            enlace(fp, tabla(t), 'tests')
    for p in sorted((RAIZ / 'db/semillas').glob('*.sql')):
        fp = archivo(p, 'Datos ficticios y plantillas')
        texto = leer(p)
        for t in set(re.findall(r'INSERT INTO (?:tt\.)?(\w+)', texto)) & TABLAS:
            enlace(fp, tabla(t), 'seeds')
        for f in set(re.findall(r'(?:tt\.)?(\w+)\(', texto)) & FUNCIONES:
            enlace(fp, fn(f), 'calls')
    for p in sorted((RAIZ / 'db/init').glob('*.sh')):
        archivo(p, 'Infraestructura local')


# ---------------------------------------------------------------------------
# API (TypeScript)
# ---------------------------------------------------------------------------
RUTAS: dict[str, str] = {}  # 'POST /v1/sync/push' -> id


def bloques_de_clase(texto: str) -> list[str]:
    """Corta el archivo en una parte por clase, con sus decoradores y comentarios de arriba."""
    lineas = texto.split('\n')
    inicios = []
    for i, l in enumerate(lineas):
        if re.match(r'(?:export )?class \w+', l):
            j = i
            while j > 0 and lineas[j - 1].strip():
                j -= 1
            inicios.append(j)
    return ['\n'.join(lineas[a:b]) for a, b in zip(inicios, inicios[1:] + [len(lineas)])]


def bloques_de_metodo(parte: str) -> list[str]:
    """Corta una clase en métodos: cada bloque empieza en su primer decorador."""
    lineas = parte.split('\n')
    inicios = [i for i, l in enumerate(lineas)
               if l.startswith('  @') and not (i > 0 and lineas[i - 1].startswith('  @'))]
    return ['\n'.join(lineas[a:b]) for a, b in zip(inicios, inicios[1:] + [len(lineas)])]


def extraer_api() -> None:
    base = RAIZ / 'apps/api/src'
    if not base.exists():
        return
    clases: dict[str, str] = {}
    EXPORTADOS: dict[str, str] = {}
    archivos = sorted(base.rglob('*.ts'))
    for p in archivos:
        grupo = 'API: sincronización' if '/sync/' in rel(p) else 'API: núcleo y autenticación'
        fa = archivo(p, grupo)
        texto = leer(p)
        for nombre in re.findall(r'^(?:export )?class (\w+)', texto, re.M):
            clases[nombre] = nodo(slug('ts', nombre), nombre, 'code', grupo, rel(p), kind='clase')
            enlace(fa, clases[nombre], 'contains')
        for clase_decl, nombre in re.findall(r'^export (function|const) (\w+)', texto, re.M):
            etiqueta = f'{nombre}()' if clase_decl == 'function' or re.search(rf'const {nombre} = (?:\(|create)', texto) else nombre
            EXPORTADOS[nombre] = nodo(slug('ts', rel(p), nombre), etiqueta, 'code', grupo, rel(p))
            enlace(fa, EXPORTADOS[nombre], 'contains')

    for p in archivos:
        texto = leer(p)
        fa = slug('f', rel(p))
        for nombre, ne in EXPORTADOS.items():
            if nodos[ne]['source_file'] != rel(p) and re.search(rf'\b{nombre}\b', texto):
                enlace(fa, ne, 'uses')
        for destino in re.findall(r"from '(\.[^']+)'", texto):
            objetivo = (p.parent / destino).resolve().with_suffix('.ts')
            if objetivo.exists():
                enlace(fa, slug('f', rel(objetivo)), 'imports')
        for modulo in re.findall(r"from '([@a-z][^']*)'", texto):
            enlace(fa, nodo(slug('npm', modulo), modulo, 'concept', 'Dependencias externas', external=True), 'imports')
        # Cada clase: inyección por constructor, rutas y SQL que llama.
        for parte in bloques_de_clase(texto):
            m = re.search(r'class (\w+)', parte)
            if not m or m.group(1) not in clases:
                continue
            nc = clases[m.group(1)]
            for tipo in re.findall(r'(?:private|readonly|public)\s+(?:readonly\s+)?\w+:\s*(\w+)', parte):
                if tipo in clases:
                    enlace(nc, clases[tipo], 'injects')
            for prov in re.findall(r'(?:providers|controllers): \[([^\]]*)\]', parte):
                for usada in re.findall(r'\b([A-Z]\w+)\b', prov):
                    if usada in clases:
                        enlace(nc, clases[usada], 'registers')
            prefijo = re.search(r"@Controller\((?:'([^']*)')?\)", parte)
            if prefijo:
                for b in bloques_de_metodo(parte):
                    verbo = re.search(r"@(Get|Post|Put|Patch|Delete)\((?:'([^']*)')?\)", b)
                    if not verbo:
                        continue
                    ruta = '/'.join(x for x in [prefijo.group(1) or '', verbo.group(2) or ''] if x)
                    ruta = re.sub(r':(\w+)', r'{\1}', ruta)  # como las escribe el contrato
                    ruta = f'/{ruta}' if ruta == 'health' else f'/v1/{ruta}'
                    clave = f'{verbo.group(1).upper()} {ruta}'
                    nr = nodo(slug('ruta', clave), clave, 'code', nodos[nc]['grupo'], nodos[nc]['source_file'], kind='ruta')
                    RUTAS[clave] = nr
                    enlace(nc, nr, 'serves')
                    if '@Publico()' in b:
                        nodos[nr]['publica'] = True
                    for f in set(re.findall(r'tt\.(\w+)\(', b)) & FUNCIONES:
                        enlace(nr, fn(f), 'calls')
            funciones, tablas = sql_referencias(parte)
            for f in funciones:
                enlace(nc, fn(f), 'calls')
            for t in tablas:
                enlace(nc, tabla(t), 'writes')
    # La guardia global protege todas las rutas que no son públicas.
    if 'JwtGuard' in clases:
        for clave, nr in RUTAS.items():
            if not nodos[nr].get('publica'):
                enlace(nr, clases['JwtGuard'], 'protected_by')
    # Los servicios inyectados en la clase que sirve la ruta: la ruta los usa.
    for clave, nr in RUTAS.items():
        for e in list(enlaces):
            if e['target'] == nr and e['relation'] == 'serves':
                for e2 in list(enlaces):
                    if e2['source'] == e['source'] and e2['relation'] == 'injects' and nodos[e2['target']]['label'].endswith('Service'):
                        if nodos[e2['target']]['label'] != 'DbService':
                            enlace(nr, e2['target'], 'uses')

    for prueba in sorted((RAIZ / 'apps/api/test').glob('*.mjs')):
        fp = archivo(prueba, 'Pruebas')
        for verbo, ruta in re.findall(r"llamar\('(\w+)', ['`]([^'`?]+)", leer(prueba)):
            clave = f"{verbo} {re.sub(r'[$][{].*?[}]', '{id}', ruta)}"
            if clave in RUTAS:
                enlace(fp, RUTAS[clave], 'tests')


def extraer_contrato() -> list[tuple[str, bool]]:
    p = RAIZ / 'contracts/openapi.yaml'
    fc = archivo(p, 'Contrato OpenAPI')
    cobertura = []
    ruta = None
    for linea in leer(p).splitlines():
        m = re.match(r'^  (/[^:]*):\s*$', linea)
        if m:
            ruta = m.group(1)
            continue
        m = re.match(r'^    (get|post|put|patch|delete):', linea)
        if m and ruta:
            clave = f'{m.group(1).upper()} /v1{ruta}'
            no = nodo(slug('contrato', clave), f'contrato: {clave}', 'document', 'Contrato OpenAPI', rel(p), kind='operacion')
            enlace(fc, no, 'declares')
            hecho = clave in RUTAS
            if hecho:
                enlace(RUTAS[clave], no, 'implements')
            cobertura.append((clave, hecho))
    return cobertura


# ---------------------------------------------------------------------------
# Infraestructura, scripts, herramientas, app móvil
# ---------------------------------------------------------------------------
def mencionados(texto: str) -> set[str]:
    return set(re.findall(r'((?:db|scripts|tools|apps|plantillas)/[\w./-]+\.(?:sql|sh|py|mjs|json|ts))', texto))


def unir_archivos(origen: str, texto: str, relacion: str) -> None:
    for ruta in mencionados(texto):
        p = RAIZ / ruta
        if p.exists():
            enlace(origen, archivo(p, nodos.get(slug('f', ruta), {}).get('grupo', 'Datos ficticios y plantillas')), relacion)


def extraer_documentos() -> None:
    """Qué archivos, tablas, funciones y requerimientos menciona cada documento vigente (sin modelo)."""
    for p in [*sorted((RAIZ / 'docs').glob('*.md')), RAIZ / 'README.md', RAIZ / 'apps/api/README.md', RAIZ / 'apps/mobile/README.md']:
        fd = nodo(slug('f', rel(p)), rel(p), 'document', 'Documentos vigentes', rel(p))
        texto = leer(p)
        for ruta in set(re.findall(r'`((?:docs|diseno|db|scripts|tools|apps|plantillas|contracts)/[\w./-]+\.\w+)`', texto)):
            if (RAIZ / ruta).is_file():
                grupo = 'Documentos vigentes' if ruta.startswith(('docs/', 'diseno/')) else 'Datos ficticios y plantillas'
                enlace(fd, nodo(slug('f', ruta), ruta, 'document' if ruta.endswith(('.md', '.html')) else 'code', grupo, ruta), 'mentions')
        for nombre in set(re.findall(r'`(?:tt\.)?(\w+)(?:\(\))?`', texto)):
            if nombre in TABLAS:
                enlace(fd, tabla(nombre), 'documents')
            elif nombre in FUNCIONES:
                enlace(fd, fn(nombre), 'documents')


def extraer_infra() -> None:
    script = RAIZ / 'scripts/verificar-db.sh'
    fs = archivo(script, 'CI y verificación')
    unir_archivos(fs, leer(script), 'runs')
    enlace(fs, slug('f', 'db/schema.sql'), 'compares')
    for m in sorted((RAIZ / 'db/migrations').glob('*.sql')):
        enlace(fs, slug('f', rel(m)), 'migrates')

    compose = RAIZ / 'docker-compose.yml'
    fc = archivo(compose, 'Infraestructura local')
    texto = leer(compose)
    servicios = re.findall(r'^  (\w+):\n', texto.split('\nservices:\n', 1)[1].split('\nvolumes:', 1)[0], re.M)
    for s in servicios:
        ns = nodo(slug('compose', s), f'servicio {s}', 'code', 'Infraestructura local', rel(compose), kind='servicio')
        enlace(fc, ns, 'contains')
        bloque = texto.split(f'\n  {s}:\n', 1)[1].split('\n  # ', 1)[0]
        bloque = re.split(r'\n  \w+:\n', bloque, maxsplit=1)[0]
        for dep in re.findall(r'^      (\w+):\n        condition', bloque, re.M):
            enlace(ns, slug('compose', dep), 'depends_on')
        if 'DBMATE_MIGRATIONS_DIR' in bloque:
            for m in sorted((RAIZ / 'db/migrations').glob('*.sql')):
                enlace(ns, slug('f', rel(m)), 'migrates')
        if 'context: ./apps/api' in bloque and (RAIZ / 'apps/api/src/main.ts').exists():
            enlace(ns, slug('f', 'apps/api/src/main.ts'), 'builds')
        if 'db/init' in bloque:
            for p in sorted((RAIZ / 'db/init').glob('*.sh')):
                enlace(ns, slug('f', rel(p)), 'runs')
        unir_archivos(ns, bloque, 'runs')

    ci = RAIZ / '.github/workflows/ci.yml'
    fci = archivo(ci, 'CI y verificación')
    texto = leer(ci)
    trabajos = texto.split('\njobs:\n', 1)[1]
    for nombre, cuerpo in re.findall(r'^  ([\w-]+):\n(.*?)(?=^  [\w-]+:\n|\Z)', trabajos, re.M | re.S):
        nj = nodo(slug('ci', nombre), f'CI: {nombre}', 'code', 'CI y verificación', rel(ci), kind='trabajo')
        enlace(fci, nj, 'contains')
        unir_archivos(nj, cuerpo, 'runs')
        for s in set(re.findall(r'docker compose (?:up -d (?:--build )?--wait|run --rm) (\w+)', cuerpo)):
            enlace(nj, slug('compose', s), 'starts')
        if 'verificar-db.sh' in cuerpo:
            enlace(nj, fs, 'runs')
        if 'npm run build' in cuerpo and (RAIZ / 'apps/api/package.json').exists():
            enlace(nj, archivo(RAIZ / 'apps/api/package.json', 'API: núcleo y autenticación'), 'builds')

    for p in sorted((RAIZ / 'tools').glob('*.py')):
        if p.name == Path(__file__).name:
            continue
        fp = archivo(p, 'Datos ficticios y plantillas')
        texto = leer(p)
        for nombre in re.findall(r'^def (\w+)\(', texto, re.M):
            enlace(fp, nodo(slug('py', rel(p), nombre), f'{nombre}()', 'code', 'Datos ficticios y plantillas', rel(p)), 'contains')
        for modulo in set(re.findall(r'^(?:from|import) ([\w.]+)', texto, re.M)):
            enlace(fp, nodo(slug('py', modulo), modulo, 'concept', 'Dependencias externas', external=True), 'imports')
    plantilla = RAIZ / 'plantillas/3s2.json'
    fpl = archivo(plantilla, 'Datos ficticios y plantillas')
    if (RAIZ / 'tools/gen_plantillas.py').exists():
        enlace(slug('f', 'tools/gen_plantillas.py'), fpl, 'generates')
    enlace(slug('f', 'db/semillas/00_configuraciones.sql'), fpl, 'loads')
    enlace(fpl, tabla('configuraciones'), 'stored_in')

    pub = RAIZ / 'apps/mobile/pubspec.yaml'
    if pub.exists():
        fp = archivo(pub, 'App móvil (Flutter)')
        es_pubspec = bool(re.search(r'^name:', leer(pub), re.M))
        nodos[fp]['label'] = rel(pub) + ('' if es_pubspec else ' (NO es un pubspec)')
        if (RAIZ / 'apps/mobile/lib').exists():
            for p in sorted((RAIZ / 'apps/mobile/lib').rglob('*.dart')):
                enlace(fp, archivo(p, 'App móvil (Flutter)'), 'contains')


# ---------------------------------------------------------------------------
# Capa semántica anterior (documentos y conceptos) y puentes hacia el código
# ---------------------------------------------------------------------------
PUENTES = [  # (concepto del grafo anterior, nodo de código, relación)
    ('api:tech_stack', 'f_apps_api_src_app_module_ts', 'implemented_by'),
    ('database:postgresql', 'f_db_schema_sql', 'implemented_by'),
    ('sync:engine', 'tt.sync_push()', 'implemented_by'),
    ('sync:engine', 'tt.sync_pull()', 'implemented_by'),
    ('risk:sync_conflicts', 'tt.ordenar_sync()', 'mitigated_by'),
    ('risk:sync_conflicts', 'tt.sync_push()', 'mitigated_by'),
    ('s0:day1', 'f_db_migrations_20261129000001_esquema_inicial_sql', 'delivered'),
    ('s0:day1', 'f_db_migrations_20261129000002_rol_aplicacion_sql', 'delivered'),
    ('s0:day1', 'ci_base_de_datos', 'delivered'),
    ('s0:day2', 'f_db_migrations_20261130000003_sincronizacion_y_login_sql', 'delivered'),
    ('s0:day2', 'f_apps_api_src_app_module_ts', 'delivered'),
    ('s0:day2', 'f_apps_api_test_aislamiento_mjs', 'delivered'),
    ('s0:days3_5', 'f_apps_mobile_pubspec_yaml', 'pending_in'),
    ('mobile:tech_stack', 'f_apps_mobile_pubspec_yaml', 'implemented_by'),
    ('diagram:3s2', 'f_plantillas_3s2_json', 'implemented_by'),
    ('screen:diagrama', 'tt.estado_posiciones', 'reads'),
    ('feature:intervenciones', 'tt.intervenciones', 'implemented_by'),
    ('feature:piezas', 'tt.piezas', 'implemented_by'),
    ('feature:novedades', 'tt.novedades', 'implemented_by'),
    ('feature:alertas', 'tt.tareas_programadas', 'implemented_by'),
    ('feature:alertas', 'tt.estado_posiciones', 'implemented_by'),
    ('feature:catalogo', 'tt.tipos_pieza', 'implemented_by'),
    ('feature:catalogo', 'tt.plantillas_tarea', 'implemented_by'),
    ('adr:011', 'f_db_semillas_10_flota_ficticia_sql', 'enforced_by'),
    ('tractotag_docs_s0', 's0:day2', 'tracks'),
]


def cargar_capa_semantica() -> tuple[list[dict], list[dict], list[dict]]:
    previo = SALIDA / 'graph.json'
    if not previo.exists():
        return [], [], []
    g = json.loads(leer(previo))
    externos = {'json', 'sys', 'openpyxl', 'openpyxl_styles', 'openpyxl_worksheet_datavalidation'}
    conservar = [n for n in g['nodes'] if n.get('_origin') != 'ast' and n['id'] not in externos
                 and not n['id'].startswith(('f_', 'tt.', 'ts_', 'ruta_', 'contrato_', 'compose_', 'ci_', 'npm_', 'py_'))]
    ids = {n['id'] for n in conservar}
    for n in conservar:
        n['source_file'] = re.sub(r'^[A-Za-z]:/.*?/tractotag/', '', n.get('source_file') or '')
        n['grupo'] = n.pop('community_name', None) or 'Documentación'
        n.pop('community', None)
    links = [l for l in g['links'] if l['source'] in ids and l['target'] in ids and l.get('_origin') != 'ast']
    hiper = g.get('hyperedges') or g.get('graph', {}).get('hyperedges') or []
    for h in hiper:
        if h['id'] == 'he:sync_data_flow':
            h['properties'].update({'push': 'POST /v1/sync/push (lotes idempotentes por lote_id)',
                                    'pull': 'GET /v1/sync/pull?cursor= (seq, candado por empresa)',
                                    'conflict_resolution': 'Hechos append-only (RN-09); dos piezas en una posición quedan por_revisar'})
            h['nodes'] = sorted(set(h['nodes']) | {'tt.sync_push()', 'tt.sync_pull()'})
    return conservar, links, hiper


# ---------------------------------------------------------------------------
# Comunidades, salida
# ---------------------------------------------------------------------------
def main() -> int:
    extraer_sql()
    extraer_pruebas_y_semillas()
    extraer_api()
    cobertura = extraer_contrato()
    extraer_infra()
    extraer_documentos()
    semanticos, enlaces_sem, hiper = cargar_capa_semantica()
    for n in semanticos:
        nodos.setdefault(n['id'], n)
    for l in enlaces_sem:
        enlaces.append(l)
    for a, b, r in PUENTES:
        if a in nodos and b in nodos:
            enlace(a, b, r, 'INFERRED')

    # Referencias a nodos que no existen (p. ej. una tabla borrada) se descartan.
    validos = sorted((e for e in enlaces if e['source'] in nodos and e['target'] in nodos),
                     key=lambda e: (e['source'], e['relation'], e['target']))

    grado = Counter()
    for e in validos:
        grado[e['source']] += 1
        grado[e['target']] += 1
    grupos = Counter(n['grupo'] for n in nodos.values())
    orden = [g for g, _ in grupos.most_common()]
    cid = {g: i for i, g in enumerate(orden)}
    lista = []
    for n in sorted(nodos.values(), key=lambda x: (cid[x['grupo']], x['id'])):
        n = dict(n)
        n['community'] = cid[n.pop('grupo')]
        n['community_name'] = orden[n['community']]
        lista.append(n)

    SALIDA.mkdir(exist_ok=True)
    grafo = {'directed': True, 'multigraph': False,
             'graph': {'hyperedges': hiper, 'schema_version': 1,
                       'generator': 'tools/actualizar_grafo.py (capa de código) + graphify 0.9.123 (capa semántica previa)'},
             'nodes': lista, 'links': validos, 'hyperedges': hiper}
    (SALIDA / 'graph.json').write_text(json.dumps(grafo, ensure_ascii=False, indent=None), encoding='utf-8')
    escribir_html(lista, validos, orden, grupos, grado)
    escribir_reporte(lista, validos, orden, grupos, grado, cobertura, hiper)
    print(f'{len(lista)} nodos · {len(validos)} enlaces · {len(orden)} comunidades → {SALIDA.relative_to(RAIZ)}/')
    return 0


def escribir_html(lista, validos, orden, grupos, grado) -> None:
    plantilla = SALIDA / 'graph.html'
    if not plantilla.exists():
        print('No hay graph.html de Graphify para usar como plantilla; se omite el HTML.', file=sys.stderr)
        return
    h = leer(plantilla)
    color = lambda c: PALETA[c % len(PALETA)]
    raw_nodes = [{
        'id': n['id'], 'label': n['label'],
        'color': {'background': color(n['community']), 'border': color(n['community']),
                  'highlight': {'background': '#ffffff', 'border': color(n['community'])}},
        'size': round(min(10 + grado[n['id']] * 5 / 3, 45), 1), 'font': {'size': 12, 'color': '#ffffff'},
        'title': n['label'], 'community': n['community'], 'community_name': n['community_name'],
        'source_file': n.get('source_file', ''), 'file_type': n.get('file_type', ''), 'degree': grado[n['id']],
    } for n in lista]
    raw_edges = [{
        'from': e['source'], 'to': e['target'], 'label': e['relation'],
        'title': f"{e['relation']} [{e.get('confidence', 'EXTRACTED')}]",
        'dashes': e.get('confidence') == 'INFERRED', 'width': 1 if e.get('confidence') == 'INFERRED' else 2,
        'color': {'opacity': 0.7}, 'confidence': e.get('confidence', 'EXTRACTED'),
    } for e in validos]
    esc = lambda s: s.replace('&', '&amp;').replace('<', '&lt;')
    legend = [{'cid': i, 'color': color(i), 'label': esc(g), 'count': grupos[g]} for i, g in enumerate(orden)]
    dump = lambda x: json.dumps(x, ensure_ascii=False).replace('</', '<\\/')
    h = re.sub(r'const RAW_NODES = \[.*?\];\n', lambda _: f'const RAW_NODES = {dump(raw_nodes)};\n', h, count=1, flags=re.S)
    h = re.sub(r'const RAW_EDGES = \[.*?\];\n', lambda _: f'const RAW_EDGES = {dump(raw_edges)};\n', h, count=1, flags=re.S)
    h = re.sub(r'const LEGEND = \[.*?\];\n', lambda _: f'const LEGEND = {dump(legend)};\n', h, count=1, flags=re.S)
    h = re.sub(r'<div id="stats">.*?</div>',
               f'<div id="stats">{len(lista)} nodos &middot; {len(validos)} enlaces &middot; {len(orden)} comunidades</div>', h)
    h = re.sub(r'<title>.*?</title>', '<title>Tractotag - grafo del repositorio</title>', h)
    plantilla.write_text(h, encoding='utf-8')


def escribir_reporte(lista, validos, orden, grupos, grado, cobertura, hiper) -> None:
    por_id = {n['id']: n for n in lista}
    codigo = [n for n in lista if n.get('_origin') == 'ast' and not n.get('external')]
    inferidos = sum(1 for e in validos if e.get('confidence') == 'INFERRED')
    L = []
    w = L.append
    w(f'# Reporte del grafo — Tractotag ({date.today().isoformat()})\n')
    w('Generado con `tools/actualizar_grafo.py`: la capa de código se extrae con reglas fijas del repositorio actual;')
    w('los nodos de documentos y conceptos son los de Graphify 0.9.123 (29 nov), conservados sin cambios.\n')
    w('## Resumen')
    w(f'- {len(lista)} nodos · {len(validos)} enlaces · {len(orden)} comunidades (agrupadas por módulo, no por Leiden)')
    w(f'- Código: {len(codigo)} nodos. Documentos y conceptos: {len(lista) - len(codigo)}.')
    w(f'- Enlaces EXTRACTED: {len(validos) - inferidos} · INFERRED: {inferidos} (puentes concepto → código, línea punteada)\n')

    hay = lambda a, b, r=None: any(e['source'] == a and e['target'] == b and (r is None or e['relation'] == r) for e in validos)
    existe = lambda i: i in por_id
    ruta = lambda c: RUTAS.get(c, '')
    m1, m2, m3 = ('f_db_migrations_20261129000001_esquema_inicial_sql', 'f_db_migrations_20261129000002_rol_aplicacion_sql',
                  'f_db_migrations_20261130000003_sincronizacion_y_login_sql')
    criterios = [
        ('1', 'Migraciones con dbmate y rol tt_app', existe(m1) and existe(m2)),
        ('1', 'Semillas ficticias de dos empresas', hay('f_db_semillas_10_flota_ficticia_sql', 'tt.empresas', 'seeds')),
        ('1', 'CI corre la verificación de la base', hay('ci_base_de_datos', 'f_scripts_verificar_db_sh')),
        ('2', 'Login implementa el contrato', hay(ruta('POST /v1/auth/login'), 'contrato_post_v1_auth_login')),
        ('2', 'Push y pull implementan el contrato', hay(ruta('POST /v1/sync/push'), 'contrato_post_v1_sync_push')
                                                  and hay(ruta('GET /v1/sync/pull'), 'contrato_get_v1_sync_pull')),
        ('2', 'Push y pull exigen token (guardia JWT)', hay(ruta('POST /v1/sync/push'), 'ts_jwtguard', 'protected_by')
                                                     and hay(ruta('GET /v1/sync/pull'), 'ts_jwtguard', 'protected_by')),
        ('2', 'La sincronización corre en PostgreSQL con RLS', hay(ruta('POST /v1/sync/push'), 'tt.sync_push()', 'calls')
                                                            and hay('tt.sync_push()', 'tt.empresa_actual()', 'calls')),
        ('2', 'El cursor no se salta filas (candado por empresa)', hay('tt.vehiculos', 'tt.ordenar_sync()', 'trigger')
                                                                and hay('tt.sync_pull()', 'tt.llave_candado_sync()', 'calls')),
        ('2', 'Pruebas SQL de login y sincronización', hay('f_db_pruebas_sync_sql', 'tt.sync_push()', 'tests')),
        ('2', 'Prueba de aislamiento por HTTP, y CI la corre', hay('f_apps_api_test_aislamiento_mjs', ruta('GET /v1/sync/pull'), 'tests')
                                                            and hay('ci_api', 'f_apps_api_test_aislamiento_mjs', 'runs')),
        ('3', 'App Flutter con Drift/SQLCipher y cola de salida', (RAIZ / 'apps/mobile/lib').exists()),
        ('4', 'Diagrama 3S2 en la app', any('diagrama' in n['source_file'] for n in lista if n['source_file'].endswith('.dart'))),
        ('5', 'CI genera el APK', 'flutter build apk' in leer(RAIZ / '.github/workflows/ci.yml')),
    ]
    w('## Cumplimiento del plan S0 (comprobado sobre el grafo)')
    w('| Día | Criterio | Estado |')
    w('| --- | --- | --- |')
    for dia, criterio, ok in criterios:
        w(f"| {dia} | {criterio} | {'✅' if ok else '❌ pendiente'} |")
    w('\nLo que el grafo no puede comprobar: que CI esté en verde, el tiempo del diagrama en gama baja y las cartas de intención.\n')

    w('## Nodos con más conexiones (sin contar archivos ni dependencias externas)')
    centrales = [n for n in lista if not n['id'].startswith('f_') and not n.get('external')]
    for i, n in enumerate(sorted(centrales, key=lambda n: -grado[n['id']])[:12], 1):
        w(f"{i}. `{n['label']}` — {grado[n['id']]} enlaces ({n['community_name']})")
    w('')

    w('## Cobertura del contrato OpenAPI')
    hechas = [c for c, h in cobertura if h]
    w(f'{len(hechas)} de {len(cobertura)} operaciones implementadas en `apps/api`.\n')
    w('| Operación | API |')
    w('| --- | --- |')
    for c, h in cobertura:
        w(f"| `{c}` | {'sí' if h else '—'} |")
    extra = sorted(set(RUTAS) - {c for c, _ in cobertura})
    if extra:
        w(f"\nRutas fuera del contrato: {', '.join(f'`{r}`' for r in extra)}.")
    w('')

    w('## Funciones SQL y quién las llama (código, pruebas o triggers)')
    for f in sorted(x for x in por_id if x.startswith('tt.') and x.endswith('()')):
        entran = sorted({por_id[e['source']]['label'] for e in validos if e['target'] == f and e['relation'] in ('calls', 'tests', 'trigger')})
        w(f"- `{f}` ← {len(entran)}: {', '.join(entran[:6])}{'…' if len(entran) > 6 else ''}")
    w('')

    w('## Comunidades')
    for i, g in enumerate(orden):
        miembros = sorted((n for n in lista if n['community'] == i), key=lambda n: -grado[n['id']])
        w(f"### {i} — {g} ({grupos[g]} nodos)")
        w(', '.join(f"`{n['label']}`" for n in miembros[:10]) + (' …' if len(miembros) > 10 else ''))
        w('')

    w('## Hiperenlaces (de la capa semántica)')
    for h in hiper:
        w(f"- **{h['label']}** — {', '.join(h['nodes'])}")
    w('')

    aislados = [n for n in codigo if grado[n['id']] <= 1 and n.get('kind') not in ('operacion',)]
    w('## Vacíos')
    pendientes = [c for c, h in cobertura if not h]
    w(f"- Operaciones del contrato sin implementar: {len(pendientes)} (ver tabla). Son las de S1 en adelante.")
    if not (RAIZ / 'apps/mobile/lib').exists():
        w('- `apps/mobile` solo tiene `pubspec.yaml` y README: la app Flutter (días 3 a 5 de S0) no existe todavía.')
    w(f"- Nodos de código con una conexión o ninguna: {len(aislados)}"
      + (f" ({', '.join('`' + n['label'] + '`' for n in aislados[:8])}{'…' if len(aislados) > 8 else ''})" if aislados else ''))
    (SALIDA / 'GRAPH_REPORT.md').write_text('\n'.join(L) + '\n', encoding='utf-8')


if __name__ == '__main__':
    sys.exit(main())
