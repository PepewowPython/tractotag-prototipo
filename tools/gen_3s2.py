"""Genera la plantilla de posiciones de la configuración 3S2 (tractocamión de 3 ejes + semirremolque de 2 ejes).

Convención de códigos:  {UNIDAD}{EJE}-{LADO}-{TIPO}[-{SUB}]
  UNIDAD: T = tractocamión, R = remolque (semirremolque)
  EJE:    1..n, contado desde adelante en cada unidad; se omite en posiciones de la unidad completa
  LADO:   I = izquierdo, D = derecho (visto desde la cabina mirando hacia adelante)
  TIPO:   LLA llanta, BAL ballesta, FRE freno, AMO amortiguador, ... (ver SISTEMAS)
  SUB:    EXT / INT para llantas dobles; GRA grapas en U, BUJ bujes, PAS pasadores y gemelos (hijos de BAL)

Coordenadas: vista en planta, lienzo de 300 x 940, cabina arriba. Las posiciones hijas (padre != null)
no se dibujan: se abren al tocar su posición padre.
"""
import json
import sys

SISTEMAS = {
    "LLA": "ruedas",
    "BAL": "suspension",
    "GRA": "suspension",
    "BUJ": "suspension",
    "PAS": "suspension",
    "AMO": "suspension",
    "FRE": "frenos",
    "MOT": "motor",
    "CAJ": "transmision",
    "DIF": "transmision",
    "QUI": "acople",
    "BAT": "electrico",
    "LUC": "electrico",
    "PLU": "cabina",
    "AIR": "frenos",
}

NOMBRES = {
    "LLA": "Llanta",
    "BAL": "Ballesta",
    "GRA": "Grapas en U",
    "BUJ": "Bujes de ballesta",
    "PAS": "Pasadores y gemelos",
    "AMO": "Amortiguador",
    "FRE": "Freno (bandas, campana, racha)",
    "MOT": "Motor (aceite, filtros, correas, refrigerante)",
    "CAJ": "Caja de cambios (aceite)",
    "DIF": "Diferencial (aceite)",
    "QUI": "Quinta rueda",
    "BAT": "Baterías",
    "LUC": "Luces",
    "PLU": "Plumillas",
    "AIR": "Sistema de aire (secador, tanques)",
}

LADOS = {"I": "izquierdo", "D": "derecho"}

posiciones = []


def add(codigo, tipo, unidad, eje=None, lado=None, sub=None, x=0, y=0, w=0, h=0, padre=None, orden=None):
    nombre = NOMBRES[tipo]
    if sub in ("EXT", "INT"):
        nombre += " exterior" if sub == "EXT" else " interior"
    if eje is not None:
        nombre += f", eje {eje}"
    if lado is not None:
        nombre += f", lado {LADOS[lado]}"
    posiciones.append({
        "codigo": codigo,
        "nombre": nombre,
        "unidad": unidad,
        "sistema": SISTEMAS[tipo],
        "tipo": tipo,
        "eje": eje,
        "lado": lado,
        "padre": padre,
        "forma": None if padre else {"x": x, "y": y, "w": w, "h": h},
        "orden": orden if orden is not None else len(posiciones),
    })


def eje(unidad, n, y, dobles, amortiguador=False):
    """Agrega llantas, frenos, ballestas (con sus hijos) y amortiguadores de un eje.

    Columnas (x): llantas en los bordes, luego freno, luego ballesta; el centro (128-172) queda libre
    para diferencial, caja, motor y quinta rueda.
    """
    for lado in ("I", "D"):
        izq = lado == "I"
        if dobles:
            add(f"{unidad}{n}-{lado}-LLA-EXT", "LLA", unidad, n, lado, "EXT", 16 if izq else 256, y - 26, 28, 52)
            add(f"{unidad}{n}-{lado}-LLA-INT", "LLA", unidad, n, lado, "INT", 46 if izq else 226, y - 26, 28, 52)
        else:
            add(f"{unidad}{n}-{lado}-LLA", "LLA", unidad, n, lado, None, 30 if izq else 242, y - 26, 28, 52)
        add(f"{unidad}{n}-{lado}-FRE", "FRE", unidad, n, lado, None, 78 if izq else 204, y - 9, 18, 18)
        bal = f"{unidad}{n}-{lado}-BAL"
        add(bal, "BAL", unidad, n, lado, None, 100 if izq else 176, y - 25, 24, 50)
        for sub in ("GRA", "BUJ", "PAS"):
            add(f"{bal}-{sub}", sub, unidad, n, lado, sub, padre=bal)
        if amortiguador:
            add(f"{unidad}{n}-{lado}-AMO", "AMO", unidad, n, lado, None, 100 if izq else 176, y + 30, 24, 20)


# Tractocamión: eje 1 direccional (sencillo), ejes 2 y 3 motrices en tándem (dobles)
add("T-PLU", "PLU", "T", x=60, y=2, w=180, h=10)
add("T-MOT", "MOT", "T", x=128, y=20, w=44, h=50)
eje("T", 1, 90, dobles=False, amortiguador=True)
add("T-CAJ", "CAJ", "T", x=128, y=150, w=44, h=40)
add("T-BAT", "BAT", "T", x=20, y=160, w=40, h=40)
add("T-AIR", "AIR", "T", x=230, y=150, w=50, h=26)
add("T-LUC", "LUC", "T", x=230, y=190, w=50, h=20)
eje("T", 2, 270, dobles=True)
eje("T", 3, 340, dobles=True)
add("T2-DIF", "DIF", "T", eje=2, x=128, y=258, w=44, h=24)
add("T3-DIF", "DIF", "T", eje=3, x=128, y=328, w=44, h=24)
add("T-QUI", "QUI", "T", x=128, y=294, w=44, h=26)

# Semirremolque: dos ejes en tándem (dobles)
eje("R", 1, 790, dobles=True)
eje("R", 2, 860, dobles=True)
add("R-LUC", "LUC", "R", x=110, y=900, w=80, h=20)

plantilla = {
    "codigo": "3S2",
    "nombre": "Tractocamión de 3 ejes con semirremolque de 2 ejes",
    "version": 1,
    "lienzo": {"ancho": 300, "alto": 940},
    "unidades": [
        {"codigo": "T", "nombre": "Tractocamión", "contorno": {"x": 16, "y": 0, "w": 268, "h": 380}},
        {"codigo": "R", "nombre": "Semirremolque", "contorno": {"x": 16, "y": 400, "w": 268, "h": 536}},
    ],
    "posiciones": posiciones,
}

# Validaciones básicas
codigos = [p["codigo"] for p in posiciones]
assert len(codigos) == len(set(codigos)), "códigos repetidos"
for p in posiciones:
    assert p["padre"] is None or p["padre"] in codigos, p
    f = p["forma"]
    if f:
        assert 0 <= f["x"] and f["x"] + f["w"] <= 300 and 0 <= f["y"] and f["y"] + f["h"] <= 940, p

llantas = sum(1 for p in posiciones if p["tipo"] == "LLA")
assert llantas == 18, llantas

out = sys.argv[1] if len(sys.argv) > 1 else "plantilla-3s2.json"
with open(out, "w", encoding="utf-8") as fh:
    json.dump(plantilla, fh, ensure_ascii=False, indent=2)
print(f"{out}: {len(posiciones)} posiciones, {llantas} llantas")
