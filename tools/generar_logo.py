#!/usr/bin/env python3
"""Dibuja el logo de Tractotag en diseno/logo/. Sin dependencias.

El símbolo es un eje visto desde arriba, como en el diagrama de la app: cuatro llantas y el chasis forman
una T. La llanta de la izquierda lleva un ojal y otro color: es la pieza marcada, la etiqueta.
El nombre está dibujado con trazos de un solo grosor, así que no necesita ninguna fuente.
"""
from math import cos, radians, sin
from pathlib import Path

SALIDA = Path(__file__).resolve().parent.parent / 'diseno/logo'
TINTA, BLANCO, AZUL, AZUL_CLARO = '#1B1F1D', '#FFFFFF', '#1F4FD1', '#8FB0FF'

# Símbolo en una cuadrícula de 96: llantas de 14 × 32 y chasis de 20, con separación de 4.
def simbolo(cuerpo: str, marca: str, x=0.0, y=0.0, escala=1.0) -> str:
    llanta = lambda px: f'<rect x="{px}" y="8" width="14" height="32" rx="4"/>'
    return (f'<g transform="translate({x:g} {y:g}) scale({escala:g})">'
            f'<g fill="{cuerpo}">{llanta(20)}{llanta(62)}{llanta(80)}<rect x="38" y="8" width="20" height="80" rx="4"/></g>'
            f'<path fill="{marca}" fill-rule="evenodd" d="M6 8h6a4 4 0 0 1 4 4v24a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V12a4 4 0 0 1 4-4Z'
            'M9 12.500a3.500 3.500 0 1 0 0 7a3.500 3.500 0 0 0 0-7Z"/></g>')

# Letras: altura de x de 20 a 60, trazo de 9. Cada una devuelve su trazo y su avance.
G, R, C = 9, 15.5, 40
def letras(texto: str) -> tuple[str, float]:
    d, x = [], 0.0
    for c in texto:
        m = x + G / 2
        if c == 'T':
            d.append(f'M{x:g} 8.500H{x + 38:g}M{x + 19:g} 8.500V60'); x += 38 - 5
        elif c == 'r':
            d.append(f'M{m:g} 60V20M{m:g} {C}A{R} {R} 0 0 1 {m + R:g} {C - R:g}H{m + R + 2:g}'); x += G / 2 + R + 2 + 4
        elif c in 'ag':
            d.append(f'M{m + 2 * R:g} {C}A{R} {R} 0 1 1 {m:g} {C}A{R} {R} 0 1 1 {m + 2 * R:g} {C}Z')
            d.append(f'M{m + 2 * R:g} 20V60' if c == 'a' else f'M{m + 2 * R:g} 20V61A{R} {R} 0 0 1 {m + R:g} 76.500H{m + 4:g}')
            x += 2 * R + G + 7
        elif c == 'o':
            d.append(f'M{m + 2 * R:g} {C}A{R} {R} 0 1 1 {m:g} {C}A{R} {R} 0 1 1 {m + 2 * R:g} {C}Z'); x += 2 * R + G + 5
        elif c == 'c':
            a = radians(48); px, dy = m + R + R * cos(a), R * sin(a)
            d.append(f'M{px:.2f} {C - dy:.2f}A{R} {R} 0 1 0 {px:.2f} {C + dy:.2f}'); x += px - x + 6
        elif c == 't':
            d.append(f'M{x + 10:g} 8V48A7.500 7.500 0 0 0 {x + 17.5:g} 55.500H{x + 25:g}M{x:g} 24.500H{x + 25:g}'); x += 25 + 5
    return ''.join(d), x

def svg(ancho: float, alto: float, cuerpo: str, titulo='Tractotag') -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {ancho:g} {alto:g}" role="img" aria-label="{titulo}">'
            f'<title>{titulo}</title>{cuerpo}</svg>\n')

def horizontal(cuerpo: str, marca: str) -> str:
    d, w = letras('Tractotag')
    nombre = f'<path transform="translate(112 22)" d="{d}" fill="none" stroke="{cuerpo}" stroke-width="{G}"/>'
    return svg(112 + w, 104, simbolo(cuerpo, marca, 0, 2) + nombre)

def main() -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    archivos = {
        'simbolo.svg': svg(96, 96, simbolo(TINTA, AZUL)),
        'simbolo-negativo.svg': svg(96, 96, simbolo(BLANCO, AZUL_CLARO)),
        'simbolo-una-tinta.svg': svg(96, 96, simbolo(TINTA, TINTA)),
        'logo.svg': horizontal(TINTA, AZUL),
        'logo-negativo.svg': horizontal(BLANCO, AZUL_CLARO),
        'logo-una-tinta.svg': horizontal(TINTA, TINTA),
        # Ícono de Android: 108 dp, con el dibujo dentro de los 66 dp centrales que nunca se recortan.
        'icono-app.svg': svg(108, 108, f'<rect width="108" height="108" fill="{TINTA}"/>' + simbolo(BLANCO, AZUL_CLARO, 28.08, 28.08, .54)),
        'icono-app-frente.svg': svg(108, 108, simbolo(BLANCO, AZUL_CLARO, 28.08, 28.08, .54)),
        'icono-app-monocromo.svg': svg(108, 108, simbolo(BLANCO, BLANCO, 28.08, 28.08, .54)),
    }
    for nombre, contenido in archivos.items():
        (SALIDA / nombre).write_text(contenido.replace('.500', '.5'), encoding='utf-8')
    print(f'{len(archivos)} archivos en diseno/logo/')

if __name__ == '__main__':
    main()
