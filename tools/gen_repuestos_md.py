"""Arma docs/repuestos-y-modelos.md desde los catálogos de la app (apps/mobile/assets/catalogo/).

Uso: python3 tools/gen_repuestos_md.py
"""
import json
import pathlib
from urllib.parse import urlparse

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CATALOGO = RAIZ / "apps/mobile/assets/catalogo"
leer = lambda n: json.loads((CATALOGO / f"{n}.json").read_text(encoding="utf-8"))
modelos, repuestos, ficha, tablero = leer("modelos"), leer("repuestos"), leer("ficha"), leer("tablero")
URGENCIA = {"pare": "No siga", "pronto": "Atiéndala pronto", "atento": "Tenga en cuenta"}

CLASES = {"LLA": "Llanta", "FIA": "Filtro de aceite", "FIC": "Filtro de combustible", "FIR": "Filtro de aire", "EMB": "Embrague",
          "AMO": "Amortiguador", "BOL": "Bolsa de aire", "ARR": "Motor de arranque", "ALT": "Alternador", "CHI": "Bujías",
          "COR": "Correa y tensor", "TUR": "Turbo", "BAN": "Bandas", "CAM": "Campana", "INY": "Inyectores", "CAR": "Cardán y crucetas",
          "BAT": "Batería", "QUI": "Quinta rueda"}
TIPOS = {"tractocamion": "Tractocamión", "camion": "Camión", "bus": "Bus", "remolque": "Remolque"}
fuente = lambda x: f"[{urlparse(x['fuente']).netloc.removeprefix('www.')}]({x['fuente']})" if x.get("fuente") else ""
para = lambda lista: ", ".join(" ".join(filter(None, (p["marca"], p.get("modelo")))) for p in lista)


def tabla(titulos, filas):
    return "\n".join(["| " + " | ".join(titulos) + " |", "|" + " --- |" * len(titulos)] + ["| " + " | ".join(f) + " |" for f in filas])


def aplica(t):
    return para(t["para"]) if t.get("para") else "Cualquier " + " o ".join(TIPOS[x].lower() for x in t["tipos"])


def torque(t):
    if "min" not in t:
        return "**Sin ficha**"
    lb = lambda nm: round(nm * 0.7376 / 5) * 5
    a, b = t["min"], t["max"]
    return f"{a} N·m ({lb(a)} lb-pie)" if a == b else f"{a} a {b} N·m ({lb(a)} a {lb(b)} lb-pie)"


km = lambda n: f"{n:,}".replace(",", ".")
con_ref = [r for r in repuestos if "referencia" in r]
texto = f"""# Tractotag — Modelos, torques y repuestos predeterminados

Lo que trae la app sin señal: {len(modelos)} modelos, {len(repuestos)} repuestos, {sum('min' in t for t in ficha['torques'])} torques y {len(ficha['motores'])} motores. Lo arma `tools/gen_repuestos_md.py` desde `apps/mobile/assets/catalogo/`; no se edita a mano.

**Confirme cada dato con el manual o el VIN antes de comprar o apretar.** Salieron de fichas, boletines y catálogos leídos en línea. Los repuestos se revisaron uno por uno el 27 de diciembre de 2026: los filtros de PACCAR, Detroit, Cummins, Mack y Volvo salen de las guías de Donaldson; lo demás, casi todo de vendedores. Ninguno se comprobó en un vehículo.

## Torques de requinteo

La app muestra el del modelo; si no hay, el de la marca; si no, el del tipo de vehículo. "Sin ficha" significa que se buscó y no se encontró: la app lo dice y no sugiere el de otro.

{tabla(["Qué", "Para", "Tornillo", "Torque", "Nota", "Fuente"], [["Tuercas de rueda" if t["que"] == "rueda" else "Grapas en U", aplica(t), t.get("tornillo", ""), torque(t), t.get("nota", ""), fuente(t)] for t in ficha["torques"]])}

**Sin ficha, y son importantes:** las grapas de Kenworth (AG400, AG460) y las de Mack con suspensión propia (camelback, mRIDE), las de International y Volvo, y todo lo de Hino, JAC, Foton, Scania y Mercedes-Benz. Hay que pedirlas al concesionario.

**Las fuentes no coinciden** en si la rosca del M22 va aceitada o seca: la mayoría pide una gota de aceite y la de International, rosca limpia y seca. También hay otras cifras para la NPR en foros y tiendas; se usó la del manual de Isuzu.

## Motores

{tabla(["Motor", "Cambio de aceite", "Válvulas", "Nota", "Fuente"], [[m["nombre"], f"{km(m['aceite_km'][0])} a {km(m['aceite_km'][1])} km" if "aceite_km" in m else "Sin ficha", m.get("valvulas", ""), m.get("nota", ""), fuente(m)] for m in ficha["motores"]])}

El menor es para trabajo pesado y el mayor para carretera, con los aceites y el combustible de Estados Unidos. Aquí conviene empezar por el menor.

## Cuánto suele durar

Con estos kilómetros la app avisa que un repuesto se acerca al final y compara las marcas. El administrador los cambia en el catálogo.

| Clase | Referencia en la app | Lo que dicen las fuentes |
| --- | --- | --- |
| Llanta | 240.000 km | 240.000 a 400.000 en tracción y 240.000 a 320.000 en dirección, según [un distribuidor colombiano](https://www.hanksugi.com/co/llantas/larga-distancia.html); otras hablan de 130.000 a 190.000 |
| Bandas | 160.000 km | [160.000 a 240.000](https://oxmaint.com/industries/fleet-management/fleet-brake-system-maintenance-service-intervals-guide); en montaña o con sobrepeso, [40.000 a 60.000](https://www.camel-truck.com/industry-news/heavy-truck-0.html) |
| Campana | 400.000 km | [400.000](https://oxmaint.com/industries/fleet-management/fleet-brake-system-maintenance-service-intervals-guide) |
| Embrague | 400.000 km | [400.000 a 800.000](https://heavydutyjournal.com/clutch-maintenance-heavy-duty-truck-clutch-maintenance/); en trabajo pesado, 240.000 a 400.000 |
| Amortiguador | 240.000 km | [240.000 a 400.000](https://www.4statetrucks.com/blog/what-are-the-most-frequently-replaced-semi-truck-parts/) |
| Bolsas de aire, baterías, turbo, alternador, arranque, bomba | Sin referencia | No se encontró una cifra con respaldo |

Son de vendedores y programas de mantenimiento, no de fabricantes, y casi todas de carretera plana. Lo que mida cada flota vale más: está en Repuestos, Cuánto duran.

## Repuestos con referencia

"Le sirve a" es lo que la app usa para marcar "Para este vehículo". Vacío: la fuente no lo dice y se muestra a todos.

{tabla(["Repuesto", "Marca", "Referencia", "Detalle", "Le sirve a", "Fuente"], [[CLASES[r["tipo"]], r["marca"], r["referencia"], r.get("para", ""), "; ".join(filter(None, [", ".join(r.get("motores", [])), para(r.get("modelos", [])), ", ".join(TIPOS[t] for t in r.get("tipos", []))])), fuente(r)] for r in sorted(con_ref, key=lambda r: list(CLASES).index(r["tipo"]))])}

## Marcas sin referencia

{chr(10).join(f"- **{n}:** {', '.join(r['marca'] for r in repuestos if r['tipo'] == t and 'referencia' not in r)}" for t, n in CLASES.items() if any(r['tipo'] == t and 'referencia' not in r for r in repuestos))}

## Modelos

Con fuente, la app sugiere la suspensión, el combustible o los frenos. "Por confirmar": la persona mira el vehículo y elige.

{tabla(["Tipo", "Marca", "Modelo", "Suspensión", "Combustible", "Frenos", "Fuente"], [[TIPOS[m["tipo"]], m["marca"], m["modelo"], {"neumatica": "Bolsas de aire", "ballesta": "Ballestas"}.get(m.get("suspension"), "Por confirmar"), {"gas": "Gas", "diesel": "Diésel"}.get(m.get("combustible"), ""), {"aire": "De aire", "hidraulico": "Hidráulicos"}.get(m.get("frenos"), ""), fuente(m)] for m in modelos])}

## Luces del tablero

Lo que la app dice cuando alguien reporta una luz (RF-39). El manual del vehículo manda.

{tabla(["Luz", "Urgencia", "Qué hacer", "Fuente"], [[l["nombre"], URGENCIA[l["urgencia"]], l["hacer"], fuente(l)] for l in tablero["luces"]])}

## Códigos de falla del motor

El SPN dice qué parte es y el FMI qué le pasa. Con otro número, la app lo guarda sin significado.

{tabla(["SPN", "Parte", "Fuente"], [[str(c["spn"]), c["nombre"], fuente(c)] for c in tablero["codigos"]])}

{tabla(["FMI", "Qué le pasa"], [[str(f["fmi"]), f["nombre"]] for f in tablero["fallas"]])}

Los FMI salen de {fuente(tablero["fallas"][0])}.

## Suspensión

- **Ballesta:** las hojas de acero cargan el peso. Se revisan hojas, grapas en U, bujes y pasadores.
- **Bolsas de aire:** el aire carga el peso y una válvula mantiene la altura. Llevan amortiguadores hidráulicos, que controlan el rebote pero no cargan. Se revisan fugas, roces y altura.

## Intervalos del catálogo inicial

Los del motor son para empezar; la ficha de cada vehículo muestra los de su fabricante. **Faltan por validar con un taller.**

| Revisión | Intervalo | De dónde sale |
| --- | --- | --- |
| Aceite de motor, tractocamión | 25.000 km o 180 días | Por debajo de lo que piden Cummins, Mack y PACCAR |
| Aceite de motor, camión o bus | 10.000 km o 180 días | Supuesto nuestro: no se encontró el plan de Chevrolet para la serie N |
| Aceite de caja | 95.000 km o 1 año | [Eaton](https://www.eaton.com.cn/cn/zh-cn/products/transmissions/lubricants/eaton-transmission-and-clutch-lubrication-specifications.html), mineral. Con sintético, hasta 800.000 km en carretera |
| Aceite de diferencial | 160.000 km o 1 año | [Prevost](https://techpub.prevostcar.com/content/media/18816/view), mineral. Con sintético, hasta 800.000 km en carretera |
| Refrigerante | 400.000 km o 4 años | [Cummins X15](https://mart.cummins.com/imagelibrary/data/assetfiles/0059609.pdf) |
| Válvulas | 800.000 km | Cummins X15. Mack y PACCAR piden la primera mucho antes: vea la tabla de motores |
| Bujías, gas o gasolina | 1.500 horas | [Cummins L9N](https://www.cummins.com/es-la/engines/products/l9n-2018), motor a gas de la misma familia |
| Requinteo de ruedas | 100 km después del cambio | Las fuentes piden entre 80 y 160 km |
| Requinteo de grapas | 800 km después del cambio | International pide a los 1.600 km y luego cada 58.000 |
| Las demás | Ver el catálogo | Supuestos nuestros, sin fuente |
"""
(RAIZ / "docs/repuestos-y-modelos.md").write_text(texto, encoding="utf-8")
print(f"docs/repuestos-y-modelos.md: {len(modelos)} modelos, {len(repuestos)} repuestos")
