# Sistema de Trazabilidad Agroexportadora - Grupo 07

Proyecto del curso de **Base de Datos** (UNMSM - FISI).

**Docente:** Jorge Luis Chavez Soto  
**Empresa cliente:** Exportaciones Peruanas Jorgelu SAC  
**Consultora:** Peru Digital Databases Solutions SAC  

## Integrantes

* Alejos Yarasca, Diego Jesus
* Gomez Levano, Enrique Guillermo
* Guevara Capulian, Julio Ricardo
* Ramos Calle, Luis Santiago
* Saravia Salazar, Gonzalo Augusto

## Sobre la aplicación

Esta aplicación web implementa el sistema de trazabilidad agroexportadora y auditoría de acopio para **Exportaciones Peruanas Jorgelu SAC**, conectada directamente a la base de datos relacional en MySQL (`bd_trazabilidad_jorgelu`). Permite seguir el recorrido de la fruta desde el registro del pequeño productor y su parcela hasta la consolidación en contenedores marítimos, aplicando las reglas de negocio directamente desde la base de datos mediante procedimientos almacenados, triggers y vistas.

La interfaz está organizada en 4 módulos:

1. **Productores y Parcelas:** Registro de cooperativas, productores (con validación de DNI/RUC y tipo de asociación), parcelas con polígonos geoespaciales (WKT) y lotes agrícolas.
2. **Inspección Fitosanitaria:** Registro de aplicaciones de plaguicidas con cálculo automático de la fecha de liberación por periodo de carencia (trigger) y emisión de actas pre-cosecha que bloquean la habilitación del lote si hay certificaciones vencidas o carencia química vigente.
3. **Acopio y Calidad:** Registro de tickets de recepción en planta (peso bruto y tara) y evaluación de calidad con cálculo automático del peso de descarte y el peso neto pagable.
4. **Empaque y Trazabilidad:** Generación de pallets con códigos únicos (GS1-128 / QR), asignación de tickets aptos para exportación, consolidación en contenedores reefer y buscador de trazabilidad inversa (desde el contenedor o pallet hasta el productor y la parcela de origen).

## Estructura y ubicación de archivos

* `bd_trazabilidad_jorgelu.sql`: Creación del esquema `bd_trazabilidad_jorgelu` y sus 19 tablas (con llaves foráneas, restricciones `CHECK` e índices espaciales).
* `objetos_programacion.sql`: Roles, usuarios, procedimientos almacenados (`sp_*`), triggers de validación y la vista `vw_trazabilidad_inversa`.
* `datos_prueba.sql`: Carga inicial de datos de prueba para los 4 módulos del sistema.
* `app.py`: Servidor backend en Python (FastAPI) que expone los endpoints `/api/*` y conecta la interfaz web con MySQL.
* `requirements.txt`: Dependencias de Python necesarias para ejecutar el servidor.
* `.env.example`: Plantilla con las variables de conexión a MySQL.
* `static/`: Archivos de la interfaz web.
  * `static/index.html`: Estructura principal con las 4 pestañas del sistema.
  * `static/modulos_1_2.js`: Lógica de los módulos 1 y 2.
  * `static/modulos_3_4.js`: Lógica de los módulos 3, 4 y buscador de trazabilidad inversa.
  * `static/style.css`: Estilos de la aplicación.

## Requisitos previos

* MySQL Server 8.0 o superior
* Python 3.10 o superior

## Instalación y ejecución

### 1. Base de datos

Ejecutar los scripts SQL en MySQL Workbench en el siguiente orden:

1. `bd_trazabilidad_jorgelu.sql`
2. `objetos_programacion.sql`
3. `datos_prueba.sql`

### 2. Configuración local

Crear una copia de `.env.example` llamada `.env` en la raíz del proyecto y colocar las credenciales locales de MySQL:

```env
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=tu_contrasena
DB_NAME=bd_trazabilidad_jorgelu
```

### 3. Levantar la aplicación

Desde la terminal, en la carpeta raíz del proyecto:

```bash
pip install -r requirements.txt
uvicorn app:app --reload
```

Abrir en el navegador: `http://127.0.0.1:8000/`

## Notas de prueba rápida

Con los datos de `datos_prueba.sql` cargados, en la pestaña **4. Empaque y Trazabilidad** se puede consultar el código de contenedor `MSKU1234567` o `MSCU7654321` para verificar la trazabilidad inversa completa desde el embarque hasta el productor y la parcela de origen.