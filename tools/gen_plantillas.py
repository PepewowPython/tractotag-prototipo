"""Genera las plantillas de posiciones: tractocamión 3S2 con semirremolque, semirremolque de 3 ejes, camiones y buses.

Uso: python3 tools/gen_plantillas.py [carpeta]   (por defecto, plantillas/)

Convención de códigos:  {UNIDAD}{EJE}-{LADO}-{TIPO}[-{SUB}]
  UNIDAD: T = vehículo con motor (tractocamión, camión o bus), R = remolque (semirremolque)
  EJE:    1..n, contado desde adelante en cada unidad; se omite en posiciones de la unidad completa
  LADO:   I = izquierdo, D = derecho (visto desde la cabina mirando hacia adelante)
  TIPO:   LLA llanta, BAL ballesta, FRE freno, AMO amortiguador, ... (ver SISTEMAS)
  SUB:    EXT / INT para llantas dobles; GRA grapas en U, BUJ bujes, PAS pasadores y gemelos (hijos de BAL)

"solo" dice qué vehículos tienen esa posición: los de suspensión de ballesta o neumática, los diésel, a gas o
a gasolina, los de freno de aire o hidráulico. Si es una lista, basta uno. Sin "solo", todos.
La suspensión es la trasera: el eje direccional lleva ballesta y amortiguador, menos en los buses, donde es la de todo el vehículo.

Coordenadas: vista en planta, lienzo de 300 x 940, cabina arriba. Las posiciones hijas (padre != null)
no se dibujan: se abren al tocar su posición padre.
"""
import json
import pathlib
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
    "HID": "frenos",
    "PUE": "carroceria",
    "CLI": "carroceria",
    "SAL": "carroceria",
    "EQU": "carroceria",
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
    "HID": "Frenos hidráulicos (líquido, bomba)",
    "PUE": "Puertas",
    "CLI": "Aire acondicionado",
    "SAL": "Sillas y salidas de emergencia",
    "EQU": "Extintor y botiquín",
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


MOTOR = ("FIA", "FIC", "FIR", "COR", "BOM", "RAD", "TUR", "INY", "CHI", "POS", "SOP", "ALT", "ARR")
SOLO_MOTOR = {"POS": {"combustible": "diesel"}, "INY": {"combustible": ["diesel", "gasolina"]}, "CHI": {"combustible": ["gas", "gasolina"]}}


def motor(y, h):
    add("T-MOT", "MOT", "T", x=128, y=y, w=44, h=h)


def partes_de_motor():
    for sub in MOTOR:
        add(f"T-MOT-{sub}", sub, "T", padre="T-MOT", solo=SOLO_MOTOR.get(sub))


def eje_liviano(n, y, dobles, aire_adelante=False, direccional=False):
    """Eje de camión o bus. A diferencia del tractocamión, atrás hay amortiguador con cualquier suspensión."""
    for lado in ("I", "D"):
        izq = lado == "I"
        if dobles:
            add(f"T{n}-{lado}-LLA-EXT", "LLA", "T", n, lado, "EXT", 16 if izq else 256, y - 26, 28, 52)
            add(f"T{n}-{lado}-LLA-INT", "LLA", "T", n, lado, "INT", 46 if izq else 226, y - 26, 28, 52)
        else:
            add(f"T{n}-{lado}-LLA", "LLA", "T", n, lado, None, 30 if izq else 242, y - 26, 28, 52)
        add(f"T{n}-{lado}-FRE", "FRE", "T", n, lado, None, 78 if izq else 204, y - 9, 18, 18)
        for sub in ("BAN", "CAM"):
            add(f"T{n}-{lado}-FRE-{sub}", sub, "T", n, lado, padre=f"T{n}-{lado}-FRE")
        x = 100 if izq else 176
        fija = direccional and not aire_adelante
        bal, solo = f"T{n}-{lado}-BAL", None if fija else {"suspension": "ballesta"}
        add(bal, "BAL", "T", n, lado, None, x, y - 25, 24, 50, solo=solo)
        for sub in ("GRA", "BUJ", "PAS"):
            add(f"{bal}-{sub}", sub, "T", n, lado, sub, padre=bal, solo=solo)
        if not fija:
            add(f"T{n}-{lado}-BOL", "BOL", "T", n, lado, None, x, y - 25, 24, 50, solo={"suspension": "neumatica"})
        add(f"T{n}-{lado}-AMO", "AMO", "T", n, lado, None, x, y + 30, 24, 20)


def costados():
    add("T-BAT", "BAT", "T", x=20, y=136, w=40, h=36)
    add("T-AIR", "AIR", "T", x=230, y=136, w=50, h=20, solo={"frenos": "aire"})
    add("T-HID", "HID", "T", x=230, y=136, w=50, h=20, solo={"frenos": "hidraulico"})
    add("T-LUC", "LUC", "T", x=230, y=160, w=50, h=16)


def tractocamion():
    # Eje 1 direccional (sencillo), ejes 2 y 3 motrices en tándem (dobles)
    add("T-PLU", "PLU", "T", x=60, y=2, w=180, h=10)
    motor(20, 50)
    eje("T", 1, 90, dobles=False, direccional=True)
    partes_de_motor()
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

    semirremolque([790, 860])


def semirremolque(ejes):
    """Ejes juntos, atrás, con llantas dobles. ejes: a qué altura va cada uno; la app dibuja desde y = 672."""
    for n, y in enumerate(ejes, 1):
        eje("R", n, y, dobles=True)
    add("R-VAL", "VAL", "R", x=128, y=818, w=44, h=14, solo={"suspension": "neumatica"})
    add("R-LUC", "LUC", "R", x=110, y=900, w=80, h=20)


def camion(ejes, dobles=True):
    """ejes: a qué altura va cada eje trasero. El motor va debajo de la cabina."""
    add("T-PLU", "PLU", "T", x=60, y=2, w=180, h=10)
    motor(20, 50)
    partes_de_motor()
    eje_liviano(1, 90, dobles=False, direccional=True)
    add("T-EMB", "EMB", "T", x=134, y=112, w=32, h=20)
    add("T-CAJ", "CAJ", "T", x=128, y=138, w=44, h=36)
    add("T-CAR", "CAR", "T", x=140, y=180, w=20, h=ejes[0] - 200)
    costados()
    add("T-VAL", "VAL", "T", x=230, y=180, w=50, h=16, solo={"suspension": "neumatica"})
    for n, y in enumerate(ejes, 2):
        eje_liviano(n, y, dobles)
        add(f"T{n}-DIF", "DIF", "T", eje=n, x=128, y=y - 12, w=44, h=24)


def bus(ejes, dobles=True):
    """El motor va atrás, como en los buses de línea. En los microbuses con motor adelante cambia el dibujo, no las piezas."""
    add("T-PLU", "PLU", "T", x=60, y=2, w=180, h=10)
    add("T-PUE", "PUE", "T", x=276, y=20, w=14, h=38)
    eje_liviano(1, 90, dobles=False, aire_adelante=True, direccional=True)
    add("T-CLI", "CLI", "T", x=128, y=118, w=44, h=24)
    add("T-SAL", "SAL", "T", x=128, y=150, w=44, h=24)
    add("T-SAL-EQU", "EQU", "T", padre="T-SAL")
    costados()
    add("T-VAL", "VAL", "T", x=230, y=180, w=50, h=16, solo={"suspension": "neumatica"})
    for n, y in enumerate(ejes, 2):
        eje_liviano(n, y, dobles and n == 2)
    y = ejes[0]
    add("T2-DIF", "DIF", "T", eje=2, x=128, y=y - 12, w=44, h=24)
    add("T-CAJ", "CAJ", "T", x=128, y=y + 18, w=44, h=28)
    add("T-CAJ-CAR", "CAR", "T", padre="T-CAJ")
    add("T-EMB", "EMB", "T", x=134, y=304, w=32, h=16)
    motor(326, 44)
    partes_de_motor()


UNIDAD_R = [{"codigo": "R", "nombre": "Semirremolque", "contorno": {"x": 16, "y": 400, "w": 268, "h": 536}}]
UNIDAD_T = [{"codigo": "T", "nombre": "Vehículo", "contorno": {"x": 16, "y": 0, "w": 268, "h": 376}}]
# código, nombre, qué tipos de vehículo la usan, llantas, cómo se arma
PLANTILLAS = [
    ("3S2", "Tractocamión de 3 ejes con semirremolque de 2 ejes", ["tractocamion", "remolque"], 18, tractocamion),
    ("S3", "Semirremolque de 3 ejes", ["remolque"], 12, lambda: semirremolque([720, 790, 860])),
    ("C2", "Camión de 2 ejes, llantas dobles atrás", ["camion"], 6, lambda: camion([270])),
    ("C2S", "Camión de 2 ejes, llantas sencillas atrás", ["camion"], 4, lambda: camion([270], dobles=False)),
    ("C3", "Camión de 3 ejes (dobletroque)", ["camion"], 10, lambda: camion([232, 322])),
    ("B2", "Bus o buseta de 2 ejes, llantas dobles atrás", ["bus"], 6, lambda: bus([250])),
    ("B2S", "Microbús de 2 ejes, llantas sencillas atrás", ["bus"], 4, lambda: bus([250], dobles=False)),
    ("B3", "Bus de 3 ejes", ["bus"], 8, lambda: bus([228, 316])),
]


def compatibles(a, b):
    """Si dos posiciones pueden estar en el mismo vehículo."""
    lista = lambda v: v if isinstance(v, list) else [v]
    return all(set(lista(v)) & set(lista(b["solo"][k])) for k, v in a.get("solo", {}).items() if k in b.get("solo", {}))


carpeta = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "plantillas")
for codigo, nombre, tipos, llantas, armar in PLANTILLAS:
    posiciones.clear()
    armar()
    codigos = [p["codigo"] for p in posiciones]
    assert len(codigos) == len(set(codigos)), f"{codigo}: códigos repetidos"
    alto = 940 if "remolque" in tipos else 380
    for i, p in enumerate(posiciones):
        assert p["padre"] is None or p["padre"] in codigos, p
        f = p["forma"]
        if not f:
            continue
        assert 0 <= f["x"] and f["x"] + f["w"] <= 300 and 0 <= f["y"] and f["y"] + f["h"] <= alto and f["h"] > 0, p
        for q in posiciones[:i]:
            g = q["forma"]
            assert not g or not compatibles(p, q) or f["x"] >= g["x"] + g["w"] or g["x"] >= f["x"] + f["w"] \
                or f["y"] >= g["y"] + g["h"] or g["y"] >= f["y"] + f["h"], f"{codigo}: se pisan {p['codigo']} y {q['codigo']}"
    n = sum(p["tipo"] == "LLA" for p in posiciones)
    assert n == llantas, f"{codigo}: {n} llantas"
    unidades = [
        {"codigo": "T", "nombre": "Tractocamión", "contorno": {"x": 16, "y": 0, "w": 268, "h": 380}},
        *UNIDAD_R,
    ] if codigo == "3S2" else UNIDAD_R if tipos == ["remolque"] else UNIDAD_T
    plantilla = {"codigo": codigo, "nombre": nombre, "version": 3 if codigo == "3S2" else 1, "tipos": tipos,
                 "lienzo": {"ancho": 300, "alto": alto}, "unidades": unidades, "posiciones": posiciones}
    with open(carpeta / f"{codigo.lower()}.json", "w", encoding="utf-8") as fh:
        json.dump(plantilla, fh, ensure_ascii=False, indent=2)
    print(f"{codigo}: {len(posiciones)} posiciones, {n} llantas")
