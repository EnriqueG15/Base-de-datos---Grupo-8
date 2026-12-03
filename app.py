import os
from datetime import date
from typing import Optional
import mysql.connector
from mysql.connector import Error
from fastapi import FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from pydantic import BaseModel
from dotenv import load_dotenv

load_dotenv()

app = FastAPI(title="Sistema de Trazabilidad - Jorgelu SAC")
app.mount("/static", StaticFiles(directory="static"), name="static")

# --- CONEXIÓN Y MANEJO DE ERRORES MYSQL ---
def get_conn():
    try:
        return mysql.connector.connect(
            host=os.getenv("DB_HOST", "localhost"),
            port=int(os.getenv("DB_PORT", 3306)),
            user=os.getenv("DB_USER", "root"),
            password=os.getenv("DB_PASSWORD", ""),
            database=os.getenv("DB_NAME", "bd_trazabilidad_jorgelu"),
        )
    except Error as e:
        raise HTTPException(status_code=500, detail=f"Error de conexión a MySQL: {e.msg}")

def handle_db_error(e: Error):
    # 1644 = SIGNAL SQLSTATE '45000' (Triggers y SPs), 1062 = UNIQUE, 1452 = FK, 3819 = CHECK
    if e.errno in (1644, 1062, 1452, 3819):
        raise HTTPException(status_code=400, detail=e.msg)
    raise HTTPException(status_code=500, detail=f"Error MySQL ({e.errno}): {e.msg}")

def fetch_all(query: str, params: tuple = ()):
    conn = get_conn()
    try:
        cur = conn.cursor(dictionary=True)
        cur.execute(query, params)
        return cur.fetchall()
    except Error as e:
        handle_db_error(e)
    finally:
        conn.close()

# --- RUTA PRINCIPAL (CARGA LA PÁGINA WEB) ---
@app.get("/")
def home():
    return FileResponse("static/index.html")

# --- MODELOS DE ENTRADA ---
class CooperativaIn(BaseModel):
    ruc: str
    razon_social: str
    direccion: Optional[str] = None
    ubigeo: Optional[str] = None
    telefono: Optional[str] = None
    correo_electronico: Optional[str] = None

class ProductorIn(BaseModel):
    id_cooperativa: Optional[int] = None
    tipo_documento: str
    numero_documento: str
    nombre_completo: str
    tipo_asociacion: str
    telefono: str
    correo_electronico: Optional[str] = None
    banco: str
    tipo_cuenta: str
    numero_cuenta: str
    cci: Optional[str] = None

class ParcelaIn(BaseModel):
    id_productor: int
    codigo_catastral: str
    ubigeo: str
    sector_agricola: str
    area_hectareas: float
    poligono_wkt: str

class CultivoIn(BaseModel):
    nombre_comun: str
    variedad: str

class LoteIn(BaseModel):
    id_parcela: int
    id_cultivo: int
    codigo_lote: str
    fecha_siembra: date
    fecha_poda: Optional[date] = None
    edad_plantas_anios: float
    rendimiento_estimado_tn: float

class AplicacionFitoIn(BaseModel):
    id_lote: int
    id_fitosanitario: int
    fecha_aplicacion: date

class ActaIn(BaseModel):
    id_lote: int
    id_inspector: int
    fecha_inspeccion: date
    fecha_cosecha_planificada: date
    resultado: str

class TicketIn(BaseModel):
    id_lote: int
    id_planta: int
    id_acta: int
    id_tarifa: int
    peso_bruto: float
    tara: float

class EvaluacionIn(BaseModel):
    id_ticket: int
    porcentaje_descarte: float
    causa_descarte: str
    observaciones: Optional[str] = None

class PalletIn(BaseModel):
    id_planta: int
    tipo_codigo: str = "GS1_128"

class PalletTicketIn(BaseModel):
    id_pallet: int
    id_ticket: int
    peso_kg: float
    cajas: int

class ContenedorIn(BaseModel):
    codigo_contenedor: str
    puerto_salida: str
    naviera: str
    temperatura_c: float
    puerto_destino: str

class ContenedorPalletIn(BaseModel):
    id_contenedor: int
    id_pallet: int

# MÓDULO 1: PRODUCTORES, PARCELAS Y LOTES
@app.get("/api/cooperativas")
def get_cooperativas():
    return fetch_all("SELECT * FROM cooperativa ORDER BY id_cooperativa DESC")

@app.post("/api/cooperativas")
def post_cooperativa(d: CooperativaIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_cooperativa", (d.ruc, d.razon_social, d.direccion, d.ubigeo, d.telefono, d.correo_electronico))
        conn.commit()
        return {"mensaje": "Cooperativa registrada correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/productores")
def get_productores():
    return fetch_all("""
        SELECT p.*, c.razon_social AS cooperativa
        FROM productor p LEFT JOIN cooperativa c ON c.id_cooperativa = p.id_cooperativa
        ORDER BY p.id_productor DESC
    """)

@app.post("/api/productores")
def post_productor(d: ProductorIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_productor", (
            d.id_cooperativa, d.tipo_documento, d.numero_documento, d.nombre_completo,
            d.tipo_asociacion, d.telefono, d.correo_electronico, d.banco,
            d.tipo_cuenta, d.numero_cuenta, d.cci
        ))
        conn.commit()
        return {"mensaje": "Productor registrado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/parcelas")
def get_parcelas():
    return fetch_all("""
        SELECT pa.id_parcela, pa.id_productor, pr.nombre_completo AS productor,
               pa.codigo_catastral, pa.ubigeo, pa.sector_agricola,
               pa.area_hectareas, ST_AsText(pa.poligono) AS poligono_wkt
        FROM parcela pa INNER JOIN productor pr ON pr.id_productor = pa.id_productor
        ORDER BY pa.id_parcela DESC
    """)

@app.post("/api/parcelas")
def post_parcela(d: ParcelaIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_parcela", (d.id_productor, d.codigo_catastral, d.ubigeo, d.sector_agricola, d.area_hectareas, d.poligono_wkt))
        conn.commit()
        return {"mensaje": "Parcela registrada correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/cultivos")
def get_cultivos():
    return fetch_all("SELECT * FROM cultivo ORDER BY id_cultivo")

@app.post("/api/cultivos")
def post_cultivo(d: CultivoIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_cultivo", (d.nombre_comun, d.variedad))
        conn.commit()
        return {"mensaje": "Cultivo registrado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/lotes")
def get_lotes():
    return fetch_all("""
        SELECT l.*, pa.codigo_catastral, c.nombre_comun AS cultivo, c.variedad
        FROM lote_agricola l
        INNER JOIN parcela pa ON pa.id_parcela = l.id_parcela
        INNER JOIN cultivo c ON c.id_cultivo = l.id_cultivo
        ORDER BY l.id_lote DESC
    """)

@app.post("/api/lotes")
def post_lote(d: LoteIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_lote", (d.id_parcela, d.id_cultivo, d.codigo_lote, d.fecha_siembra, d.fecha_poda, d.edad_plantas_anios, d.rendimiento_estimado_tn))
        conn.commit()
        return {"mensaje": "Lote agrícola registrado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

# MÓDULO 2: INSPECCIÓN FITOSANITARIA
@app.get("/api/fitosanitarios")
def get_fitosanitarios():
    return fetch_all("SELECT * FROM producto_fitosanitario ORDER BY id_fitosanitario")

@app.get("/api/inspectores")
def get_inspectores():
    return fetch_all("SELECT * FROM inspector ORDER BY id_inspector")

@app.get("/api/aplicaciones")
def get_aplicaciones():
    return fetch_all("""
        SELECT a.*, l.codigo_lote, f.nombre_comercial, f.periodo_carencia_dias
        FROM aplicacion_fitosanitaria a
        INNER JOIN lote_agricola l ON l.id_lote = a.id_lote
        INNER JOIN producto_fitosanitario f ON f.id_fitosanitario = a.id_fitosanitario
        ORDER BY a.id_aplicacion DESC
    """)

@app.post("/api/aplicaciones")
def post_aplicacion(d: AplicacionFitoIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO aplicacion_fitosanitaria (id_lote, id_fitosanitario, fecha_aplicacion, fecha_liberacion)
            VALUES (%s, %s, %s, %s)
        """, (d.id_lote, d.id_fitosanitario, d.fecha_aplicacion, d.fecha_aplicacion))
        conn.commit()
        return {"mensaje": "Aplicación registrada. Fecha de liberación calculada automáticamente por trigger."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/actas")
def get_actas():
    return fetch_all("""
        SELECT a.*, l.codigo_lote, CONCAT(i.nombres, ' ', i.apellidos) AS inspector
        FROM acta_inspeccion_precosecha a
        INNER JOIN lote_agricola l ON l.id_lote = a.id_lote
        INNER JOIN inspector i ON i.id_inspector = a.id_inspector
        ORDER BY a.id_acta DESC
    """)

@app.post("/api/actas")
def post_acta(d: ActaIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO acta_inspeccion_precosecha (id_lote, id_inspector, fecha_inspeccion, fecha_cosecha_planificada, resultado)
            VALUES (%s, %s, %s, %s, %s)
        """, (d.id_lote, d.id_inspector, d.fecha_inspeccion, d.fecha_cosecha_planificada, d.resultado))
        conn.commit()
        return {"mensaje": f"Acta registrada con resultado: {d.resultado}."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()


# MÓDULO 3: ACOPIO, PESAJE Y CALIDAD
@app.get("/api/plantas")
def get_plantas():
    return fetch_all("SELECT * FROM planta_acopio ORDER BY id_planta")

@app.get("/api/tarifas")
def get_tarifas():
    return fetch_all("""
        SELECT ta.*, c.nombre_comun, c.variedad
        FROM tarifario_acopio ta INNER JOIN cultivo c ON c.id_cultivo = ta.id_cultivo
        ORDER BY ta.id_tarifa
    """)

@app.get("/api/tickets")
def get_tickets():
    return fetch_all("""
        SELECT t.*, l.codigo_lote, p.nombre_planta,
               e.porcentaje_descarte, e.causa_descarte, e.peso_descarte, e.peso_neto_pagable
        FROM ticket_acopio t
        INNER JOIN lote_agricola l ON l.id_lote = t.id_lote
        INNER JOIN planta_acopio p ON p.id_planta = t.id_planta
        LEFT JOIN evaluacion_calidad_descarte e ON e.id_ticket = t.id_ticket
        ORDER BY t.id_ticket DESC
    """)

@app.post("/api/tickets")
def post_ticket(d: TicketIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_ticket_acopio", (d.id_lote, d.id_planta, d.id_acta, d.id_tarifa, d.peso_bruto, d.tara))
        conn.commit()
        return {"mensaje": "Ticket de acopio registrado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.post("/api/evaluaciones")
def post_evaluacion(d: EvaluacionIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_registrar_evaluacion_calidad", (d.id_ticket, d.porcentaje_descarte, d.causa_descarte, d.observaciones))
        conn.commit()
        return {"mensaje": "Evaluación registrada y peso neto pagable calculado."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

# MÓDULO 4: EMPAQUE, EMBARQUE Y TRAZABILIDAD
@app.get("/api/pallets")
def get_pallets():
    return fetch_all("""
        SELECT p.*, pl.nombre_planta
        FROM pallet p INNER JOIN planta_acopio pl ON pl.id_planta = p.id_planta
        ORDER BY p.id_pallet DESC
    """)

@app.post("/api/pallets")
def post_pallet(d: PalletIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_crear_pallet", (d.id_planta, d.tipo_codigo, 0))
        conn.commit()
        return {"mensaje": "Pallet generado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.post("/api/pallets/asignar-ticket")
def post_pallet_ticket(d: PalletTicketIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_agregar_ticket_a_pallet", (d.id_pallet, d.id_ticket, d.peso_kg, d.cajas))
        conn.commit()
        return {"mensaje": "Ticket asignado al pallet correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/contenedores")
def get_contenedores():
    return fetch_all("SELECT * FROM contenedor_maritimo ORDER BY id_contenedor DESC")

@app.post("/api/contenedores")
def post_contenedor(d: ContenedorIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_crear_contenedor", (d.codigo_contenedor, d.puerto_salida, d.naviera, d.temperatura_c, d.puerto_destino, 0))
        conn.commit()
        return {"mensaje": "Contenedor registrado correctamente."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.post("/api/contenedores/asignar-pallet")
def post_contenedor_pallet(d: ContenedorPalletIn):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.callproc("sp_asignar_pallet_contenedor", (d.id_contenedor, d.id_pallet))
        conn.commit()
        return {"mensaje": "Pallet consolidado en el contenedor."}
    except Error as e:
        conn.rollback(); handle_db_error(e)
    finally:
        conn.close()

@app.get("/api/trazabilidad")
def get_trazabilidad(tipo: str, codigo: str):
    conn = get_conn()
    try:
        cur = conn.cursor(dictionary=True)
        proc = "sp_trazabilidad_contenedor" if tipo == "contenedor" else "sp_trazabilidad_pallet"
        cur.callproc(proc, (codigo,))
        data = []
        for r in cur.stored_results():
            data.extend(r.fetchall())
        return data
    except Error as e:
        handle_db_error(e)
    finally:
        conn.close()
