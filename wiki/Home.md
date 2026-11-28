# Consumo de medicamentos en recién nacidos asegurados al SIS (2022–2024)

Repositorio: [GonzaloV1989/Trabajo_final](https://github.com/GonzaloV1989/Trabajo_final) · Dataset en Kaggle: [gonzalovillanuevas/medicamentos-en-recien-nacidos-sis-per](https://www.kaggle.com/datasets/gonzalovillanuevas/medicamentos-en-recien-nacidos-sis-per)

## 1. Introducción

En el Perú, el SIS cubre la atención de recién nacidos de 0 a 28 días, y al revisar los datos se nota rápidamente que el gasto en medicamentos no es parejo: la mayoría de atenciones salen baratas o en cero, pero un grupo muy concentrado dispara los montos, sobre todo en UCI, cirugía o cuando el bebé pasa varios días internado.

La idea de este trabajo es revisar cómo se comporta el costo en medicamentos por atención entre 2022 y 2024 a nivel nacional (290 469 atenciones) y armar un modelo de IA para estimarlo. Más allá de cumplir con el curso, esto sirve para tener una mejor idea del presupuesto del SIS, ubicar atenciones con gastos raros en auditorías y aplicar lo que aprendí más adelante en DigiPaciente, en la parte de pediatría.

## 2. Marco teórico de las tecnologías y librerías usadas

- **Python:** lenguaje principal del proyecto, usado para leer los archivos originales, generar los scripts SQL desde los datos y ejecutar el análisis y el modelo.
- **Jupyter Lab:** entorno interactivo donde se ejecutaron y documentaron los dos notebooks del trabajo. Los notebooks usan rutas relativas, así que también se pueden abrir en Google Colab.
- **venv:** herramienta para crear entornos virtuales aislados en Python sin depender de Anaconda. Las librerías instaladas quedan registradas en `requirements.txt`.
- **pandas:** librería de manipulación de datos tabulares, usada para cargar los CSV y el Excel, limpiar campos, cruzar tablas, hacer consultas con `groupby` y `pivot_table` y armar el dataset final.
- **NumPy:** librería de cálculo numérico, empleada junto con pandas para manejar valores faltantes y transformar el costo con `log1p`/`expm1`.
- **SQLite y SQL:** motor de base de datos ligero y lenguaje de consultas, usados para modelar las entidades (DDL, llaves primarias y foráneas, restricciones `CHECK`, índices y una vista), ejecutar operaciones CRUD y hacer consultas con `JOIN`, `GROUP BY` y subconsultas.
- **sqlite3:** módulo estándar de Python que conecta con la base SQLite. Los resultados se leen directamente en pandas con `pd.read_sql`.
- **Matplotlib:** librería de gráficos estáticos, usada para las atenciones y el gasto por año, el top de diagnósticos y de medicamentos, el costo según el peso al nacer y los gráficos del modelo.
- **Bokeh:** librería de gráficos interactivos en HTML, empleada para explorar el costo por departamento con información emergente (tooltip).
- **PyGWalker:** librería de exploración visual interactiva dentro del notebook, usada sobre una muestra de 5 000 atenciones. Los gráficos armados se guardan en un JSON.
- **scikit-learn y Random Forest (regresión):** librería de machine learning. Con `RandomForestRegressor` se estima `log1p(costo)` a partir de variables del paciente, del establecimiento y del servicio, y se comparan dos modelos, con y sin días de hospitalización.
- **Kaggle y kagglehub:** plataforma que aloja el ZIP original y la base de datos SQLite (`sis_neonatos.db`, ~87 MB, que no se sube al repositorio). El notebook 02 descarga la base con `kagglehub`.
- **Git y GitHub:** control de versiones y plataforma colaborativa, usados para el código, los scripts SQL, los datos y los notebooks, y para publicar este informe en la wiki.

## 3. Descripción del dataset usado

Estos datos salen del Seguro Integral de Salud (SIS) en la Plataforma Nacional de Datos Abiertos del Perú, con licencia ODC-BY y fecha de corte 18/09/2025. Agrupan las atenciones de recién nacidos (0 a 28 días) en todo el país entre 2022 y 2024.

### Archivos y volumen de registros

| Archivo | Filas | Notas |
|---|---:|---|
| Prestaciones | 290 469 | Una fila por atención; es el dataset 1 (CSV) |
| Diagnósticos | 374 083 | Diagnósticos de cada atención (`CODDIA`, CIE-10) |
| Medicamentos | 931 765 | Medicamentos entregados y su `VALOR_NETO` en soles |
| Catálogo CIE-10 | 13 360 | Códigos y nombres de diagnósticos |
| Catálogo de medicamentos | 11 543 | Código, nombre, presentación, concentración y forma farmacéutica |

### Columnas principales y relaciones

- **Prestaciones:** `ID_REGISTRO_REL`, `CODIGO_ANONIMIZADO`, `DEPARTAMENTO`, `PROVINCIA`, `DISTRITO`, `UBIGEO`, `NIVEL_EESS`, `CODIGO_SERV_PRESTACIONAL`, `SERVICIO_PRESTACIONAL`, `DIAS_HOSP`, `EDAD_DIAS`, `FECHA_ATENCION`, `SEXO`, `PESO`, `ATE_CAPITA`, `FECHA_CORTE`.
- **Diagnósticos:** `FECHA_CORTE`, `ID_REGISTRO_REL`, `CODDIA`, `TIPO_DIAGNOSTICO`.
- **Medicamentos:** `FECHA_CORTE`, `ID_REGISTRO_REL`, `CODDIA`, `COD_MEDICAMENTO`, `CANTIDAD_ENTREGADA`, `VALOR_NETO`.
- **Catálogo CIE-10:** `CODDIA`, `C10_NOMBRE`.
- **Catálogo de medicamentos:** `COD_MEDICAMENTOS`, `NOMBRE_MEDICAMENTO`, `PRESENTACIÓN`, `CONCENTRACIÓN`, `FORMA FARMACEUTICA`.

```text
Prestaciones (ID_REGISTRO_REL)
 ├── 1:N ──> Diagnósticos (ID_REGISTRO_REL, CODDIA) ──> Catálogo CIE-10 (CODDIA)
 └── 1:N ──> Medicamentos (ID_REGISTRO_REL, CODDIA, COD_MEDICAMENTO)
                 ├──> Catálogo CIE-10 (CODDIA)
                 └──> Catálogo de medicamentos (COD_MEDICAMENTOS)
```

### Datasets del proyecto

**Dataset 1 (CSV):** la tabla de Prestaciones, con una fila por atención (290 469 atenciones).

**Dataset 2 (base de datos SQLite):** 4 tablas, 2 índices y 1 vista.

| Objeto | Tipo | Columnas | Llaves y notas |
|---|---|---|---|
| `diagnosticos` | Tabla (catálogo) | `coddia`, `nombre` | PK `coddia` |
| `medicamentos` | Tabla (catálogo) | `cod_medicamento`, `nombre`, `presentacion`, `concentracion`, `forma_farmaceutica` | PK `cod_medicamento` |
| `diagnosticos_atencion` | Tabla | `id`, `fecha_corte`, `id_registro_rel`, `coddia`, `tipo_diagnostico` | PK `id` (autoincremental); FK `coddia` → `diagnosticos` |
| `consumo_medicamentos` | Tabla | `id`, `fecha_corte`, `id_registro_rel`, `coddia`, `cod_medicamento`, `cantidad_entregada`, `valor_neto` | PK `id`; FK `coddia` → `diagnosticos`, FK `cod_medicamento` → `medicamentos`; `CHECK` cantidad > 0 y valor ≥ 0 |
| `idx_diag_atencion_registro`, `idx_consumo_registro` | Índices | `id_registro_rel` | Aceleran los cruces por atención |
| `vista_consumo_detalle` | Vista | consumo + nombres del diagnóstico y del medicamento | Consultas de lectura sin repetir los `JOIN` |

**Dataset final** (`data/final/dataset_final.csv`): una fila por atención. Tiene 290 466 filas y 21 columnas y pesa 50,6 MB.
Columnas: `ID_REGISTRO_REL`, `DEPARTAMENTO`, `PROVINCIA`, `DISTRITO`, `UBIGEO`, `NIVEL_EESS`, `CODIGO_SERV_PRESTACIONAL`, `DIAS_HOSP`, `EDAD_DIAS`, `FECHA_ATENCION`, `SEXO`, `PESO`, `ATE_CAPITA`, `ANIO`, `SERVICIO`, `N_MEDICAMENTOS`, `COSTO`, `N_DIAGNOSTICOS`, `DX_PRINCIPAL`, `DX_NOMBRE`, `LOG_COSTO`.

## 4. Descripción de los pasos realizados en el proyecto

1. Se preparó el entorno: repositorio en GitHub, entorno virtual `venv` y `requirements.txt`.
2. Se definió el esquema de la base de datos en `01_crear_tablas.sql`, con llaves primarias y foráneas, restricciones `CHECK`, índices y una vista.
3. Se generaron los scripts `INSERT` con pandas desde los archivos originales. El consumo se partió por año (2022, 2023 y 2024) por el límite de 100 MB por archivo de GitHub, y cada script se carga dentro de una transacción (`BEGIN`/`COMMIT`).
4. En `05_consultas.sql` se escribieron y probaron las operaciones CRUD de las 4 entidades y 7 consultas: top de medicamentos por gasto, top de diagnósticos, gasto por diagnóstico, atenciones más costosas, búsqueda por nombre, consulta sobre la vista y subconsulta.
5. Se publicó en Kaggle el ZIP original y la base `sis_neonatos.db`. En el notebook 02, la base se descarga con `kagglehub`.
6. Se limpiaron los datos con estas reglas:
   - `DIAS_HOSP`: los 27 050 nulos corresponden exactamente a las atenciones de emergencia (24 655 + 2 395), que no se hospitalizan, y se rellenaron con 0.
   - `NIVEL_EESS`: se eliminaron 3 filas con nivel "0", que no existe.
   - `PESO`: se dejaron vacíos los valores imposibles, 102 por debajo de 0,4 kg y 516 por encima de 6 kg.
   - `ATE_CAPITA`: las 22 175 atenciones por cápita tienen siempre costo 0, porque el SIS las paga con un monto fijo por afiliado. Se quedan en el dataset final, pero **se excluyen del análisis de costo y del modelo** (quedan 268 291 atenciones).
   - `CANTIDAD_ENTREGADA`: el máximo de 1 252 800 es oxígeno medicinal medido en litros; se conservó porque es válido.
   - Se agregó `SERVICIO`, un nombre corto del servicio sacado de `CODIGO_SERV_PRESTACIONAL`.
7. Se unió el CSV con la BD por `ID_REGISTRO_REL`: el costo por atención (suma de `VALOR_NETO`), el número de medicamentos y de diagnósticos, y el diagnóstico principal. Este se definió como el diagnóstico con mayor gasto en medicamentos dentro de la atención; si hay empate, se prefiere uno que no sea Z37/Z38 (nacido vivo).
8. Se exportó el dataset final, sin las columnas que no se usan (`FECHA_CORTE`, `CODIGO_ANONIMIZADO`, `SERVICIO_PRESTACIONAL`).
9. Se hicieron consultas con pandas (`groupby` y `pivot_table`) por año, servicio, departamento, diagnóstico, nivel y sexo.
10. Se entrenaron dos modelos `RandomForestRegressor` (100 árboles) sobre `log1p(costo)`, con 80 % de los datos para entrenar y 20 % para probar. Variables: peso, edad en días, sexo, nivel del establecimiento, servicio, departamento, diagnóstico principal (los 20 más frecuentes y "OTROS") y, solo en el segundo modelo, los días de hospitalización. Se compararon contra un modelo base que predice siempre la mediana.

| Modelo | R² (escala log) | MAE (S/) |
|---|---:|---:|
| Mediana (base) | −0,075 | 98,17 |
| Random Forest sin días | 0,596 | 78,05 |
| Random Forest con días | 0,610 | 76,96 |

Ejemplos de la función `estimar_costo()`, con el modelo con días:

| Perfil | Costo estimado |
|---|---:|
| Recién nacido sano a término (3,3 kg), 1 día, Lima | S/ 2,54 |
| Sepsis (P369), 3,0 kg, 7 días, Arequipa | S/ 32,71 |
| Prematuro (1,2 kg) con dificultad respiratoria (P220) en UCI, 20 días, Lima | S/ 3 488,69 |

### 4.1 Breve descripción de las visualizaciones generadas

**Matplotlib 1: atenciones y gasto en medicamentos por año**

![Atenciones y gasto por año](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/01_atenciones_gasto_anio.png)

Las barras muestran las atenciones de cada año (eje izquierdo) y la línea el gasto total en medicamentos (eje derecho). Las atenciones pasan de 91 072 en 2022 a 101 923 en 2024 (+11,9 %), pero el gasto sube de S/ 8,03 M a S/ 9,82 M (+22,3 %), casi el doble. O sea, cada atención sale más cara: el costo promedio pasa de S/ 88 a S/ 96.

**Matplotlib 2: top 10 diagnósticos (sin Z37/Z38)**

![Top 10 diagnósticos](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/02_top10_diagnosticos.png)

Sale de cruzar `diagnosticos_atencion` con `diagnosticos` en la BD y deja fuera Z37/Z38 para ver problemas reales. Destaca sepsis (P369) con 34 028 registros, bastante arriba de ictericia (P599) con 15 912, prematuridad (P073) con 14 906 e hipoglicemia (P704) con 12 393.

**Matplotlib 3: top 10 medicamentos por gasto**

![Top 10 medicamentos por gasto](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/03_top10_medicamentos_gasto.png)

Viene de consultar `consumo_medicamentos` y `medicamentos` y ordena los fármacos por monto total. El surfactante pulmonar encabeza el gasto con S/ 8,57 M, seguido por oxígeno medicinal (S/ 4,29 M) y nutrición parenteral (S/ 4,00 M), todos muy ligados a prematuros y casos de UCI.

**Matplotlib 4: costo según peso al nacer**

![Costo según peso al nacer](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/04_costo_por_peso.png)

Compara el costo en medicamentos agrupando a los bebés por peso al nacer. En muy bajo peso (<1,5 kg) la mediana es S/ 945 y el promedio S/ 1 622 (2 477 atenciones); en bajo peso (1,5–2,5 kg) baja a S/ 19,5 de mediana y S/ 292 de promedio; y en peso normal queda en S/ 3 de mediana y S/ 35 de promedio. En todos los grupos el promedio se dispara por unos pocos casos muy caros.

**Bokeh: costo promedio por departamento (interactivo)**

![Bokeh: costo promedio por departamento](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/05_bokeh_captura.png)

Permite pasar el cursor por cada región para ver atenciones, gasto total, promedio y mediana. Huánuco (S/ 376) y San Martín (S/ 239) tienen los promedios más altos por atención, mientras que Lima acumula el mayor gasto total (S/ 10,7 M), aunque su promedio por atención es de S/ 83.

**PyGWalker: explorador interactivo**

![PyGWalker: explorador interactivo](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/06_pygwalker_captura.png)

Es un tablero interactivo montado sobre una muestra de 5 000 atenciones donde se pueden arrastrar variables para armar cruces rápidos. Se dejaron guardados dos gráficos: el costo promedio por servicio, donde cirugía y UCI quedan muy por encima del resto, y el costo promedio por departamento.

**Modelo: importancia de variables**

![Importancia de variables](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/07_importancia_variables.png)

Muestra qué variables pesan más en las predicciones del Random Forest. Los días de hospitalización se llevan cerca del 50 % de la importancia, y detrás vienen el peso y el servicio (sobre todo patología no quirúrgica y UCI).

**Modelo: real vs estimado**

![Real vs estimado](https://raw.githubusercontent.com/GonzaloV1989/Trabajo_final/main/visualizaciones/08_real_vs_estimado.png)

Compara lo que predijo el modelo frente al valor real y en general los puntos siguen la diagonal. Se nota que le cuesta más en las atenciones con costo 0 (donde tiende a estimar por encima) y en las más caras (donde se queda corto).

## 5. Conclusiones

En los resultados se ve claramente que UCI y cirugía cuestan bastante más en medicamentos que internamiento sin cirugía o emergencia. Para 2024, la mediana llegó a S/ 197 en UCI y S/ 216 en cirugía, frente a S/ 6 en patología no quirúrgica, y tanto UCI como cirugía vienen subiendo su mediana cada año desde 2022. Por medicamento, el surfactante pulmonar es el que concentra más gasto (~S/ 8,6 millones), mientras que entre diagnósticos la dificultad respiratoria (P220) lidera el gasto y la sepsis (P369) es lo que más se repite.

Además, entre 2022 y 2024 las atenciones subieron 11,9 %, pero el gasto en medicamentos subió 22,3 %, así que cada atención es más cara (el costo promedio pasó de S/ 88 a S/ 96).

Con el Random Forest se logra explicar cerca del 60 % de la variación del costo en escala logarítmica, mucho mejor que predecir siempre la mediana. Incluir los días de hospitalización apenas mueve el R² de 0,596 a 0,610, así que el modelo sin días ya sirve bien para estimar al ingreso y el modelo con días queda más para auditar al cierre. Eso sí, el error medio en soles (~S/ 77) sigue viéndose alto frente a una mediana de S/ 3 porque unos pocos casos extremos pesan bastante.

Entre las limitaciones, el costo que se analiza es solo de medicamentos y no el costo total de la atención; además, los días de hospitalización solo se conocen al alta, lo que cambia el escenario entre estimar al ingreso y auditar al final, y el diagnóstico principal se sacó según el mayor gasto en medicamentos, algo que no siempre coincide con el diagnóstico clínico principal. Tampoco se incluyeron en el análisis de costo ni en el modelo las atenciones por cápita porque no registran costo directo.

Como trabajo futuro, vale la pena contrastar esto con más información clínica, afinar cómo se define el diagnóstico principal y llevar estas ideas y flujos a herramientas de apoyo en pediatría como DigiPaciente, además de usarlas para seguimiento presupuestal y auditoría.

## 6. Bibliografía

- Breiman, L. (2001). Random forests. *Machine Learning, 45*(1), 5–32. https://doi.org/10.1023/A:1010933404324
- Bokeh Development Team. (s.f.). *Bokeh* (Versión 3.10) [Software]. https://bokeh.org
- Harris, C. R., Millman, K. J., van der Walt, S. J., Gommers, R., Virtanen, P., Cournapeau, D., … Oliphant, T. E. (2020). Array programming with NumPy. *Nature, 585*, 357–362. https://doi.org/10.1038/s41586-020-2649-2
- Hunter, J. D. (2007). Matplotlib: A 2D graphics environment. *Computing in Science & Engineering, 9*(3), 90–95. https://doi.org/10.1109/MCSE.2007.55
- Kaggle. (s.f.). *Kaggle datasets*. https://www.kaggle.com/docs/datasets
- Kanaries. (s.f.). *PyGWalker* (Versión 0.5) [Software]. https://github.com/Kanaries/pygwalker
- Kluyver, T., Ragan-Kelley, B., Pérez, F., Granger, B., Bussonnier, M., Frederic, J., … Willing, C. (2016). Jupyter Notebooks – a publishing format for reproducible computational workflows. En F. Loizides y B. Schmidt (Eds.), *Positioning and Power in Academic Publishing* (pp. 87–90). IOS Press. https://doi.org/10.3233/978-1-61499-649-1-87
- McKinney, W. (2010). Data structures for statistical computing in Python. *Proceedings of the 9th Python in Science Conference*, 56–61. https://doi.org/10.25080/Majora-92bf1922-00a
- Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., … Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research, 12*, 2825–2830.
- Seguro Integral de Salud. (2025). *Consumo de medicamentos en recién nacidos asegurados al Seguro Integral de Salud* [Conjunto de datos]. Plataforma Nacional de Datos Abiertos. https://www.datosabiertos.gob.pe/dataset/consumo-de-medicamentos-en-reci%C3%A9n-nacidos-asegurados-al-seguro-integral-de-salud
- SQLite. (s.f.). *SQLite documentation*. https://www.sqlite.org/docs.html
