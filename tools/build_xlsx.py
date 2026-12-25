"""Genera 'Tractotag - Catalogo, backlog y precios.xlsx' con las tres hojas del artefacto Sheets."""
import sys
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.worksheet.datavalidation import DataValidation

HEAD = PatternFill("solid", fgColor="F3F3F3")
INPUT = PatternFill("solid", fgColor="FFF4CC")
BOLD = Font(bold=True)
WRAP = Alignment(wrap_text=True, vertical="top")

catalogo_head = ["Código", "Pieza o tarea", "Tipo", "Sistema", "Posición", "Intervalo km", "Intervalo días",
                 "Disparador", "Aviso %", "Datos a registrar", "Quién lo hace", "Nota"]
N = None
catalogo = [
    ["LLA", "Llanta", "Pieza", "ruedas", "LLA", N, N, N, N, "Marca, referencia, labrado inicial (mm)", "Técnico", "Su cambio se decide por labrado y estado, no por km fijos"],
    ["BAL", "Ballesta (paquete de hojas)", "Pieza", "suspension", "BAL", N, N, N, N, "Marca, proveedor, número de hojas", "Técnico", "Historial clave para comparar proveedores"],
    ["GRA", "Grapas en U (juego)", "Pieza", "suspension", "GRA", N, N, N, N, "Medida, proveedor", "Técnico", "Se cambian junto con la ballesta"],
    ["BUJ", "Bujes de ballesta", "Pieza", "suspension", "BUJ", N, N, N, N, "Material, proveedor", "Técnico", N],
    ["PAS", "Pasadores y gemelos", "Pieza", "suspension", "PAS", N, N, N, N, "Proveedor", "Técnico", N],
    ["AMO", "Amortiguador", "Pieza", "suspension", "AMO", N, N, N, N, "Marca, referencia", "Técnico", N],
    ["BOL", "Bolsa de aire de suspensión", "Pieza", "suspension", "BOL", N, N, N, N, "Marca, referencia", "Técnico", "Solo en vehículos con suspensión neumática (otra plantilla)"],
    ["FRE-BAN", "Bandas de freno", "Pieza", "frenos", "FRE", N, N, N, N, "Espesor inicial (mm)", "Técnico", N],
    ["FRE-CAM", "Campana de freno", "Pieza", "frenos", "FRE", N, N, N, N, "Diámetro (mm)", "Técnico", N],
    ["FRE-RAC", "Racha (ajustador de freno)", "Pieza", "frenos", "FRE", N, N, N, N, "Tipo: manual o automática", "Técnico", N],
    ["FIL-ACE", "Filtro de aceite", "Pieza", "motor", "MOT", N, N, N, N, "Referencia", "Técnico", "Se cambia con el aceite de motor"],
    ["FIL-COM", "Filtro de combustible", "Pieza", "motor", "MOT", N, N, N, N, "Referencia (primario o secundario)", "Técnico", N],
    ["FIL-AIR", "Filtro de aire", "Pieza", "motor", "MOT", N, N, N, N, "Referencia", "Técnico", N],
    ["FIL-SEC", "Cartucho del secador de aire", "Pieza", "frenos", "AIR", N, N, N, N, "Referencia", "Técnico", N],
    ["COR", "Correa del motor", "Pieza", "motor", "MOT", N, N, N, N, "Referencia", "Técnico", N],
    ["BAT", "Batería", "Pieza", "electrico", "BAT", N, N, N, N, "Marca, amperaje", "Técnico", N],
    ["BOM", "Bombillo o farola", "Pieza", "electrico", "LUC", N, N, N, N, "Tipo", "Técnico", N],
    ["PLU", "Plumilla", "Pieza", "cabina", "PLU", N, N, N, N, "Medida", "Conductor", N],
    ["T-ACE-MOT", "Cambio de aceite de motor y filtro", "Tarea", "motor", "MOT", 25000, 180, N, 10, "Litros, referencia del aceite", "Técnico", "Ajustar al manual del fabricante y al tipo de aceite"],
    ["T-FIL-COM", "Cambio de filtros de combustible", "Tarea", "motor", "MOT", 25000, 180, N, 10, "Referencias", "Técnico", N],
    ["T-FIL-AIR", "Cambio de filtro de aire", "Tarea", "motor", "MOT", 50000, 365, N, 10, "Referencia", "Técnico", "Más seguido en vías destapadas"],
    ["T-ACE-CAJ", "Cambio de aceite de caja", "Tarea", "transmision", "CAJ", 100000, 365, N, 10, "Litros, referencia", "Técnico", N],
    ["T-ACE-DIF", "Cambio de aceite de diferencial", "Tarea", "transmision", "DIF", 100000, 365, N, 10, "Litros, referencia", "Técnico", "Una tarea por diferencial"],
    ["T-ENG", "Engrase de quinta rueda, crucetas y chasis", "Tarea", "acople", "QUI", 10000, 30, N, 10, "Hecho / no hecho", "Técnico", N],
    ["T-REQ-TUE", "Requinteo de tuercas de rueda", "Tarea", "ruedas", "LLA", N, N, "Cambio de llanta: a los 100 km", 20, "Torque (N·m)", "Técnico", "Tarea derivada (RN-07)"],
    ["T-REQ-GRA", "Requinteo de grapas en U", "Tarea", "suspension", "GRA", N, N, "Cambio de ballesta: a los 800 km", 20, "Torque (N·m)", "Técnico", "Tarea derivada (RN-07)"],
    ["T-REV-GRA", "Revisión de torque de grapas en U", "Tarea", "suspension", "GRA", 20000, 90, N, 10, "Torque (N·m)", "Técnico", N],
    ["T-INS-BAL", "Inspección de ballestas (hojas rotas, flecha)", "Tarea", "suspension", "BAL", 10000, 30, N, 10, "Resultado, flecha (mm)", "Técnico", N],
    ["T-INS-BUJ", "Revisión de bujes y pasadores", "Tarea", "suspension", "BUJ", 20000, 90, N, 10, "Resultado, juego (mm)", "Técnico", N],
    ["T-INS-AMO", "Inspección de amortiguadores", "Tarea", "suspension", "AMO", 20000, 90, N, 10, "Resultado", "Técnico", N],
    ["T-PRE-LLA", "Revisión de presión de llantas", "Tarea", "ruedas", "LLA", N, 7, N, 0, "Presión (psi)", "Conductor", N],
    ["T-LAB-LLA", "Medición de labrado y rotación", "Tarea", "ruedas", "LLA", 20000, 90, N, 10, "Labrado (mm)", "Técnico", N],
    ["T-AJU-RAC", "Ajuste y revisión de rachas", "Tarea", "frenos", "FRE", 10000, 30, N, 10, "Carrera (mm)", "Técnico", N],
    ["T-INS-BAN", "Inspección de bandas de freno", "Tarea", "frenos", "FRE", 20000, 90, N, 10, "Espesor (mm)", "Técnico", N],
    ["T-PUR-AIR", "Purga de tanques de aire", "Tarea", "frenos", "AIR", N, 1, N, 0, "Hecho / no hecho", "Conductor", "Parte del checklist diario"],
    ["T-SEC-AIR", "Cambio de cartucho del secador", "Tarea", "frenos", "AIR", 100000, 365, N, 10, "Referencia", "Técnico", N],
    ["T-INS-COR", "Revisión de correas", "Tarea", "motor", "MOT", 25000, 90, N, 10, "Resultado", "Técnico", N],
    ["T-REF", "Cambio de refrigerante", "Tarea", "motor", "MOT", N, 730, N, 10, "Litros, referencia", "Técnico", N],
    ["T-BAT", "Revisión de baterías", "Tarea", "electrico", "BAT", N, 90, N, 10, "Voltaje (V)", "Técnico", N],
    ["T-LUC", "Revisión de luces", "Tarea", "electrico", "LUC", N, 1, N, 0, "Resultado", "Conductor", "Parte del checklist diario"],
    ["T-PLU", "Cambio de plumillas", "Tarea", "cabina", "PLU", N, 180, N, 10, "Hecho / no hecho", "Conductor", N],
]

backlog_head = ["ID", "Historia de usuario", "Rol", "RF", "Prioridad", "Fase", "Puntos", "Sprint", "Estado", "Criterios de aceptación"]
backlog = [
    ["HU-01", "Como técnico, quiero iniciar sesión con mi correo o teléfono para usar la app de mi empresa", "Técnico", "RF-22", "Debe", "MVP", 3, "S1", "Pendiente", "Token de 15 min y refresh de 30 días; sin señal sigue trabajando con los datos locales"],
    ["HU-02", "Como administrador, quiero invitar usuarios y asignarles un rol", "Administrador", "RF-22", "Debe", "MVP", 3, "S1", "Pendiente", "Cada rol ve solo las acciones de la matriz de permisos; el servidor valida el rol"],
    ["HU-03", "Como jefe de taller, quiero registrar un vehículo con placa y configuración 3S2 para que se creen sus posiciones", "Jefe de taller", "RF-01", "Debe", "MVP", 3, "S1", "Pendiente", "Se crean 80 posiciones entre tracto y remolque; la placa es única en la empresa"],
    ["HU-04", "Como jefe de taller, quiero enganchar y desenganchar un remolque de un tractocamión", "Jefe de taller", "RF-02", "Debería", "MVP", 2, "S3", "Pendiente", "Un remolque solo está enganchado a un tracto a la vez; el historial guarda las fechas"],
    ["HU-05", "Como conductor, quiero actualizar el kilometraje en menos de 3 toques", "Conductor", "RF-03", "Debe", "MVP", 2, "S2", "Pendiente", "Una lectura menor que la vigente queda por revisar; las alertas se recalculan al guardar"],
    ["HU-06", "Como técnico, quiero ver el diagrama 2D del 3S2 y tocar una posición para ver su pieza e historial", "Técnico", "RF-04", "Debe", "MVP", 5, "S0", "Pendiente", "El diagrama carga en menos de 2 s en un Android de gama baja; cada posición responde al toque"],
    ["HU-07", "Como jefe de taller, quiero ver cada posición en verde, amarillo o rojo", "Jefe de taller", "RF-05", "Debe", "MVP", 3, "S3", "Pendiente", "Rojo con tarea vencida o inspección rechazada; amarillo dentro del umbral de aviso (RN-06)"],
    ["HU-08", "Como jefe de taller, quiero cargar el catálogo de piezas y tareas con sus intervalos", "Jefe de taller", "RF-07", "Debe", "MVP", 3, "S1", "Pendiente", "El catálogo inicial se importa de la hoja Catálogo; un cambio de intervalo aplica a las próximas alertas"],
    ["HU-09", "Como técnico, quiero registrar una pieza nueva con código, marca, proveedor y lote al instalarla", "Técnico", "RF-08", "Debe", "MVP", 3, "S2", "Pendiente", "Se puede guardar sin código: la app genera uno interno"],
    ["HU-10", "Como técnico, quiero registrar un cambio de pieza con la que sale, la que entra y el motivo", "Técnico", "RF-10", "Debe", "MVP", 5, "S2", "Pendiente", "La saliente queda retirada y la entrante instalada; el registro toma menos de 2 minutos"],
    ["HU-11", "Como técnico, quiero mover una pieza a otra posición o vehículo sin perder su historial", "Técnico", "RF-09", "Debería", "MVP", 3, "S3", "Pendiente", "El historial de la pieza muestra todas sus posiciones anteriores con km y fechas"],
    ["HU-12", "Como técnico, quiero registrar una tarea hecha con sus datos, como torque o litros", "Técnico", "RF-11", "Debe", "MVP", 3, "S2", "Pendiente", "Pide los datos que exige la plantilla; al cerrar se programa la siguiente ejecución"],
    ["HU-13", "Como técnico, quiero tomar fotos y adjuntarlas a un registro, aun sin señal", "Técnico", "RF-12", "Debe", "MVP", 3, "S2", "Pendiente", "Cada foto pesa menos de 500 KB; es obligatoria si el resultado es rechazado (RN-08)"],
    ["HU-14", "Como jefe de taller, quiero que el sistema calcule cuándo vence cada tarea por km o por fecha", "Jefe de taller", "RF-13", "Debe", "MVP", 5, "S3", "Pendiente", "Vence con lo primero que se cumpla (RN-04)"],
    ["HU-15", "Como técnico, quiero que al cambiar una llanta o una ballesta se cree el requinteo automáticamente", "Técnico", "RF-14", "Debe", "MVP", 3, "S3", "Pendiente", "Requinteo de tuercas a los 100 km y de grapas a los 800 km del cambio (ajustable en el catálogo)"],
    ["HU-16", "Como técnico, quiero recibir una notificación cuando una tarea mía esté próxima o vencida", "Técnico", "RF-15", "Debe", "MVP", 3, "S4", "Pendiente", "Llega una sola notificación por cambio de estado, no una por día"],
    ["HU-17", "Como jefe de taller, quiero asignar una tarea a un técnico", "Jefe de taller", "RF-16", "Debería", "MVP", 2, "S4", "Pendiente", "La tarea aparece en la lista del técnico al sincronizar"],
    ["HU-18", "Como conductor, quiero reportar una novedad con foto en menos de 1 minuto", "Conductor", "RF-18", "Debe", "MVP", 3, "S3", "Pendiente", "Funciona sin señal; el reporte no se puede borrar y le sirve de respaldo al conductor"],
    ["HU-19", "Como jefe de taller, quiero ver la lista de vehículos con tareas vencidas o próximas", "Jefe de taller", "RF-19", "Debe", "MVP", 3, "S4", "Pendiente", "Se filtra por vehículo, sistema y color"],
    ["HU-20", "Como dueño de flota, quiero exportar el historial de un vehículo a PDF como soporte para auditoría PESV", "Dueño de flota", "RF-21", "Debe", "MVP", 5, "S4", "Pendiente", "Incluye fechas, responsables, kilometraje y novedades del conductor"],
    ["HU-21", "Como técnico, quiero que la app funcione sin señal y sincronice sola al recuperarla", "Técnico", "RNF-01", "Debe", "MVP", 8, "S0", "Pendiente", "Reenviar un lote no duplica registros; cortar la conexión a mitad del envío no pierde datos"],
    ["HU-22", "Como conductor, quiero hacer el checklist preoperacional diario", "Conductor", "RF-17", "Debería", "Crecimiento", 5, N, "Pendiente", "Se completa en menos de 3 minutos"],
    ["HU-23", "Como dueño de flota, quiero ver el costo por km y la duración de las piezas por marca y proveedor", "Dueño de flota", "RF-20", "Podría", "Crecimiento", 8, N, "Pendiente", "Muestra la duración promedio en km por marca para un tipo de pieza"],
    ["HU-24", "Como administrador, quiero gestionar varias empresas desde la plataforma", "Administrador", "RF-23", "Debería", "Crecimiento", 5, N, "Pendiente", "Un usuario no ve datos de otra empresa (la base ya lo impide con RLS)"],
    ["HU-25", "Como técnico, quiero escanear un QR para abrir la ficha de una pieza", "Técnico", "RF-24", "Podría", "Crecimiento", 3, N, "Pendiente", "Al escanear se abre la ficha de la pieza"],
    ["HU-26", "Como jefe de taller, quiero que el kilometraje llegue del GPS", "Jefe de taller", "RF-25", "Podría", "Crecimiento", 8, N, "Pendiente", "Se actualiza al menos una vez al día sin intervención"],
    ["HU-27", "Como jefe de taller, quiero registrar vehículos 2S2 y 3S3", "Jefe de taller", "RF-06", "Podría", "Crecimiento", 3, N, "Pendiente", "Cada configuración es una plantilla JSON nueva, sin cambios de código"],
]


def table(ws, head, rows, widths, wrap_cols):
    ws.append(head)
    for c in ws[1]:
        c.fill = HEAD
        c.font = BOLD
    for r in rows:
        ws.append(r)
    for col, w in widths.items():
        ws.column_dimensions[col].width = w
    for col in wrap_cols:
        for cell in ws[col][1:]:
            cell.alignment = WRAP
    ws.freeze_panes = "B2"
    ws.auto_filter.ref = ws.dimensions


def dropdown(ws, rng, options):
    dv = DataValidation(type="list", formula1='"' + ",".join(options) + '"', allow_blank=True)
    ws.add_data_validation(dv)
    dv.add(rng)


wb = Workbook()
ws = wb.active
ws.title = "Catálogo"
table(ws, catalogo_head, catalogo,
      {"A": 12, "B": 36, "C": 9, "D": 12, "E": 10, "F": 13, "G": 13, "H": 28, "I": 9, "J": 32, "K": 14, "L": 44},
      ["B", "H", "J", "L"])
for c in ws["F"][1:]:
    c.number_format = "#,##0"
dropdown(ws, f"C2:C{len(catalogo) + 1}", ["Pieza", "Tarea"])
dropdown(ws, f"K2:K{len(catalogo) + 1}", ["Técnico", "Conductor", "Jefe de taller"])

ws = wb.create_sheet("Backlog")
table(ws, backlog_head, backlog,
      {"A": 8, "B": 52, "C": 16, "D": 9, "E": 11, "F": 13, "G": 8, "H": 8, "I": 11, "J": 56},
      ["B", "J"])
n = len(backlog) + 1
dropdown(ws, f"E2:E{n}", ["Debe", "Debería", "Podría"])
dropdown(ws, f"F2:F{n}", ["MVP", "Crecimiento"])
dropdown(ws, f"H2:H{n}", ["S0", "S1", "S2", "S3", "S4"])
dropdown(ws, f"I2:I{n}", ["Pendiente", "En curso", "Hecho"])

ws = wb.create_sheet("Precios")
rows = [
    ["Supuestos (cámbielos; lo demás se recalcula)", None],
    ["TRM, pesos por dólar (24 de diciembre de 2026)", 3450.90],
    ["Precio de Tractotag por vehículo al mes, plan empresarial (COP)", 60000],
    ["Vehículos por cliente", 20],
    ["Clientes al final del año 1", 10],
    ["Costo de nube al mes, Render (COP)", 109000],
    ["Costo promedio de una varada (COP)", 3000000],
    ["Varadas evitadas por vehículo al año", 0.5],
    [None, None],
    ["Resultados", None],
    ["Ingreso mensual por cliente (COP)", "=B3*B4"],
    ["Ingreso mensual con todos los clientes (COP)", "=B11*B5"],
    ["Margen mensual después de la nube (COP)", "=B12-B6"],
    ["Clientes necesarios para cubrir la nube", "=ROUNDUP(B6/B11,0)"],
    ["Costo anual de Tractotag para un cliente (COP)", "=B11*12"],
    ["Ahorro anual de un cliente por varadas evitadas (COP)", "=B4*B8*B7"],
    ["Ahorro por cada peso pagado (veces)", "=B16/B15"],
    ["Precio de Tractotag por vehículo al mes (USD)", "=B3/B2"],
    [None, None],
    ["Precios publicados de la competencia"],
    ["Producto", "Plan", "Precio por vehículo al mes", "Moneda", "En COP al mes", "Condiciones", "Fuente"],
    ["Fleetio", "Essential", 4, "USD", "=C22*$B$2", "Pago anual (USD 5 con pago mensual); mínimo 5 vehículos", "https://fleetio.com/pricing"],
    ["Fleetio", "Professional", 7, "USD", "=C23*$B$2", "Solo pago anual", "https://fleetio.com/pricing"],
    ["Fleetio", "Premium", 10, "USD", "=C24*$B$2", "Solo pago anual", "https://fleetio.com/pricing"],
    ["cloudFleet", "Precio inicial", 180000, "COP", None, "Cobro por vehículo; la fuente no dice el periodo", "https://www.capterra.es/software/216973/cloudfleet"],
    [None],
    ["Los supuestos de arriba no tienen fuente: son para discutir y deben validarse en las entrevistas. La TRM se debe actualizar al día."],
]
for r in rows:
    ws.append(r)
for ref in ("A1", "A10", "A20"):
    ws[ref].font = BOLD
for r in range(2, 9):
    ws[f"B{r}"].fill = INPUT
for ref in ["B2", "B3", "B4", "B5", "B6", "B7"] + [f"B{r}" for r in range(11, 17)] + ["C22", "C23", "C24", "C25", "E22", "E23", "E24", "E25"]:
    ws[ref].number_format = "#,##0"
ws["B8"].number_format = "0.0"
ws["B17"].number_format = "0.0"
ws["B18"].number_format = "0.00"
for c in ws[21]:
    c.fill = HEAD
    c.font = BOLD
for r in range(22, 26):
    ws[f"G{r}"].hyperlink = ws[f"G{r}"].value
    ws[f"F{r}"].alignment = WRAP
for col, w in {"A": 50, "B": 16, "C": 22, "D": 9, "E": 15, "F": 44, "G": 40}.items():
    ws.column_dimensions[col].width = w

out = sys.argv[1] if len(sys.argv) > 1 else "Tractotag - Catalogo, backlog y precios.xlsx"
wb.save(out)
print(out, len(catalogo), "piezas/tareas,", len(backlog), "historias")
