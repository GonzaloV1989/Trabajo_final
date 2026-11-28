-- Base de datos: consumo de medicamentos en recien nacidos (SIS)
-- Motor: SQLite

PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS vista_consumo_detalle;
DROP TABLE IF EXISTS consumo_medicamentos;
DROP TABLE IF EXISTS diagnosticos_atencion;
DROP TABLE IF EXISTS medicamentos;
DROP TABLE IF EXISTS diagnosticos;

-- tabla diagnosticos
CREATE TABLE diagnosticos (
    coddia TEXT PRIMARY KEY,
    nombre TEXT NOT NULL
);

-- tabla medicamentos
CREATE TABLE medicamentos (
    cod_medicamento TEXT PRIMARY KEY,
    nombre TEXT NOT NULL,
    presentacion TEXT,
    concentracion TEXT,
    forma_farmaceutica TEXT
);

-- tabla diagnosticos_atencion
CREATE TABLE diagnosticos_atencion (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    fecha_corte TEXT NOT NULL,
    id_registro_rel TEXT NOT NULL,
    coddia TEXT NOT NULL,
    tipo_diagnostico TEXT NOT NULL,
    FOREIGN KEY (coddia) REFERENCES diagnosticos (coddia)
);

-- tabla consumo_medicamentos
CREATE TABLE consumo_medicamentos (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    fecha_corte TEXT NOT NULL,
    id_registro_rel TEXT NOT NULL,
    coddia TEXT NOT NULL,
    cod_medicamento TEXT NOT NULL,
    cantidad_entregada REAL NOT NULL CHECK (cantidad_entregada > 0),
    valor_neto REAL NOT NULL CHECK (valor_neto >= 0),
    FOREIGN KEY (coddia) REFERENCES diagnosticos (coddia),
    FOREIGN KEY (cod_medicamento) REFERENCES medicamentos (cod_medicamento)
);


CREATE INDEX idx_diag_atencion_registro ON diagnosticos_atencion (id_registro_rel);
CREATE INDEX idx_consumo_registro ON consumo_medicamentos (id_registro_rel);

-- vista con los nombres en vez de los codigos
CREATE VIEW vista_consumo_detalle AS
SELECT c.id_registro_rel,
       c.coddia,
       d.nombre AS diagnostico,
       c.cod_medicamento,
       m.nombre AS medicamento,
       c.cantidad_entregada,
       c.valor_neto
FROM consumo_medicamentos c
JOIN diagnosticos d ON c.coddia = d.coddia
JOIN medicamentos m ON c.cod_medicamento = m.cod_medicamento;