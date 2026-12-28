"""Arma la política y los términos desde legal/ para la app, el servidor y los documentos.

Uso: python3 tools/gen_legal.py            (escribe los archivos)
     python3 tools/gen_legal.py --revisar  (falla si alguno quedó desactualizado; lo corre CI)
"""
import hashlib
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DATOS = json.loads((RAIZ / "legal/datos.json").read_text(encoding="utf-8"))
DATOS.pop("_ayuda")
FALTAN = [k for k, v in DATOS.items() if v is None]
BORRADOR = bool(FALTAN) or DATOS["revisado_por_abogado"] is not True
MESES = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()
dia, mes, anio = re.fullmatch(r"(\d+) de (\w+) de (\d{4})", DATOS["fecha"]).groups()
FECHA = f"{anio}-{MESES.index(mes) + 1:02}-{int(dia):02}"
AVISO = "<!-- Lo arma tools/gen_legal.py desde legal/. No se edita a mano. -->"


def llenar(nombre):
    def dato(m):
        if m[1] not in DATOS:
            sys.exit(f"legal/{nombre}.txt pide {m[1]}, que no está en datos.json")
        return "[por definir]" if DATOS[m[1]] is None else str(DATOS[m[1]])

    return re.sub(r"\{\{(\w+)\}\}", dato, (RAIZ / f"legal/{nombre}.txt").read_text(encoding="utf-8"))


salida, versiones, textos = {}, {}, {}
for nombre, titulo, doc in (("politica", "Política de tratamiento de datos", "politica-de-datos"), ("terminos", "Términos de uso", "terminos-de-uso")):
    t = textos[nombre] = llenar(nombre)
    # La huella cambia con cualquier letra: así nadie acepta un texto distinto con la misma versión.
    versiones[nombre] = f"{FECHA}.{hashlib.sha256(t.encode()).hexdigest()[:6]}" + ("-borrador" if BORRADOR else "")
    salida[f"apps/mobile/assets/legal/{nombre}.txt"] = t
    nota = "> **Borrador sin revisar por un abogado.** No se debe publicar ni firmar.\n\n" if BORRADOR else ""
    cuerpo = re.sub(r"(?<!\n)\n(?!\n|$)", "\n\n", re.sub(r"^# ", "## ", t, flags=re.M))
    salida[f"docs/legal/{doc}.md"] = f"# Tractotag — {titulo}\n\n{AVISO}\n\n{nota}Versión `{versiones[nombre]}`.\n\n{cuerpo}"

salida["apps/mobile/lib/core/legal.dart"] = f"""// Lo arma tools/gen_legal.py desde legal/. No se edita a mano.

/// Qué texto se muestra. El servidor guarda cuál aceptó cada persona (Ley 1581 de 2012, artículos 9 y 12).
const versionPolitica = '{versiones["politica"]}';
const versionTerminos = '{versiones["terminos"]}';
"""
salida["apps/api/src/legal/textos.ts"] = f"""// Lo arma tools/gen_legal.py desde legal/. No se edita a mano.
export const BORRADOR: boolean = {json.dumps(BORRADOR)};
export const POLITICA = {{ version: {json.dumps(versiones["politica"])}, texto: {json.dumps(textos["politica"], ensure_ascii=False)} }};
export const TERMINOS = {{ version: {json.dumps(versiones["terminos"])}, texto: {json.dumps(textos["terminos"], ensure_ascii=False)} }};
"""

viejos = [r for r, t in salida.items() if not (RAIZ / r).exists() or (RAIZ / r).read_text(encoding="utf-8") != t]
if "--revisar" in sys.argv:
    if viejos:
        sys.exit("Correr python3 tools/gen_legal.py. Desactualizados: " + ", ".join(viejos))
else:
    for r in viejos:
        (RAIZ / r).parent.mkdir(parents=True, exist_ok=True)
        (RAIZ / r).write_text(salida[r], encoding="utf-8")
print("Textos legales al día." + (f" Es un borrador; falta: {', '.join(FALTAN + ([] if DATOS['revisado_por_abogado'] is True else ['revisión del abogado']))}." if BORRADOR else ""))
