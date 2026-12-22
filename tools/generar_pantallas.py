#!/usr/bin/env python3
"""Genera las pantallas de la app que siguen al recorrido principal y el índice diseno/index.html. Sin dependencias.

Main, Diagrama, Posicion, Registro y Novedad se editan a mano en diseno/pantallas/; las de aquí salen de este
archivo, con los mismos colores y medidas de docs/identidad-visual.md. Los datos son ficticios.
"""
import json
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
DIR = RAIZ / 'diseno/pantallas'
ROJO, AMARILLO, VERDE = ('#FDE2DD', '#9A3412', '#C2410C'), ('#FFF4CC', '#7A4F0A', '#B7791F'), ('#E6F4EA', '#1F5C30', '#2F7D43')
ICONO = {
    'camion': '<rect x="2" y="7" width="13" height="10" rx="1"/><path d="M15 10h4l3 3v4h-7"/><circle cx="6" cy="18" r="2"/><circle cx="18" cy="18" r="2"/>',
    'tareas': '<path d="M9 11l3 3 8-8"/><path d="M20 12v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h9"/>',
    'mas': '<circle cx="12" cy="12" r="9"/><path d="M12 8v8M8 12h8"/>',
    'perfil': '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
    'panel': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/>',
    'atras': '<path d="M15 6l-6 6 6 6"/>', 'abrir': '<path d="M9 6l6 6-6 6"/>',
    'rojo': '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.5"/>', 'amarillo': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/>',
    'verde': '<path d="M5 12l5 5 9-10"/>', 'sinsenal': '<path d="M2 2l20 20"/><path d="M12 20h.01"/><path d="M8.5 16.5a5 5 0 0 1 7 0"/>',
    'foto': '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>',
}
COLOR = {'rojo': ROJO, 'amarillo': AMARILLO, 'verde': VERDE}
svg = lambda n, t=20, c='currentColor': f'<svg width="{t}" height="{t}" viewBox="0 0 24 24" fill="none" stroke="{c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="flex: none">{ICONO[n]}</svg>'
TARJETA = 'background: #FFFFFF; border: 1px solid #D7DBD8; border-radius: 14px; padding: 14px'
GROTESK = "font-family: 'Space Grotesk', sans-serif; font-weight: 700"

def titulo(t, sub='', volver=None, extra=''):
    v = f'<a href="{volver[1]}.dc.html" style="display: flex; align-items: center; gap: 6px; font-size: 14px; color: #56605B; min-height: 48px">{svg("atras", 18)}{volver[0]}</a>' if volver else ''
    s = f'<span style="font-size: 14px; color: #56605B">{sub}</span>' if sub else ''
    return (f'<header style="padding: {16 if volver else 24}px 20px 8px; display: flex; flex-direction: column; gap: 4px">{v}'
            f'<div style="display: flex; justify-content: space-between; align-items: center; gap: 12px"><h1 style="margin: 0; {GROTESK}; font-size: 26px; line-height: 1.2">{t}</h1>{extra}</div>{s}</header>')
def estado(color, texto, t=14):
    return f'<span style="display: flex; align-items: center; gap: 6px; font-size: {t}px; font-weight: 600; color: {COLOR[color][1]}">{svg(color, 18)}{texto}</span>'
def aviso(color, t, texto, accion=''):
    f, x, _ = COLOR[color]
    return (f'<section style="background: {f}; color: {x}; border-radius: 14px; padding: 14px; display: flex; flex-direction: column; gap: 8px">'
            f'<b style="display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 600">{svg(color)}{t}</b><span style="font-size: 14px; line-height: 1.45">{texto}</span>{accion}</section>')
def boton(t, a, alto=56, sec=False):
    c = 'background: #FFFFFF; color: #1B1F1D; border: 1px solid #7A837D' if sec else 'background: #1B1F1D; color: #FFFFFF'
    return f'<a href="{a}.dc.html" style="flex: 1; box-sizing: border-box; display: flex; justify-content: center; align-items: center; min-height: {alto}px; border-radius: {14 if alto > 50 else 12}px; {c}; font-size: 16px; font-weight: 600">{t}</a>'
def fila(t, sub, a, color=None, pie='', cola=True):
    e = estado(color, pie) if color else ''
    return (f'<a href="{a}.dc.html" style="display: flex; gap: 12px; align-items: center; {TARJETA}"><div style="flex: 1; display: flex; flex-direction: column; gap: 4px">'
            f'<span style="font-size: 16px; font-weight: 600">{t}</span><span style="font-size: 14px; color: #56605B">{sub}</span>{e}</div>{svg("abrir", 20, "#56605B") if cola else ""}</a>')
h2 = lambda t: f'<h2 style="margin: 8px 0 0; font-size: 15px; font-weight: 600">{t}</h2>'
def campo(t, valor, tipo='text', ayuda=''):
    a = f'<span style="font-size: 13px; font-weight: 400; color: #56605B">{ayuda}</span>' if ayuda else ''
    return (f'<label style="display: flex; flex-direction: column; gap: 6px; font-size: 14px; font-weight: 600">{t}<input type="{tipo}" value="{valor}" '
            f'style="box-sizing: border-box; width: 100%; height: 52px; border: 1px solid #7A837D; border-radius: 12px; padding: 0 14px; font: inherit; font-size: 17px; font-weight: 400; color: #1B1F1D; background: #FFFFFF">{a}</label>')
def opciones(items, activo):
    return '<div style="display: flex; gap: 8px">' + ''.join(
        f'<button type="button" aria-pressed="{"true" if i == activo else "false"}" style="flex: 1; min-height: 48px; padding: 0 6px; border: {"2px solid #1B1F1D" if i == activo else "1px solid #7A837D"}; border-radius: 12px; '
        f'background: {"#E3E6E3" if i == activo else "#FFFFFF"}; color: #1B1F1D; font: inherit; font-size: 14px; font-weight: {600 if i == activo else 400}">{i}</button>' for i in items) + '</div>'
SIN_SENAL = f'<div style="display: flex; align-items: center; gap: 8px; font-size: 13px; color: #56605B">{svg("sinsenal", 16)}Sin señal: se guarda en el celular y se envía después.</div>'
NAV = {
    'conductor': [('camion', 'Mi vehículo', 'MiVehiculo'), ('mas', 'Novedad', 'Novedad'), ('perfil', 'Perfil', 'Perfil')],
    'tecnico': [('camion', 'Flota', 'Main'), ('tareas', 'Tareas', 'Tareas'), ('mas', 'Novedad', 'Novedad'), ('perfil', 'Perfil', 'Perfil')],
    'jefe': [('camion', 'Flota', 'Main'), ('panel', 'Vencimientos', 'Panel'), ('mas', 'Novedad', 'Novedad'), ('perfil', 'Perfil', 'Perfil')],
}
def nav(rol, actual):
    return '<nav aria-label="Navegación principal" style="display: flex; justify-content: space-around; align-items: center; background: #FFFFFF; border-top: 1px solid #D7DBD8; height: 72px; padding-bottom: 8px">' + ''.join(
        f'<a href="{a}.dc.html"{" aria-current=page" if t == actual else ""} style="display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; min-width: 72px; min-height: 48px; font-size: 12px; '
        f'{"font-weight: 600; color: #1B1F1D" if t == actual else "color: #56605B"}">{svg(i, 22)}{t}</a>' for i, t, a in NAV[rol]) + '</nav>'
def cuerpo(*partes, pie=''):
    fin = f'<div style="margin-top: auto; display: flex; flex-direction: column; gap: 10px">{pie}</div>' if pie else ''
    return f'<main style="flex: 1; padding: 8px 20px 16px; display: flex; flex-direction: column; gap: 12px; overflow: hidden">{"".join(partes)}{fin}</main>'

def eje():
    pos = {p['codigo']: p for p in json.loads((RAIZ / 'plantillas/3s2.json').read_text(encoding='utf-8'))['posiciones']}
    def b(codigo, nombre, color='verde', pie='Al día'):
        assert codigo in pos, codigo
        f, x, l = COLOR[color]
        return (f'<a href="Posicion.dc.html" aria-label="{pos[codigo]["nombre"]}, {pie}" style="box-sizing: border-box; min-height: 72px; border: {1 if color == "verde" else 2}px solid {l}; background: {f}; color: {x}; border-radius: 12px; padding: 10px 12px; display: flex; flex-direction: column; justify-content: center; gap: 4px">'
                f'<span style="font-size: 15px; font-weight: 600; color: #1B1F1D">{nombre}</span><span style="display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600">{svg(color, 16)}{pie}</span></a>')
    pares = [('LLA-EXT', 'Llanta exterior'), ('LLA-INT', 'Llanta interior'), ('FRE', 'Freno'), ('BAL', 'Ballesta')]
    filas = ''.join(b(f'T2-{l}-{c}', n, *(('rojo', 'Vencida') if (l, c) == ('I', 'LLA-EXT') else ())) for c, n in pares for l in 'ID')
    centro = [c for c, p in pos.items() if p['eje'] == 2 and p['unidad'] == 'T' and p['lado'] is None and p['forma']]
    return (titulo('Eje 2', 'TTA 001, tractocamión', ('Diagrama', 'Diagrama')) + cuerpo(
        '<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px; font-size: 14px; font-weight: 600; text-align: center"><span>Izquierda</span><span>Derecha</span></div>',
        f'<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px">{filas}</div>',
        *([h2('En el centro')] + [b(c, pos[c]['nombre']) for c in centro[:2]] if centro else []),
        '<p style="margin: 0; font-size: 13px; color: #56605B">Izquierda y derecha, como se ven desde el puesto del conductor.</p>'))

seg = lambda items, act: f'<div role="tablist" style="display: flex; background: #E3E6E3; border-radius: 12px; padding: 4px">' + ''.join(
    f'<button role="tab" aria-selected="{"true" if i == act else "false"}" style="flex: 1; min-height: 48px; border: 0; border-radius: 9px; background: {"#FFFFFF" if i == act else "transparent"}; font: inherit; font-size: 14px; font-weight: {600 if i == act else 400}; color: {"#1B1F1D" if i == act else "#56605B"}">{i}</button>' for i in items) + '</div>'
dato = lambda k, v: f'<div style="display: flex; justify-content: space-between; gap: 12px; font-size: 15px; min-height: 32px; align-items: center"><span style="color: #56605B">{k}</span><span style="font-weight: 600; text-align: right">{v}</span></div>'

def hecho(fecha, t, sub, color=None, pie=''):
    return (f'<li style="display: flex; gap: 12px; {TARJETA}"><span style="font-size: 13px; color: #56605B; min-width: 52px; padding-top: 2px">{fecha}</span><div style="display: flex; flex-direction: column; gap: 4px">'
            f'<b style="font-size: 15px; font-weight: 600">{t}</b><span style="font-size: 14px; line-height: 1.4; color: #56605B">{sub}</span>{estado(color, pie, 13) if color else ""}</div></li>')

PANTALLAS = {
    'Ingreso': ('Iniciar sesión', lambda: cuerpo(
        '<img src="../logo/logo.svg" alt="Tractotag" width="220" style="margin: 72px 0 20px">',
        campo('Correo o teléfono', '300 000 0001'), campo('Contraseña', 'tractotag', 'password', 'Si la olvidó, pida una nueva al administrador de su empresa.'),
        '<label style="display: flex; gap: 12px; align-items: center; min-height: 48px; font-size: 14px; line-height: 1.4"><input type="checkbox" style="width: 24px; height: 24px; flex: none; accent-color: #1B1F1D">'
        '<span>Acepto la <span style="color: #1F4FD1; font-weight: 600">política de tratamiento de datos</span></span></label>',
        pie='<p style="margin: 0; font-size: 13px; color: #56605B">Necesita señal solo para la primera vez. Después puede trabajar sin ella.</p>' + boton('Iniciar sesión', 'Main'))),
    'MiVehiculo': ('Mi vehículo', lambda: titulo('TTA 001', 'Con remolque R 11111, 152.140 km') + cuerpo(
        aviso('rojo', 'Hay un trabajo vencido', 'Requinteo de tuercas, eje 2. Avise en el taller antes de salir.'),
        fila('Tractocamión', '33 piezas en el diagrama', 'Diagrama', 'rojo', '1 vencida, 1 próxima'), fila('Remolque R 11111', '17 piezas en el diagrama', 'Diagrama', 'verde', 'Al día'),
        h2('Sus reportes'), fila('Grapa floja en la ballesta', 'Reportada hoy a las 7:40', 'Historial', 'amarillo', 'En proceso'),
        pie=f'<div style="display: flex; gap: 10px">{boton("Actualizar km", "Registro", sec=True)}{boton("Reportar novedad", "Novedad")}</div>') + nav('conductor', 'Mi vehículo')),
    'Tareas': ('Tareas del técnico', lambda: titulo('Mis tareas', '4 asignadas') + cuerpo(
        seg(['Por hacer', 'Hechas hoy'], 'Por hacer'),
        fila('Requinteo de tuercas', 'TTA 001, llanta exterior, eje 2', 'Registro', 'rojo', 'Vencida hace 40 km'),
        fila('Cambio de aceite de motor', 'TTB 204', 'Registro', 'rojo', 'Vencida hace 1.200 km'),
        fila('Revisión de bujes', 'TTC 118, eje 1', 'Registro', 'amarillo', 'En 600 km'),
        fila('Inspección de ballesta', 'TTA 001, eje 1, derecha', 'Registro', 'amarillo', 'En 800 km')) + nav('tecnico', 'Tareas')),
    'Eje': ('Piezas de un eje', eje),
    'CambioPieza': ('Cambiar pieza', lambda: titulo('Cambiar llanta', 'TTA 001, llanta exterior izquierda, eje 2', ('Cancelar', 'Posicion')) + cuerpo(
        f'<section style="{TARJETA}; display: flex; flex-direction: column; gap: 10px"><span style="font-size: 14px; color: #56605B">Sale</span><b style="font-size: 17px; font-weight: 600">LL-087</b><span style="font-size: 14px">¿Por qué se retira?</span>{opciones(["Desgaste", "Daño", "Rotación"], "Desgaste")}</section>',
        f'<section style="{TARJETA}; display: flex; flex-direction: column; gap: 10px"><span style="font-size: 14px; color: #56605B">Entra</span>{campo("Código de la llanta nueva", "LL-001")}{estado("verde", "En bodega, 295/80 R22.5")}</section>',
        f'<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 12px">{campo("Labrado (mm)", "16", "number")}{campo("Kilometraje", "152140", "number")}</div>',
        pie=SIN_SENAL + '<p style="margin: 0; font-size: 13px; color: #56605B">Se programará el requinteo a los 152.240 km.</p>' + boton('Guardar cambio', 'Eje'))),
    'Historial': ('Historial del vehículo', lambda: titulo('Historial', 'TTA 001', ('Volver', 'Posicion'), '<span style="font-size: 14px; font-weight: 600; color: #1F4FD1; min-height: 48px; display: flex; align-items: center">Descargar PDF</span>') + cuerpo(
        seg(['Todo', 'Trabajos', 'Novedades'], 'Todo'),
        '<ol style="list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 10px">'
        + hecho('20 dic', 'Grapa floja en la ballesta', 'La reportó el conductor, con foto', 'amarillo', 'En proceso')
        + hecho('18 dic', 'Cambio de llanta', 'Eje 2, izquierda exterior. Sale LL-087, entra LL-001. 152.000 km', 'verde', 'Aprobado')
        + hecho('2 dic', 'Revisión de frenos', 'Eje 1. Banda con 4 mm. 149.800 km', 'rojo', 'Rechazado, con foto')
        + hecho('14 nov', 'Cambio de aceite de motor', '38 litros. 146.300 km', 'verde', 'Aprobado') + '</ol>',
        '<p style="margin: 0; font-size: 13px; color: #56605B">Aquí están los últimos 12 meses. Con señal puede consultar los anteriores.</p>')),
    'Panel': ('Vencimientos del jefe', lambda: titulo('Vencimientos', '3 vencidas y 5 próximas') + cuerpo(
        seg(['Todas', 'Vencidas', 'Próximas'], 'Vencidas'),
        ''.join(f'<section style="{TARJETA}; display: flex; flex-direction: column; gap: 8px"><div style="display: flex; justify-content: space-between"><b style="font-size: 16px; font-weight: 600">{t}</b><span style="{GROTESK}; font-size: 16px">{p}</span></div>'
                f'{estado("rojo", v)}<div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid #D7DBD8; padding-top: 4px; font-size: 14px"><span style="color: #56605B">{q}</span>'
                f'<a href="Panel.dc.html" style="min-height: 48px; display: flex; align-items: center; font-weight: 600; color: #1F4FD1">{a}</a></div></section>'
                for t, p, v, q, a in [('Requinteo de tuercas', 'TTA 001', 'Hace 40 km', 'J. Pérez', 'Cambiar técnico'), ('Cambio de aceite', 'TTB 204', 'Hace 1.200 km', 'Sin asignar', 'Asignar técnico'), ('Revisión de frenos', 'TTB 204', 'Hace 3 días', 'Sin asignar', 'Asignar técnico')])) + nav('jefe', 'Vencimientos')),
    'Sincronizacion': ('Registros por enviar', lambda: titulo('Por enviar', 'Última conexión: hoy a las 9:15', ('Volver', 'Perfil')) + cuerpo(
        aviso('amarillo', 'Sin señal', 'Hay 2 registros guardados en el celular. Se envían solos cuando vuelva la señal.'),
        fila('Requinteo de tuercas', 'TTA 001, hoy a las 9:32', 'Registro', cola=False), fila('Kilometraje 152.140', 'TTA 001, hoy a las 9:30', 'Registro', cola=False),
        h2('Necesita corrección'),
        aviso('rojo', 'Revisión de frenos, TTB 204', 'El servidor no la aceptó: un trabajo rechazado necesita una foto.', boton('Corregir', 'Registro', 48)),
        pie=boton('Enviar ahora', 'Sincronizacion', sec=True))),
    'Perfil': ('Perfil', lambda: titulo('Juan Pérez', 'Técnico, Transportes Demo') + cuerpo(
        fila('Por enviar', 'Última conexión: hoy a las 9:15', 'Sincronizacion', 'amarillo', '2 guardados, 1 por corregir'),
        f'<section style="{TARJETA}">{dato("Teléfono", "300 000 0002")}{dato("Versión", "0.1.0")}</section>',
        fila('Cambiar contraseña', 'Se cierra la sesión en todos los celulares', 'Ingreso'), fila('Política de datos', 'Aceptada el 20 de diciembre de 2026', 'Perfil'),
        pie='<p style="margin: 0; font-size: 13px; color: #56605B">Tiene 3 registros sin enviar. Espere a tener señal antes de cerrar la sesión.</p>' + boton('Cerrar sesión', 'Ingreso', sec=True)) + nav('tecnico', 'Perfil')),
}
PLANTILLA = '''<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<title>{t}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=Space+Grotesk:wght@500;600;700&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
a{{color:inherit;text-decoration:none}}a:hover{{opacity:.92}}
</style>
</helmet>
<div style="width: 390px; height: 844px; box-sizing: border-box; background: #F4F5F2; font-family: Inter, system-ui, sans-serif; color: #1B1F1D; display: flex; flex-direction: column; overflow: hidden">
{c}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''
GRUPOS = [
    ('Entrar', ['Ingreso']), ('Técnico: del diagrama al trabajo hecho', ['Main', 'Diagrama', 'Eje', 'Posicion', 'Registro', 'CambioPieza', 'Tareas', 'Historial']),
    ('Conductor', ['MiVehiculo', 'Novedad']), ('Jefe de taller', ['Panel']), ('Todos: cuenta y envío sin señal', ['Perfil', 'Sincronizacion'])]
TITULOS = {'Main': 'Flota', 'Diagrama': 'Diagrama 3S2', 'Posicion': 'Ficha de posición', 'Registro': 'Registrar requinteo', 'Novedad': 'Novedad del conductor'} | {k: v[0] for k, v in PANTALLAS.items()}

def main():
    for nombre, (t, f) in PANTALLAS.items():
        (DIR / f'{nombre}.dc.html').write_text(PLANTILLA.format(t=t, c=f()), encoding='utf-8')
    canvas = json.loads((DIR / 'canvas.json').read_text(encoding='utf-8'))
    canvas['boards'], canvas['order'], canvas['notes'] = {}, [], {}
    secciones = ''
    for y, (g, nombres) in enumerate(GRUPOS):
        canvas['notes'][f'g{y}'] = {'x': 0, 'y': y * 1150 - 200, 'text': g, 'kind': 'title1', 'maxW': 2270}
        marcos = ''
        for x, n in enumerate(nombres):
            canvas['boards'][f'{n}.dc.html'] = {'x': x * 470, 'y': y * 1150, 'w': 390, 'h': 844, 'title': TITULOS[n], 'is_interactive': True}
            canvas['order'].append(f'{n}.dc.html')
            marcos += f'<figure><figcaption>{TITULOS[n]}</figcaption><iframe src="pantallas/{n}.dc.html" title="{TITULOS[n]}" width="390" height="844"></iframe></figure>'
        secciones += f'<section><h2>{g}</h2><div>{marcos}</div></section>'
    (DIR / 'canvas.json').write_text(json.dumps(canvas, ensure_ascii=False), encoding='utf-8')
    (RAIZ / 'diseno/index.html').write_text(f'''<!doctype html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Tractotag: pantallas de la app</title>
<link rel="icon" href="logo/simbolo.svg"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600&family=Space+Grotesk:wght@700&display=swap">
<style>body{{margin:0;padding:32px 24px;background:#E3E6E3;color:#1B1F1D;font:16px/1.5 Inter,system-ui,sans-serif}}h2{{font:700 24px/1.2 'Space Grotesk',system-ui,sans-serif;margin:40px 0 16px}}
section>div{{display:flex;gap:24px;overflow-x:auto;padding-bottom:12px}}figure{{margin:0;flex:none}}figcaption{{margin-bottom:8px;font-size:14px}}iframe{{border:1px solid #7A837D;border-radius:20px;background:#F4F5F2}}a{{color:#1F4FD1}}</style></head>
<body><img src="logo/logo.svg" alt="Tractotag" width="240"><p>Pantallas de la app con datos ficticios. Los enlaces funcionan dentro de cada una. <a href="identidad.html">Manual visual</a></p>{secciones}</body></html>
''', encoding='utf-8')
    print(f'{len(PANTALLAS)} pantallas generadas; {len(canvas["order"])} en el índice')

if __name__ == '__main__':
    main()
