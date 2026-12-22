-- migrate:up
-- Plan individual: una empresa de una sola persona, dueña de su camión.
ALTER TABLE tt.empresas ADD COLUMN plan text NOT NULL DEFAULT 'empresa' CHECK (plan IN ('empresa', 'individual'));

CREATE FUNCTION tt.es_individual() RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tt.empresas WHERE id = tt.empresa_actual() AND plan = 'individual')
$$;

-- El dueño no tiene administrador: edita su propio catálogo.
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

-- Un tractocamión activo por plan individual. Los remolques no cuentan.
CREATE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF FOUND AND EXISTS (SELECT 1 FROM tt.vehiculos
                       WHERE empresa_id = NEW.empresa_id AND tipo = 'tractocamion' AND activo AND id <> NEW.id) THEN
    RAISE EXCEPTION 'el plan individual es para un solo tractocamión; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo AND NEW.tipo = 'tractocamion') EXECUTE FUNCTION tt.limitar_plan();

-- Catálogo con el que empieza una cuenta. Es un subconjunto de "planeacion/Tractotag - Catalogo, backlog y precios.xlsx".
-- Pendiente: validar los intervalos con un taller real antes del piloto (compuerta del consejo).
CREATE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'MOT'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'MOT'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'MOT'),
             ('PLU', 'Plumilla', 'cabina', 'PLU')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;

-- migrate:down
DROP FUNCTION tt.catalogo_inicial(uuid);
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
DROP FUNCTION tt.limitar_plan();
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

DROP FUNCTION tt.es_individual();
ALTER TABLE tt.empresas DROP COLUMN plan;
