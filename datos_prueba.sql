USE bd_trazabilidad_jorgelu;

-- 1. DATOS DEL MODULO 1 (Cooperativas, Productores, Parcelas, Cultivos, Lotes)
START TRANSACTION;

CALL sp_registrar_cooperativa(
    '20601234567',
    'Cooperativa Agraria Valle Verde',
    'Carretera Panamericana Sur km 280, Ica',
    '110101',
    '056401200',
    'contacto@valleverde.example'
);

SET @id_cooperativa = (SELECT id_cooperativa FROM cooperativa WHERE ruc = '20601234567');

CALL sp_registrar_productor(
    @id_cooperativa, 'DNI', '45678912', 'Rosa Elena Quispe Huaman', 'SOCIO_COOPERATIVA',
    '987654321', 'rosa.quispe@example.test', 'BCP', 'AHORROS',
    '191234567890', '00219100123456789012'
);

CALL sp_registrar_productor(
    NULL, 'DNI', '71928364', 'Maria Fernanda Palomino Rojas', 'INDEPENDIENTE',
    '985111222', 'maria.palomino@example.test', 'BBVA', 'CORRIENTE',
    '001234567890', '01100100012345678901'
);

SET @id_productor_1 = (SELECT id_productor FROM productor WHERE tipo_documento = 'DNI' AND numero_documento = '45678912');
SET @id_productor_2 = (SELECT id_productor FROM productor WHERE tipo_documento = 'DNI' AND numero_documento = '71928364');

CALL sp_registrar_parcela(
    @id_productor_1, 'ICA-PAL-0001', '110101', 'Sector San Juan', 4.7500,
    'POLYGON((-75.7310 -14.0860, -75.7300 -14.0860, -75.7300 -14.0850, -75.7310 -14.0850, -75.7310 -14.0860))'
);

CALL sp_registrar_parcela(
    @id_productor_2, 'ICA-MAN-0002', '110201', 'Sector La Tinguina', 6.2000,
    'POLYGON((-75.7000 -14.0800, -75.6990 -14.0800, -75.6990 -14.0790, -75.7000 -14.0790, -75.7000 -14.0800))'
);

CALL sp_registrar_cultivo('Palta', 'Hass');
CALL sp_registrar_cultivo('Mango', 'Kent');

SET @id_parcela_1 = (SELECT id_parcela FROM parcela WHERE codigo_catastral = 'ICA-PAL-0001');
SET @id_parcela_2 = (SELECT id_parcela FROM parcela WHERE codigo_catastral = 'ICA-MAN-0002');
SET @id_cultivo_palta = (SELECT id_cultivo FROM cultivo WHERE nombre_comun = 'Palta' AND variedad = 'Hass');
SET @id_cultivo_mango = (SELECT id_cultivo FROM cultivo WHERE nombre_comun = 'Mango' AND variedad = 'Kent');

CALL sp_registrar_lote(@id_parcela_1, @id_cultivo_palta, 'LOTE-A1', '2022-08-15', '2026-03-10', 4.22, 18.500);
CALL sp_registrar_lote(@id_parcela_2, @id_cultivo_mango, 'LOTE-M1', '2021-11-20', '2026-02-18', 4.96, 24.000);

COMMIT;

-- 2. DATOS DEL MODULO 3 (Plantas y Tarifario)
START TRANSACTION;

INSERT INTO planta_acopio (nombre_planta, ubicacion, capacidad_diaria_tn) VALUES
    ('Planta Huaral', 'Carretera Longitudinal Norte km 75, Huaral', 200.00),
    ('Planta Ica', 'Fundo San Jose Sector Sur, Ica', 150.00);

INSERT INTO tarifario_acopio (id_cultivo, tipo_mercado, calibre_promedio, precio_por_kg, fecha_inicio_vigencia, fecha_fin_vigencia) VALUES
    (@id_cultivo_palta, 'EXPORTACION', 'Calibre 16-20', 4.50, '2026-01-01', '2026-12-31'),
    (@id_cultivo_mango, 'EXPORTACION', 'Calibre 8-10', 2.80, '2026-01-01', '2026-12-31');

COMMIT;

-- 3. DATOS DEL MODULO 2 Y FLUJO COMPLETO DE ACOPIO/EXPORTACION
START TRANSACTION;

INSERT INTO catalogo_certificacion (nombre_certificacion, entidad_emisora) VALUES
    ('GLOBALG.A.P.', 'FoodPLUS GmbH'),
    ('SENASA Produccion Primaria', 'SENASA');

SET @id_lote_a1 = (SELECT id_lote FROM lote_agricola WHERE id_parcela = @id_parcela_1 AND codigo_lote = 'LOTE-A1');
SET @id_lote_m1 = (SELECT id_lote FROM lote_agricola WHERE id_parcela = @id_parcela_2 AND codigo_lote = 'LOTE-M1');
SET @id_cert_gap = (SELECT id_certificacion FROM catalogo_certificacion WHERE nombre_certificacion = 'GLOBALG.A.P.');
SET @id_cert_sen = (SELECT id_certificacion FROM catalogo_certificacion WHERE nombre_certificacion = 'SENASA Produccion Primaria');

INSERT INTO parcela_certificacion (id_parcela, id_certificacion, fecha_vencimiento) VALUES
    (@id_parcela_1, @id_cert_gap, '2027-12-31'),
    (@id_parcela_2, @id_cert_sen, '2027-12-31');

INSERT INTO inspector (nombres, apellidos, dni, registro_senasa) VALUES
    ('Carlos Alberto', 'Mendoza Rivas', '40123456', 'SENASA-INS-0001');
SET @id_inspector = (SELECT id_inspector FROM inspector WHERE dni = '40123456');

INSERT INTO producto_fitosanitario (nombre_comercial, principio_activo, periodo_carencia_dias) VALUES
    ('Fitoprot 50 EC', 'Azoxistrobina', 7);
SET @id_fito = (SELECT id_fitosanitario FROM producto_fitosanitario WHERE nombre_comercial = 'Fitoprot 50 EC');

-- Aplicacion quimica (trigger calcula fecha_liberacion = 2026-03-27)
INSERT INTO aplicacion_fitosanitaria (id_lote, id_fitosanitario, fecha_aplicacion, fecha_liberacion) VALUES
    (@id_lote_a1, @id_fito, '2026-03-20', '2026-03-20');

-- Actas de inspeccion (trigger habilita ambos lotes)
INSERT INTO acta_inspeccion_precosecha (id_lote, id_inspector, fecha_inspeccion, fecha_cosecha_planificada, resultado) VALUES
    (@id_lote_a1, @id_inspector, '2026-04-01', '2026-04-05', 'APROBADO'),
    (@id_lote_m1, @id_inspector, '2026-04-01', '2026-04-05', 'APROBADO');

SET @id_acta_a1 = (SELECT id_acta FROM acta_inspeccion_precosecha WHERE id_lote = @id_lote_a1 LIMIT 1);
SET @id_acta_m1 = (SELECT id_acta FROM acta_inspeccion_precosecha WHERE id_lote = @id_lote_m1 LIMIT 1);
SET @id_tarifa_palta = (SELECT MIN(id_tarifa) FROM tarifario_acopio WHERE id_cultivo = @id_cultivo_palta AND tipo_mercado = 'EXPORTACION');
SET @id_tarifa_mango = (SELECT MIN(id_tarifa) FROM tarifario_acopio WHERE id_cultivo = @id_cultivo_mango AND tipo_mercado = 'EXPORTACION');

-- Tickets de acopio y evaluacion de calidad
CALL sp_registrar_ticket_acopio(@id_lote_a1, 1, @id_acta_a1, @id_tarifa_palta, 2500.00, 100.00);
SET @id_ticket_1 = LAST_INSERT_ID();
CALL sp_registrar_ticket_acopio(@id_lote_a1, 1, @id_acta_a1, @id_tarifa_palta, 1800.00, 80.00);
SET @id_ticket_2 = LAST_INSERT_ID();
CALL sp_registrar_ticket_acopio(@id_lote_m1, 1, @id_acta_m1, @id_tarifa_mango, 2000.00, 90.00);
SET @id_ticket_3 = LAST_INSERT_ID();

CALL sp_registrar_evaluacion_calidad(@id_ticket_1, 5.00, 'PLAGA', NULL);
CALL sp_registrar_evaluacion_calidad(@id_ticket_2, 4.00, 'DEFORMIDAD', NULL);
CALL sp_registrar_evaluacion_calidad(@id_ticket_3, 6.00, 'FRUTA_MADURA', NULL);

COMMIT;

-- 4. DATOS DEL MODULO 4 (Pallets y Contenedores)
START TRANSACTION;

CALL sp_crear_pallet(1, 'GS1_128', @id_pallet_1);
CALL sp_crear_pallet(1, 'QR', @id_pallet_2);
CALL sp_crear_pallet(1, 'GS1_128', @id_pallet_3);

CALL sp_agregar_ticket_a_pallet(@id_pallet_1, @id_ticket_1, 2000.00, 400);
CALL sp_agregar_ticket_a_pallet(@id_pallet_1, @id_ticket_2, 1000.00, 200);
CALL sp_agregar_ticket_a_pallet(@id_pallet_2, @id_ticket_3, 1700.00, 340);
CALL sp_agregar_ticket_a_pallet(@id_pallet_3, @id_ticket_1, 280.00, 56);
CALL sp_agregar_ticket_a_pallet(@id_pallet_3, @id_ticket_2, 600.00, 120);

-- Despacho maritimo en Puerto de Chancay
CALL sp_crear_contenedor('MSKU1234567', 'Chancay', 'Maersk Line', 5.0, 'Rotterdam', @id_cont_1);
CALL sp_asignar_pallet_contenedor(@id_cont_1, @id_pallet_1);
CALL sp_asignar_pallet_contenedor(@id_cont_1, @id_pallet_2);

-- Consolidacion en Puerto del Callao
CALL sp_crear_contenedor('MSCU7654321', 'Callao', 'MSC', 6.5, 'Los Angeles', @id_cont_2);
CALL sp_asignar_pallet_contenedor(@id_cont_2, @id_pallet_3);

COMMIT;