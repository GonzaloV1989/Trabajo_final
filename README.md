# Trabajo final - Herramientas para Inteligencia Artificial

Análisis del costo en medicamentos de los recién nacidos asegurados al Seguro Integral de Salud (SIS) del Perú, 2022-2024, y un modelo de Random Forest para estimarlo.

El informe completo está en la **[Wiki](../../wiki)**.

## Datos

- Fuente: Seguro Integral de Salud, Plataforma Nacional de Datos Abiertos ([enlace](https://www.datosabiertos.gob.pe/dataset/consumo-de-medicamentos-en-reci%C3%A9n-nacidos-asegurados-al-seguro-integral-de-salud)). Licencia ODC-BY.
- Dataset en Kaggle (ZIP original y base de datos SQLite): [gonzalovillanuevas/medicamentos-en-recien-nacidos-sis-per](https://www.kaggle.com/datasets/gonzalovillanuevas/medicamentos-en-recien-nacidos-sis-per)

## Estructura

```
├── 01_generar_base_datos.ipynb      # crea la BD, genera los INSERT, CRUD y consultas
├── 02_analisis_costo_neonatos.ipynb # carga CSV + BD, limpieza, visualizaciones y modelo
├── requirements.txt
├── data/
│   ├── raw/      # dataset inicial: prestaciones, diagnosticos, medicamentos, catalogos
│   └── final/    # dataset_final.csv (una fila por atención)
├── database/
│   ├── 01_crear_tablas.sql
│   ├── 02_insertar_catalogos.sql
│   ├── 03_insertar_diagnosticos.sql
│   ├── 04_insertar_consumo_2022.sql   # el consumo va partido por año
│   ├── 04_insertar_consumo_2023.sql   # por el límite de 100 MB de GitHub
│   ├── 04_insertar_consumo_2024.sql
│   └── 05_consultas.sql               # CRUD de las 4 tablas y consultas
└── visualizaciones/  # PNG (Matplotlib), HTML (Bokeh y PyGWalker)
```

El archivo `sis_neonatos.db` no está en el repo porque pesa casi 90 MB. Se genera ejecutando el notebook 01, o se descarga de Kaggle (el notebook 02 lo descarga con `kagglehub`).

## Cómo ejecutarlo

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
jupyter lab
```

Después se ejecutan en orden `01_generar_base_datos.ipynb` y `02_analisis_costo_neonatos.ipynb`.

## Librerías

pandas, NumPy, sqlite3, Matplotlib, Bokeh, PyGWalker, scikit-learn y kagglehub.
