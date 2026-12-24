"""Genera la plantilla de posiciones de la configuración 3S2 (tractocamión de 3 ejes + semirremolque de 2 ejes).

Convención de códigos:  {UNIDAD}{EJE}-{LADO}-{TIPO}[-{SUB}]
  UNIDAD: T = tractocamión, R = remolque (semirremolque)
  EJE:    1..n, contado desde adelante en cada unidad; se omite en posiciones de la unidad completa
  LADO:   I = izquierdo, D = derecho (visto desde la cabina mirando hacia adelante)
  TIPO:   LLA llanta, BAL ballesta, FRE freno, AMO amortiguador, ... (ver SISTEMAS)
  SUB:    EXT / INT para llantas dobles; GRA grapas en U, BUJ bujes, PAS pasadores y gemelos (hijos de BAL)

"solo" dice qué vehículos tienen esa posición: los de suspensión de ballesta o neumática, los diésel o a gas. Sin "solo", todos.
La suspensión es la trasera: el eje direccional siempre lleva ballesta y amortiguador.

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
    "BOL": "suspension",
    "VAL": "suspension",
    "FRE": "frenos",
    "BAN": "frenos",
    "CAM": "frenos",
    "MOT": "motor",
    "FIA": "motor",
    "FIC": "motor",
    "FIR": "motor",
    "COR": "motor",
    "BOM": "motor",
    "RAD": "motor",
    "TUR": "motor",
    "INY": "motor",
    "CHI": "motor",
    "POS": "motor",
    "SOP": "motor",
    "ALT": "electrico",
    "ARR": "electrico",
    "EMB": "transmision",
    "CAR": "transmision",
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
    "BOL": "Bolsa de aire",
    "VAL": "Válvula niveladora",
    "FRE": "Freno (bandas, campana, racha)",
    "BAN": "Bandas o pastillas",
    "CAM": "Campana o disco",
    "MOT": "Motor (aceite, filtros, correas, refrigerante)",
    "FIA": "Filtro de aceite",
    "FIC": "Filtro de combustible",
    "FIR": "Filtro de aire",
    "COR": "Correa y tensor",
    "BOM": "Bomba de agua",
    "RAD": "Radiador, mangueras y termostato",
    "TUR": "Turbo",
    "INY": "Inyectores",
    "CHI": "Bujías y bobinas",
    "POS": "Filtro de partículas y urea",
    "SOP": "Soportes de motor",
    "ALT": "Alternador",
    "ARR": "Motor de arranque",
    "EMB": "Embrague (clutch)",
    "CAR": "Cardán y crucetas",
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


def add(codigo, tipo, unidad, eje=None, lado=None, sub=None, x=0, y=0, w=0, h=0, padre=None, orden=None, solo=None):
    nombre = NOMBRES[tipo]
    if sub in ("EXT", "INT"):
        nombre += " exterior" if sub == "EXT" else " interior"
    if eje is not None:
        nombre += f", eje {eje}"
    if lado is not None:
        nombre += f", lado {LADOS[lado]}"
    p = {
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
    }
    if solo:
        p["solo"] = solo
    posiciones.append(p)


def eje(unidad, n, y, dobles, direccional=False):
    """Agrega llantas, frenos, ballestas (con sus hijos) o bolsas de aire, y amortiguadores de un eje.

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
        for sub in ("BAN", "CAM"):
            add(f"{unidad}{n}-{lado}-FRE-{sub}", sub, unidad, n, lado, padre=f"{unidad}{n}-{lado}-FRE")
        bal = f"{unidad}{n}-{lado}-BAL"
        solo = None if direccional else {"suspension": "ballesta"}
        add(bal, "BAL", unidad, n, lado, None, 100 if izq else 176, y - 25, 24, 50, solo=solo)
        for sub in ("GRA", "BUJ", "PAS"):
            add(f"{bal}-{sub}", sub, unidad, n, lado, sub, padre=bal, solo=solo)
        if direccional:
            add(f"{unidad}{n}-{lado}-AMO", "AMO", unidad, n, lado, None, 100 if izq else 176, y + 30, 24, 20)
        else:
            aire = {"suspension": "neumatica"}
            add(f"{unidad}{n}-{lado}-BOL", "BOL", unidad, n, lado, None, 100 if izq else 176, y - 25, 24, 27, solo=aire)
            add(f"{unidad}{n}-{lado}-AMO", "AMO", unidad, n, lado, None, 100 if izq else 176, y + 5, 24, 20, solo=aire)


# Tractocamión: eje 1 direccional (sencillo), ejes 2 y 3 motrices en tándem (dobles)
add("T-PLU", "PLU", "T", x=60, y=2, w=180, h=10)
add("T-MOT", "MOT", "T", x=128, y=20, w=44, h=50)
eje("T", 1, 90, dobles=False, direccional=True)
for sub in ("FIA", "FIC", "FIR", "COR", "BOM", "RAD", "TUR", "INY", "CHI", "POS", "SOP", "ALT", "ARR"):
    solo = {"INY": {"combustible": "diesel"}, "POS": {"combustible": "diesel"}, "CHI": {"combustible": "gas"}}.get(sub)
    add(f"T-MOT-{sub}", sub, "T", padre="T-MOT", solo=solo)
add("T-EMB", "EMB", "T", x=134, y=120, w=32, h=22)
add("T-CAJ", "CAJ", "T", x=128, y=150, w=44, h=40)
add("T-BAT", "BAT", "T", x=20, y=160, w=40, h=40)
add("T-AIR", "AIR", "T", x=230, y=150, w=50, h=26)
add("T-LUC", "LUC", "T", x=230, y=190, w=50, h=20)
add("T-CAR", "CAR", "T", x=140, y=200, w=20, h=46)
add("T-VAL", "VAL", "T", x=230, y=216, w=50, h=20, solo={"suspension": "neumatica"})
eje("T", 2, 270, dobles=True)
eje("T", 3, 340, dobles=True)
add("T2-DIF", "DIF", "T", eje=2, x=128, y=258, w=44, h=24)
add("T3-DIF", "DIF", "T", eje=3, x=128, y=328, w=44, h=24)
add("T-QUI", "QUI", "T", x=128, y=294, w=44, h=26)

# Semirremolque: dos ejes en tándem (dobles)
eje("R", 1, 790, dobles=True)
eje("R", 2, 860, dobles=True)
add("R-VAL", "VAL", "R", x=128, y=818, w=44, h=14, solo={"suspension": "neumatica"})
add("R-LUC", "LUC", "R", x=110, y=900, w=80, h=20)

plantilla = {
    "codigo": "3S2",
    "nombre": "Tractocamión de 3 ejes con semirremolque de 2 ejes",
    "version": 2,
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
