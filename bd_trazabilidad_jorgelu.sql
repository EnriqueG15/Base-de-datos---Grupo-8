DROP DATABASE IF EXISTS bd_trazabilidad_jorgelu;
CREATE DATABASE bd_trazabilidad_jorgelu
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_spanish_ci;
USE bd_trazabilidad_jorgelu;

-- ÁREA 1: GESTIÓN DE PRODUCTORES, PARCELAS Y CULTIVOS (5 TABLAS)

CREATE TABLE cooperativa (
    id_cooperativa INT NOT NULL AUTO_INCREMENT,
    ruc VARCHAR(11) NOT NULL,
    razon_social VARCHAR(150) NOT NULL,
    direccion VARCHAR(200),
    ubigeo CHAR(6),
    telefono VARCHAR(20),
    correo_electronico VARCHAR(120),
    CONSTRAINT pk_cooperativa PRIMARY KEY (id_cooperativa),
    CONSTRAINT uq_cooperativa_ruc UNIQUE (ruc),
    CONSTRAINT ck_cooperativa_ruc CHECK (ruc REGEXP '^[0-9]{11}$'),
    CONSTRAINT ck_cooperativa_ubigeo CHECK (ubigeo IS NULL OR ubigeo REGEXP '^[0-9]{6}$')
) ENGINE=InnoDB COMMENT='AREA 1: Cooperativas Agrarias';

CREATE TABLE productor (
    id_productor INT NOT NULL AUTO_INCREMENT,
    id_cooperativa INT NULL,
    tipo_documento ENUM('DNI', 'RUC') NOT NULL,
    numero_documento VARCHAR(11) NOT NULL,
    nombre_completo VARCHAR(160) NOT NULL,
    tipo_asociacion ENUM('SOCIO_COOPERATIVA', 'INDEPENDIENTE', 'PROVEEDOR_DIRECTO') NOT NULL,
    telefono VARCHAR(20) NOT NULL,
    correo_electronico VARCHAR(120),
    banco VARCHAR(80) NOT NULL,
    tipo_cuenta ENUM('AHORROS', 'CORRIENTE') NOT NULL,
    numero_cuenta VARCHAR(30) NOT NULL,
    cci VARCHAR(20),
    CONSTRAINT pk_productor PRIMARY KEY (id_productor),
    CONSTRAINT uq_productor_documento UNIQUE (tipo_documento, numero_documento),
    CONSTRAINT fk_productor_cooperativa FOREIGN KEY (id_cooperativa)
        REFERENCES cooperativa (id_cooperativa) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_productor_documento CHECK (
        (tipo_documento = 'DNI' AND numero_documento REGEXP '^[0-9]{8}$') OR
        (tipo_documento = 'RUC' AND numero_documento REGEXP '^[0-9]{11}$')
    ),
    CONSTRAINT ck_productor_asociacion CHECK (
        (tipo_asociacion = 'SOCIO_COOPERATIVA' AND id_cooperativa IS NOT NULL) OR
        (tipo_asociacion IN ('INDEPENDIENTE', 'PROVEEDOR_DIRECTO') AND id_cooperativa IS NULL)
    ),
    CONSTRAINT ck_productor_cci CHECK (cci IS NULL OR cci REGEXP '^[0-9]{20}$')
) ENGINE=InnoDB COMMENT='AREA 1: Padrón de Productores';

CREATE TABLE parcela (
    id_parcela INT NOT NULL AUTO_INCREMENT,
    id_productor INT NOT NULL,
    codigo_catastral VARCHAR(40) NOT NULL,
    ubigeo CHAR(6) NOT NULL,
    sector_agricola VARCHAR(120) NOT NULL,
    area_hectareas DECIMAL(12,4) NOT NULL,
    poligono POLYGON NOT NULL SRID 4326,
    CONSTRAINT pk_parcela PRIMARY KEY (id_parcela),
    CONSTRAINT uq_parcela_codigo_catastral UNIQUE (codigo_catastral),
    CONSTRAINT fk_parcela_productor FOREIGN KEY (id_productor)
        REFERENCES productor (id_productor) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_parcela_ubigeo CHECK (ubigeo REGEXP '^[0-9]{6}$'),
    CONSTRAINT ck_parcela_area CHECK (area_hectareas > 0),
    SPATIAL INDEX idx_parcela_poligono (poligono)
) ENGINE=InnoDB COMMENT='AREA 1: Catastro y Polígono Geoespacial';

CREATE TABLE cultivo (
    id_cultivo INT NOT NULL AUTO_INCREMENT,
    nombre_comun VARCHAR(100) NOT NULL,
    variedad VARCHAR(100) NOT NULL,
    CONSTRAINT pk_cultivo PRIMARY KEY (id_cultivo),
    CONSTRAINT uq_cultivo_nombre_variedad UNIQUE (nombre_comun, variedad)
) ENGINE=InnoDB COMMENT='AREA 1: Catálogo de Cultivos';

CREATE TABLE lote_agricola (
    id_lote INT NOT NULL AUTO_INCREMENT,
    id_parcela INT NOT NULL,
    id_cultivo INT NOT NULL,
    codigo_lote VARCHAR(40) NOT NULL,
    fecha_siembra DATE NOT NULL,
    fecha_poda DATE,
    edad_plantas_anios DECIMAL(5,2) NOT NULL,
    rendimiento_estimado_tn DECIMAL(12,3) NOT NULL,
    estado ENUM('REGISTRADO', 'HABILITADO_PARA_COSECHA', 'BLOQUEADO') NOT NULL DEFAULT 'REGISTRADO',
    CONSTRAINT pk_lote_agricola PRIMARY KEY (id_lote),
    CONSTRAINT uq_lote_parcela_codigo UNIQUE (id_parcela, codigo_lote),
    CONSTRAINT fk_lote_parcela FOREIGN KEY (id_parcela)
        REFERENCES parcela (id_parcela) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_lote_cultivo FOREIGN KEY (id_cultivo)
        REFERENCES cultivo (id_cultivo) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_lote_edad CHECK (edad_plantas_anios >= 0 AND edad_plantas_anios <= 100),
    CONSTRAINT ck_lote_rendimiento CHECK (rendimiento_estimado_tn > 0),
    CONSTRAINT ck_lote_fechas CHECK (fecha_poda IS NULL OR fecha_poda >= fecha_siembra)
) ENGINE=InnoDB COMMENT='AREA 1: Lotes de Producción Agrícola';

-- ÁREA 2: CERTIFICACIONES E INSPECCIÓN FITOSANITARIA (6 TABLAS)

CREATE TABLE catalogo_certificacion (
    id_certificacion INT NOT NULL AUTO_INCREMENT,
    nombre_certificacion VARCHAR(100) NOT NULL,
    entidad_emisora VARCHAR(100) NOT NULL,
    CONSTRAINT pk_catalogo_certificacion PRIMARY KEY (id_certificacion)
) ENGINE=InnoDB COMMENT='AREA 2: Catálogo de Certificaciones';

CREATE TABLE parcela_certificacion (
    id_parcela_cert INT NOT NULL AUTO_INCREMENT,
    id_parcela INT NOT NULL,
    id_certificacion INT NOT NULL,
    fecha_vencimiento DATE NOT NULL,
    CONSTRAINT pk_parcela_certificacion PRIMARY KEY (id_parcela_cert),
    CONSTRAINT fk_parcert_parcela FOREIGN KEY (id_parcela)
        REFERENCES parcela (id_parcela) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_parcert_certificacion FOREIGN KEY (id_certificacion)
        REFERENCES catalogo_certificacion (id_certificacion) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='AREA 2: Certificaciones por Parcela';

CREATE TABLE producto_fitosanitario (
    id_fitosanitario INT NOT NULL AUTO_INCREMENT,
    nombre_comercial VARCHAR(100) NOT NULL,
    principio_activo VARCHAR(100) NOT NULL,
    periodo_carencia_dias INT NOT NULL,
    CONSTRAINT pk_producto_fitosanitario PRIMARY KEY (id_fitosanitario),
    CONSTRAINT ck_fito_carencia CHECK (periodo_carencia_dias >= 0)
) ENGINE=InnoDB COMMENT='AREA 2: Plaguicidas y Periodos de Carencia';

CREATE TABLE inspector (
    id_inspector INT NOT NULL AUTO_INCREMENT,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    dni VARCHAR(8) NOT NULL,
    registro_senasa VARCHAR(50) NOT NULL,
    CONSTRAINT pk_inspector PRIMARY KEY (id_inspector),
    CONSTRAINT uq_inspector_dni UNIQUE (dni),
    CONSTRAINT uq_inspector_senasa UNIQUE (registro_senasa)
) ENGINE=InnoDB COMMENT='AREA 2: Inspectores Autorizados';

CREATE TABLE aplicacion_fitosanitaria (
    id_aplicacion INT NOT NULL AUTO_INCREMENT,
    id_lote INT NOT NULL,
    id_fitosanitario INT NOT NULL,
    fecha_aplicacion DATE NOT NULL,
    fecha_liberacion DATE NOT NULL,
    CONSTRAINT pk_aplicacion_fitosanitaria PRIMARY KEY (id_aplicacion),
    CONSTRAINT fk_aplfito_lote FOREIGN KEY (id_lote)
        REFERENCES lote_agricola (id_lote) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_aplfito_fitosanitario FOREIGN KEY (id_fitosanitario)
        REFERENCES producto_fitosanitario (id_fitosanitario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='AREA 2: Control de Aplicaciones Químicas';

CREATE TABLE acta_inspeccion_precosecha (
    id_acta INT NOT NULL AUTO_INCREMENT,
    id_lote INT NOT NULL,
    id_inspector INT NOT NULL,
    fecha_inspeccion DATE NOT NULL,
    fecha_cosecha_planificada DATE NOT NULL,
    resultado ENUM('APROBADO', 'RECHAZADO') NOT NULL,
    CONSTRAINT pk_acta_inspeccion PRIMARY KEY (id_acta),
    CONSTRAINT fk_acta_lote FOREIGN KEY (id_lote)
        REFERENCES lote_agricola (id_lote) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acta_inspector FOREIGN KEY (id_inspector)
        REFERENCES inspector (id_inspector) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='AREA 2: Actas de Liberación Pre-Cosecha';

-- ÁREA 3: ACOPIO, PESAJE, CALIDAD Y LIQUIDACIÓN (4 TABLAS)

CREATE TABLE planta_acopio (
    id_planta INT NOT NULL AUTO_INCREMENT,
    nombre_planta VARCHAR(100) NOT NULL,
    ubicacion VARCHAR(150) NOT NULL,
    capacidad_diaria_tn DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_planta_acopio PRIMARY KEY (id_planta),
    CONSTRAINT uq_planta_nombre UNIQUE (nombre_planta),
    CONSTRAINT ck_planta_capacidad CHECK (capacidad_diaria_tn > 0)
) ENGINE=InnoDB COMMENT='AREA 3: Sedes de Acopio y Procesamiento';

CREATE TABLE tarifario_acopio (
    id_tarifa INT NOT NULL AUTO_INCREMENT,
    id_cultivo INT NOT NULL,
    tipo_mercado ENUM('EXPORTACION', 'MERCADO_NACIONAL') NOT NULL,
    calibre_promedio VARCHAR(50) NOT NULL,
    precio_por_kg DECIMAL(10,2) NOT NULL,
    fecha_inicio_vigencia DATE NOT NULL,
    fecha_fin_vigencia DATE NOT NULL,
    CONSTRAINT pk_tarifario_acopio PRIMARY KEY (id_tarifa),
    CONSTRAINT fk_tarifa_cultivo FOREIGN KEY (id_cultivo)
        REFERENCES cultivo (id_cultivo) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_tarifa_precio CHECK (precio_por_kg > 0),
    CONSTRAINT ck_tarifa_fechas CHECK (fecha_fin_vigencia >= fecha_inicio_vigencia)
) ENGINE=InnoDB COMMENT='AREA 3: Matriz de Precios por Calibre y Mercado';

CREATE TABLE ticket_acopio (
    id_ticket INT NOT NULL AUTO_INCREMENT,
    id_lote INT NOT NULL,
    id_planta INT NOT NULL,
    id_acta INT NOT NULL,
    id_tarifa INT NOT NULL,
    fecha_recepcion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    peso_bruto DECIMAL(12,2) NOT NULL,
    tara DECIMAL(12,2) NOT NULL,
    estado_ticket ENUM('REGISTRADO', 'EVALUADO', 'LIQUIDADO', 'RECHAZADO') NOT NULL DEFAULT 'REGISTRADO',
    CONSTRAINT pk_ticket_acopio PRIMARY KEY (id_ticket),
    CONSTRAINT fk_ticket_lote FOREIGN KEY (id_lote)
        REFERENCES lote_agricola (id_lote) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_planta FOREIGN KEY (id_planta)
        REFERENCES planta_acopio (id_planta) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_acta FOREIGN KEY (id_acta)
        REFERENCES acta_inspeccion_precosecha (id_acta) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_tarifa FOREIGN KEY (id_tarifa)
        REFERENCES tarifario_acopio (id_tarifa) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_ticket_pesos CHECK (peso_bruto > tara AND tara >= 0)
) ENGINE=InnoDB COMMENT='AREA 3: Recepción y Pesaje de Materia Prima';

CREATE TABLE evaluacion_calidad_descarte (
    id_evaluacion INT NOT NULL AUTO_INCREMENT,
    id_ticket INT NOT NULL,
    porcentaje_descarte DECIMAL(5,2) NOT NULL,
    causa_descarte ENUM('PLAGA', 'DEFORMIDAD', 'FRUTA_MADURA', 'OTRO') NOT NULL,
    peso_descarte DECIMAL(12,2) NOT NULL,
    peso_neto_pagable DECIMAL(12,2) NOT NULL,
    observaciones TEXT,
    CONSTRAINT pk_evaluacion_calidad PRIMARY KEY (id_evaluacion),
    CONSTRAINT uq_evaluacion_ticket UNIQUE (id_ticket),
    CONSTRAINT fk_evaluacion_ticket FOREIGN KEY (id_ticket)
        REFERENCES ticket_acopio (id_ticket) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_evaluacion_porcentaje CHECK (porcentaje_descarte >= 0 AND porcentaje_descarte <= 100),
    CONSTRAINT ck_evaluacion_pesos CHECK (peso_descarte >= 0 AND peso_neto_pagable >= 0)
) ENGINE=InnoDB COMMENT='AREA 3: Auditoría de Descarte y Peso Neto';

-- ÁREA 4: EMPAQUE, PALETIZADO Y EMBARQUE MARÍTIMO (4 TABLAS)

CREATE TABLE pallet (
    id_pallet INT NOT NULL AUTO_INCREMENT,
    id_planta INT NOT NULL,
    codigo_trazabilidad VARCHAR(40) NOT NULL,
    tipo_codigo ENUM('GS1_128', 'QR') NOT NULL DEFAULT 'GS1_128',
    fecha_paletizado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_cajas INT NOT NULL DEFAULT 0,
    peso_neto_kg DECIMAL(12,2) NOT NULL DEFAULT 0,
    estado_pallet ENUM('ARMADO', 'CONSOLIDADO', 'EMBARCADO') NOT NULL DEFAULT 'ARMADO',
    CONSTRAINT pk_pallet PRIMARY KEY (id_pallet),
    CONSTRAINT uq_pallet_codigo_trazabilidad UNIQUE (codigo_trazabilidad),
    CONSTRAINT fk_pallet_planta FOREIGN KEY (id_planta)
        REFERENCES planta_acopio (id_planta) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_pallet_codigo CHECK (CHAR_LENGTH(TRIM(codigo_trazabilidad)) >= 10),
    CONSTRAINT ck_pallet_totales CHECK (total_cajas >= 0 AND peso_neto_kg >= 0)
) ENGINE=InnoDB COMMENT='AREA 4: Unidades de Empaque con Código QR/GS1';

CREATE TABLE pallet_ticket_detalle (
    id_pallet INT NOT NULL,
    id_ticket INT NOT NULL,
    peso_aportado_kg DECIMAL(12,2) NOT NULL,
    numero_cajas INT NOT NULL,
    CONSTRAINT pk_pallet_ticket_detalle PRIMARY KEY (id_pallet, id_ticket),
    CONSTRAINT fk_ptd_pallet FOREIGN KEY (id_pallet)
        REFERENCES pallet (id_pallet) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ptd_ticket FOREIGN KEY (id_ticket)
        REFERENCES ticket_acopio (id_ticket) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_ptd_peso CHECK (peso_aportado_kg > 0),
    CONSTRAINT ck_ptd_cajas CHECK (numero_cajas > 0),
    INDEX idx_ptd_ticket (id_ticket)
) ENGINE=InnoDB COMMENT='AREA 4: Trazabilidad N:M Pallet - Ticket';

CREATE TABLE contenedor_maritimo (
    id_contenedor INT NOT NULL AUTO_INCREMENT,
    codigo_contenedor VARCHAR(11) NOT NULL,
    puerto_salida VARCHAR(80) NOT NULL,
    naviera VARCHAR(100) NOT NULL,
    temperatura_reefer_c DECIMAL(4,1) NOT NULL,
    puerto_destino VARCHAR(100) NOT NULL,
    fecha_embarque DATETIME NULL,
    estado_contenedor ENUM('EN_CONSOLIDACION', 'EMBARCADO') NOT NULL DEFAULT 'EN_CONSOLIDACION',
    CONSTRAINT pk_contenedor_maritimo PRIMARY KEY (id_contenedor),
    CONSTRAINT uq_contenedor_codigo UNIQUE (codigo_contenedor),
    CONSTRAINT ck_contenedor_codigo CHECK (codigo_contenedor REGEXP '^[A-Z]{4}[0-9]{7}$'),
    CONSTRAINT ck_contenedor_puertos CHECK (
        TRIM(puerto_salida) <> '' AND TRIM(naviera) <> '' AND TRIM(puerto_destino) <> ''
    ),
    CONSTRAINT ck_contenedor_temperatura CHECK (temperatura_reefer_c BETWEEN -30 AND 30),
    CONSTRAINT ck_contenedor_embarque CHECK (
        (estado_contenedor = 'EMBARCADO' AND fecha_embarque IS NOT NULL) OR
        (estado_contenedor = 'EN_CONSOLIDACION')
    )
) ENGINE=InnoDB COMMENT='AREA 4: Contenedores Reefer de Exportación';

CREATE TABLE contenedor_pallet (
    id_contenedor INT NOT NULL,
    id_pallet INT NOT NULL,
    fecha_carga DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_contenedor_pallet PRIMARY KEY (id_contenedor, id_pallet),
    CONSTRAINT fk_cp_contenedor FOREIGN KEY (id_contenedor)
        REFERENCES contenedor_maritimo (id_contenedor) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_cp_pallet FOREIGN KEY (id_pallet)
        REFERENCES pallet (id_pallet) ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_cp_pallet (id_pallet)
) ENGINE=InnoDB COMMENT='AREA 4: Consolidación N:M Contenedor - Pallet';