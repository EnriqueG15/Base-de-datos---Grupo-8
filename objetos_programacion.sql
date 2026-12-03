USE bd_trazabilidad_jorgelu;

SET SQL_MODE = 'STRICT_ALL_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- ============================================================================
-- 1. ROLES Y USUARIOS DE BASE DE DATOS
-- ============================================================================
DROP ROLE IF EXISTS 'rol_admin_ti', 'rol_inspector_campo', 'rol_operador_acopio', 'rol_logistica_exportacion';
CREATE ROLE 'rol_admin_ti', 'rol_inspector_campo', 'rol_operador_acopio', 'rol_logistica_exportacion';

CREATE USER IF NOT EXISTS 'admin_jorgelu'@'localhost' IDENTIFIED BY 'AdminJorgelu2026$';
CREATE USER IF NOT EXISTS 'inspector_senasa'@'localhost' IDENTIFIED BY 'Inspector2026$';
CREATE USER IF NOT EXISTS 'balanza_huaral'@'localhost' IDENTIFIED BY 'AcopioHuaral2026$';
CREATE USER IF NOT EXISTS 'embarque_chancay'@'localhost' IDENTIFIED BY 'ExportChancay2026$';

GRANT ALL PRIVILEGES ON bd_trazabilidad_jorgelu.* TO 'rol_admin_ti';
GRANT 'rol_admin_ti' TO 'admin_jorgelu'@'localhost';
GRANT 'rol_inspector_campo' TO 'inspector_senasa'@'localhost';
GRANT 'rol_operador_acopio' TO 'balanza_huaral'@'localhost';
GRANT 'rol_logistica_exportacion' TO 'embarque_chancay'@'localhost';

SET DEFAULT ROLE ALL TO
    'admin_jorgelu'@'localhost',
    'inspector_senasa'@'localhost',
    'balanza_huaral'@'localhost',
    'embarque_chancay'@'localhost';

FLUSH PRIVILEGES;

-- ============================================================================
-- 2. PROCEDIMIENTOS ALMACENADOS - MODULO 1
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_registrar_cooperativa$$
CREATE PROCEDURE sp_registrar_cooperativa (
    IN p_ruc VARCHAR(11),
    IN p_razon_social VARCHAR(150),
    IN p_direccion VARCHAR(200),
    IN p_ubigeo CHAR(6),
    IN p_telefono VARCHAR(20),
    IN p_correo_electronico VARCHAR(120)
)
BEGIN
    IF p_ruc IS NULL OR p_ruc NOT REGEXP '^[0-9]{11}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El RUC debe contener 11 digitos.';
    END IF;
    IF p_razon_social IS NULL OR TRIM(p_razon_social) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La razon social es obligatoria.';
    END IF;
    IF p_ubigeo IS NOT NULL AND p_ubigeo NOT REGEXP '^[0-9]{6}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El Ubigeo debe contener 6 digitos.';
    END IF;

    INSERT INTO cooperativa (ruc, razon_social, direccion, ubigeo, telefono, correo_electronico)
    VALUES (p_ruc, TRIM(p_razon_social), p_direccion, p_ubigeo, p_telefono, p_correo_electronico);
END$$

DROP PROCEDURE IF EXISTS sp_registrar_productor$$
CREATE PROCEDURE sp_registrar_productor (
    IN p_id_cooperativa INT,
    IN p_tipo_documento VARCHAR(3),
    IN p_numero_documento VARCHAR(11),
    IN p_nombre_completo VARCHAR(160),
    IN p_tipo_asociacion VARCHAR(25),
    IN p_telefono VARCHAR(20),
    IN p_correo_electronico VARCHAR(120),
    IN p_banco VARCHAR(80),
    IN p_tipo_cuenta VARCHAR(12),
    IN p_numero_cuenta VARCHAR(30),
    IN p_cci VARCHAR(20)
)
BEGIN
    IF NOT (
        (p_tipo_documento = 'DNI' AND p_numero_documento REGEXP '^[0-9]{8}$') OR
        (p_tipo_documento = 'RUC' AND p_numero_documento REGEXP '^[0-9]{11}$')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El DNI debe tener 8 digitos o el RUC 11 digitos.';
    END IF;
    IF p_nombre_completo IS NULL OR TRIM(p_nombre_completo) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del productor es obligatorio.';
    END IF;
    IF NOT (
        (p_tipo_asociacion = 'SOCIO_COOPERATIVA' AND p_id_cooperativa IS NOT NULL) OR
        (p_tipo_asociacion IN ('INDEPENDIENTE', 'PROVEEDOR_DIRECTO') AND p_id_cooperativa IS NULL)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cooperativa debe corresponder al tipo de asociacion.';
    END IF;
    IF p_telefono IS NULL OR TRIM(p_telefono) = '' OR
       p_banco IS NULL OR TRIM(p_banco) = '' OR
       p_numero_cuenta IS NULL OR TRIM(p_numero_cuenta) = '' OR
       p_tipo_cuenta NOT IN ('AHORROS', 'CORRIENTE') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Complete los datos de contacto y cuenta bancaria.';
    END IF;
    IF p_cci IS NOT NULL AND p_cci NOT REGEXP '^[0-9]{20}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El CCI debe contener 20 digitos.';
    END IF;

    INSERT INTO productor (
        id_cooperativa, tipo_documento, numero_documento, nombre_completo,
        tipo_asociacion, telefono, correo_electronico, banco, tipo_cuenta,
        numero_cuenta, cci
    ) VALUES (
        p_id_cooperativa, p_tipo_documento, p_numero_documento, TRIM(p_nombre_completo),
        p_tipo_asociacion, p_telefono, p_correo_electronico, p_banco, p_tipo_cuenta,
        p_numero_cuenta, p_cci
    );
END$$

DROP PROCEDURE IF EXISTS sp_registrar_parcela$$
CREATE PROCEDURE sp_registrar_parcela (
    IN p_id_productor INT,
    IN p_codigo_catastral VARCHAR(40),
    IN p_ubigeo CHAR(6),
    IN p_sector_agricola VARCHAR(120),
    IN p_area_hectareas DECIMAL(12,4),
    IN p_poligono_wkt TEXT
)
BEGIN
    IF p_codigo_catastral IS NULL OR TRIM(p_codigo_catastral) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El codigo catastral es obligatorio.';
    END IF;
    IF p_ubigeo IS NULL OR p_ubigeo NOT REGEXP '^[0-9]{6}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El Ubigeo debe contener 6 digitos.';
    END IF;
    IF p_sector_agricola IS NULL OR TRIM(p_sector_agricola) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El sector agricola es obligatorio.';
    END IF;
    IF p_area_hectareas IS NULL OR p_area_hectareas <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El area debe ser mayor que cero.';
    END IF;
    IF p_poligono_wkt IS NULL OR TRIM(p_poligono_wkt) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El poligono geoespacial es obligatorio.';
    END IF;
    IF ST_GeometryType(ST_GeomFromText(p_poligono_wkt, 4326, 'axis-order=long-lat')) <> 'POLYGON'
       OR ST_IsValid(ST_GeomFromText(p_poligono_wkt, 4326, 'axis-order=long-lat')) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El WKT debe representar un poligono valido.';
    END IF;

    INSERT INTO parcela (id_productor, codigo_catastral, ubigeo, sector_agricola, area_hectareas, poligono)
    VALUES (
        p_id_productor, TRIM(p_codigo_catastral), p_ubigeo, TRIM(p_sector_agricola),
        p_area_hectareas, ST_GeomFromText(p_poligono_wkt, 4326, 'axis-order=long-lat')
    );
END$$

DROP PROCEDURE IF EXISTS sp_registrar_cultivo$$
CREATE PROCEDURE sp_registrar_cultivo (
    IN p_nombre_comun VARCHAR(100),
    IN p_variedad VARCHAR(100)
)
BEGIN
    IF p_nombre_comun IS NULL OR TRIM(p_nombre_comun) = '' OR
       p_variedad IS NULL OR TRIM(p_variedad) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre comun y variedad del cultivo son obligatorios.';
    END IF;

    INSERT INTO cultivo (nombre_comun, variedad)
    VALUES (TRIM(p_nombre_comun), TRIM(p_variedad));
END$$

DROP PROCEDURE IF EXISTS sp_registrar_lote$$
CREATE PROCEDURE sp_registrar_lote (
    IN p_id_parcela INT,
    IN p_id_cultivo INT,
    IN p_codigo_lote VARCHAR(40),
    IN p_fecha_siembra DATE,
    IN p_fecha_poda DATE,
    IN p_edad_plantas_anios DECIMAL(5,2),
    IN p_rendimiento_estimado_tn DECIMAL(12,3)
)
BEGIN
    IF p_fecha_siembra IS NULL OR p_fecha_siembra > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de siembra no puede ser futura.';
    END IF;
    IF p_fecha_poda IS NOT NULL AND (p_fecha_poda < p_fecha_siembra OR p_fecha_poda > CURRENT_DATE()) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de poda debe estar entre la siembra y hoy.';
    END IF;
    IF p_edad_plantas_anios IS NULL OR p_edad_plantas_anios < 0 OR p_edad_plantas_anios > 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La edad de las plantas debe estar entre 0 y 100 anos.';
    END IF;
    IF p_rendimiento_estimado_tn IS NULL OR p_rendimiento_estimado_tn <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rendimiento estimado debe ser mayor que cero.';
    END IF;

    INSERT INTO lote_agricola (
        id_parcela, id_cultivo, codigo_lote, fecha_siembra, fecha_poda,
        edad_plantas_anios, rendimiento_estimado_tn
    ) VALUES (
        p_id_parcela, p_id_cultivo, TRIM(p_codigo_lote), p_fecha_siembra, p_fecha_poda,
        p_edad_plantas_anios, p_rendimiento_estimado_tn
    );
END$$

-- ============================================================================
-- 3. TRIGGERS - MODULO 2 (INSPECCION FITOSANITARIA)
-- ============================================================================
DROP TRIGGER IF EXISTS trg_calcular_carencia$$
CREATE TRIGGER trg_calcular_carencia
BEFORE INSERT ON aplicacion_fitosanitaria
FOR EACH ROW
BEGIN
    DECLARE dias INT;
    SELECT periodo_carencia_dias INTO dias
    FROM producto_fitosanitario
    WHERE id_fitosanitario = NEW.id_fitosanitario;

    SET NEW.fecha_liberacion = DATE_ADD(NEW.fecha_aplicacion, INTERVAL dias DAY);
END$$

DROP TRIGGER IF EXISTS trg_validar_cosecha_inspeccion$$
CREATE TRIGGER trg_validar_cosecha_inspeccion
BEFORE INSERT ON acta_inspeccion_precosecha
FOR EACH ROW
BEGIN
    DECLARE cert_vencidas INT;
    DECLARE carencia_activa INT;

    SELECT COUNT(*) INTO cert_vencidas
    FROM parcela_certificacion pc
    JOIN lote_agricola la ON pc.id_parcela = la.id_parcela
    WHERE la.id_lote = NEW.id_lote
      AND pc.fecha_vencimiento < NEW.fecha_inspeccion;

    IF cert_vencidas > 0 AND NEW.resultado = 'APROBADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: No se puede aprobar la inspeccion, la parcela tiene certificaciones vencidas.';
    END IF;

    SELECT COUNT(*) INTO carencia_activa
    FROM aplicacion_fitosanitaria af
    WHERE af.id_lote = NEW.id_lote
      AND NEW.fecha_cosecha_planificada < af.fecha_liberacion;

    IF carencia_activa > 0 AND NEW.resultado = 'APROBADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: No se puede aprobar la inspeccion, la fecha de cosecha planificada esta dentro del periodo de carencia quimica.';
    END IF;

    IF NEW.resultado = 'APROBADO' THEN
        UPDATE lote_agricola
        SET estado = 'HABILITADO_PARA_COSECHA'
        WHERE id_lote = NEW.id_lote;
    END IF;
END$$

-- ============================================================================
-- 4. PROCEDIMIENTOS ALMACENADOS - MODULO 3 (ACOPIO Y CALIDAD)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_registrar_ticket_acopio$$
CREATE PROCEDURE sp_registrar_ticket_acopio (
    IN p_id_lote INT,
    IN p_id_planta INT,
    IN p_id_acta INT,
    IN p_id_tarifa INT,
    IN p_peso_bruto DECIMAL(12,2),
    IN p_tara DECIMAL(12,2)
)
BEGIN
    IF p_peso_bruto <= p_tara THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso bruto debe ser mayor estrictamente que la tara.';
    END IF;

    INSERT INTO ticket_acopio (
        id_lote, id_planta, id_acta, id_tarifa, fecha_recepcion, peso_bruto, tara, estado_ticket
    ) VALUES (
        p_id_lote, p_id_planta, p_id_acta, p_id_tarifa, NOW(), p_peso_bruto, p_tara, 'REGISTRADO'
    );
END$$

DROP PROCEDURE IF EXISTS sp_registrar_evaluacion_calidad$$
CREATE PROCEDURE sp_registrar_evaluacion_calidad (
    IN p_id_ticket INT,
    IN p_porcentaje_descarte DECIMAL(5,2),
    IN p_causa_descarte VARCHAR(30),
    IN p_observaciones TEXT
)
BEGIN
    DECLARE v_peso_bruto DECIMAL(12,2);
    DECLARE v_tara DECIMAL(12,2);
    DECLARE v_peso_neto DECIMAL(12,2);
    DECLARE v_peso_descarte DECIMAL(12,2);
    DECLARE v_peso_neto_pagable DECIMAL(12,2);

    SELECT peso_bruto, tara INTO v_peso_bruto, v_tara
    FROM ticket_acopio
    WHERE id_ticket = p_id_ticket;

    IF v_peso_bruto IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El ticket de acopio especificado no existe.';
    END IF;

    SET v_peso_neto = v_peso_bruto - v_tara;
    SET v_peso_descarte = v_peso_neto * (p_porcentaje_descarte / 100.0);
    SET v_peso_neto_pagable = v_peso_neto - v_peso_descarte;

    INSERT INTO evaluacion_calidad_descarte (
        id_ticket, porcentaje_descarte, causa_descarte, peso_descarte, peso_neto_pagable, observaciones
    ) VALUES (
        p_id_ticket, p_porcentaje_descarte, p_causa_descarte, v_peso_descarte, v_peso_neto_pagable, p_observaciones
    );

    UPDATE ticket_acopio
    SET estado_ticket = 'EVALUADO'
    WHERE id_ticket = p_id_ticket;
END$$

-- ============================================================================
-- 5. TRIGGERS Y PROCEDIMIENTOS - MODULO 4 (EMPAQUE Y EMBARQUE)
-- ============================================================================
DROP TRIGGER IF EXISTS trg_validar_empaque_pallet_ticket$$
CREATE TRIGGER trg_validar_empaque_pallet_ticket
BEFORE INSERT ON pallet_ticket_detalle
FOR EACH ROW
BEGIN
    DECLARE v_estado_pallet VARCHAR(20);
    DECLARE v_estado_ticket VARCHAR(20);
    DECLARE v_estado_lote VARCHAR(30);
    DECLARE v_mercado VARCHAR(30);
    DECLARE v_pagable DECIMAL(12,2);
    DECLARE v_asignado DECIMAL(12,2);

    SELECT estado_pallet INTO v_estado_pallet
    FROM pallet WHERE id_pallet = NEW.id_pallet;

    IF v_estado_pallet IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pallet especificado no existe.';
    END IF;
    IF v_estado_pallet <> 'ARMADO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden agregar tickets a pallets en estado ARMADO.';
    END IF;

    SELECT t.estado_ticket, l.estado, ta.tipo_mercado, e.peso_neto_pagable
    INTO v_estado_ticket, v_estado_lote, v_mercado, v_pagable
    FROM ticket_acopio t
    INNER JOIN lote_agricola l ON l.id_lote = t.id_lote
    INNER JOIN tarifario_acopio ta ON ta.id_tarifa = t.id_tarifa
    LEFT JOIN evaluacion_calidad_descarte e ON e.id_ticket = t.id_ticket
    WHERE t.id_ticket = NEW.id_ticket;

    IF v_estado_ticket IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El ticket de acopio especificado no existe.';
    END IF;
    IF v_estado_lote <> 'HABILITADO_PARA_COSECHA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN17: el lote de origen no esta habilitado para cosecha.';
    END IF;
    IF v_estado_ticket NOT IN ('EVALUADO', 'LIQUIDADO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El ticket debe tener evaluacion de calidad antes de empacarse.';
    END IF;
    IF v_mercado <> 'EXPORTACION' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo el producto de mercado EXPORTACION puede paletizarse.';
    END IF;

    SELECT COALESCE(SUM(peso_aportado_kg), 0) INTO v_asignado
    FROM pallet_ticket_detalle WHERE id_ticket = NEW.id_ticket;

    IF v_asignado + NEW.peso_aportado_kg > v_pagable THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso asignado a pallets excede el peso neto pagable del ticket.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_actualizar_totales_pallet$$
CREATE TRIGGER trg_actualizar_totales_pallet
AFTER INSERT ON pallet_ticket_detalle
FOR EACH ROW
BEGIN
    UPDATE pallet
    SET peso_neto_kg = peso_neto_kg + NEW.peso_aportado_kg,
        total_cajas = total_cajas + NEW.numero_cajas
    WHERE id_pallet = NEW.id_pallet;
END$$

DROP PROCEDURE IF EXISTS sp_crear_pallet$$
CREATE PROCEDURE sp_crear_pallet (
    IN p_id_planta INT,
    IN p_tipo_codigo VARCHAR(10),
    OUT p_id_pallet INT
)
BEGIN
    DECLARE v_codigo VARCHAR(40);
    IF p_tipo_codigo NOT IN ('GS1_128', 'QR') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de codigo debe ser GS1_128 o QR.';
    END IF;

    SET v_codigo = CONCAT(
        IF(p_tipo_codigo = 'GS1_128', 'GS1-', 'QR-'),
        LPAD(p_id_planta, 3, '0'),
        DATE_FORMAT(NOW(), '%y%m%d'),
        '-',
        UPPER(SUBSTRING(REPLACE(UUID(), '-', ''), 1, 12))
    );

    INSERT INTO pallet (id_planta, codigo_trazabilidad, tipo_codigo)
    VALUES (p_id_planta, v_codigo, p_tipo_codigo);

    SET p_id_pallet = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS sp_agregar_ticket_a_pallet$$
CREATE PROCEDURE sp_agregar_ticket_a_pallet (
    IN p_id_pallet INT,
    IN p_id_ticket INT,
    IN p_peso_kg DECIMAL(12,2),
    IN p_cajas INT
)
BEGIN
    INSERT INTO pallet_ticket_detalle (id_pallet, id_ticket, peso_aportado_kg, numero_cajas)
    VALUES (p_id_pallet, p_id_ticket, p_peso_kg, p_cajas);
END$$

DROP PROCEDURE IF EXISTS sp_crear_contenedor$$
CREATE PROCEDURE sp_crear_contenedor (
    IN p_codigo_contenedor VARCHAR(11),
    IN p_puerto_salida VARCHAR(80),
    IN p_naviera VARCHAR(100),
    IN p_temperatura_c DECIMAL(4,1),
    IN p_puerto_destino VARCHAR(100),
    OUT p_id_contenedor INT
)
BEGIN
    IF p_puerto_salida IS NULL OR TRIM(p_puerto_salida) = '' OR
       p_naviera IS NULL OR TRIM(p_naviera) = '' OR
       p_puerto_destino IS NULL OR TRIM(p_puerto_destino) = '' OR
       p_temperatura_c IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN19: puerto de salida, naviera, temperatura reefer y puerto de destino son obligatorios.';
    END IF;

    INSERT INTO contenedor_maritimo (codigo_contenedor, puerto_salida, naviera, temperatura_reefer_c, puerto_destino)
    VALUES (UPPER(TRIM(p_codigo_contenedor)), TRIM(p_puerto_salida), TRIM(p_naviera), p_temperatura_c, TRIM(p_puerto_destino));

    SET p_id_contenedor = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS sp_asignar_pallet_contenedor$$
CREATE PROCEDURE sp_asignar_pallet_contenedor (
    IN p_id_contenedor INT,
    IN p_id_pallet INT
)
BEGIN
    INSERT INTO contenedor_pallet (id_contenedor, id_pallet)
    VALUES (p_id_contenedor, p_id_pallet);
END$$

DROP PROCEDURE IF EXISTS sp_trazabilidad_contenedor$$
CREATE PROCEDURE sp_trazabilidad_contenedor (IN p_codigo_contenedor VARCHAR(11))
BEGIN
    SELECT * FROM vw_trazabilidad_inversa
    WHERE codigo_contenedor = UPPER(TRIM(p_codigo_contenedor))
    ORDER BY codigo_trazabilidad, id_ticket;
END$$

DROP PROCEDURE IF EXISTS sp_trazabilidad_pallet$$
CREATE PROCEDURE sp_trazabilidad_pallet (IN p_codigo_trazabilidad VARCHAR(40))
BEGIN
    SELECT * FROM vw_trazabilidad_inversa
    WHERE codigo_trazabilidad = TRIM(p_codigo_trazabilidad)
    ORDER BY id_ticket;
END$$

DELIMITER ;

-- ============================================================================
-- 6. VISTA MAESTRA DE TRAZABILIDAD INVERSA (RN20)
-- ============================================================================
CREATE OR REPLACE VIEW vw_trazabilidad_inversa AS
SELECT
    c.id_contenedor,
    c.codigo_contenedor,
    c.puerto_salida,
    c.naviera,
    c.temperatura_reefer_c,
    c.puerto_destino,
    c.fecha_embarque,
    c.estado_contenedor,
    p.id_pallet,
    p.codigo_trazabilidad,
    p.tipo_codigo,
    d.peso_aportado_kg,
    d.numero_cajas,
    t.id_ticket,
    t.fecha_recepcion,
    pl.nombre_planta,
    a.id_acta,
    a.fecha_inspeccion,
    l.id_lote,
    l.codigo_lote,
    cu.nombre_comun AS cultivo,
    cu.variedad,
    pa.id_parcela,
    pa.codigo_catastral,
    pa.sector_agricola,
    pr.id_productor,
    pr.nombre_completo AS productor,
    pr.tipo_asociacion,
    co.razon_social AS cooperativa
FROM contenedor_maritimo AS c
INNER JOIN contenedor_pallet AS cp ON cp.id_contenedor = c.id_contenedor
INNER JOIN pallet AS p ON p.id_pallet = cp.id_pallet
INNER JOIN pallet_ticket_detalle AS d ON d.id_pallet = p.id_pallet
INNER JOIN ticket_acopio AS t ON t.id_ticket = d.id_ticket
INNER JOIN planta_acopio AS pl ON pl.id_planta = t.id_planta
INNER JOIN lote_agricola AS l ON l.id_lote = t.id_lote
INNER JOIN cultivo AS cu ON cu.id_cultivo = l.id_cultivo
INNER JOIN parcela AS pa ON pa.id_parcela = l.id_parcela
INNER JOIN productor AS pr ON pr.id_productor = pa.id_productor
LEFT JOIN cooperativa AS co ON co.id_cooperativa = pr.id_cooperativa
LEFT JOIN acta_inspeccion_precosecha AS a ON a.id_acta = t.id_acta;