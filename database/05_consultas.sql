-- =====================================================
-- Consultas y CRUD de la BD del SIS
-- Cada sentencia termina en punto y coma
-- =====================================================

-- ---------- CRUD: diagnosticos (catalogo CIE-10) ----------

-- C diagnosticos: agregar un diagnostico de prueba
INSERT INTO diagnosticos (coddia, nombre) VALUES ('ZZ01', 'DIAGNOSTICO DE PRUEBA');

-- R diagnosticos: buscar el diagnostico de prueba
SELECT * FROM diagnosticos WHERE coddia = 'ZZ01';

-- U diagnosticos: cambiar el nombre
UPDATE diagnosticos SET nombre = 'DIAGNOSTICO DE PRUEBA EDITADO' WHERE coddia = 'ZZ01';

-- R diagnosticos: ver el cambio
SELECT * FROM diagnosticos WHERE coddia = 'ZZ01';

-- ---------- CRUD: medicamentos (catalogo) ----------

-- C medicamentos: agregar un medicamento de prueba
INSERT INTO medicamentos (cod_medicamento, nombre, presentacion, concentracion, forma_farmaceutica)
VALUES ('PRUEBA01', 'MEDICAMENTO DE PRUEBA', 'AMPOLLA', '10 mg', 'INYECTABLE');

-- R medicamentos: buscar el medicamento de prueba
SELECT * FROM medicamentos WHERE cod_medicamento = 'PRUEBA01';

-- U medicamentos: cambiar la concentracion
UPDATE medicamentos SET concentracion = '20 mg' WHERE cod_medicamento = 'PRUEBA01';

-- R medicamentos: ver el cambio
SELECT * FROM medicamentos WHERE cod_medicamento = 'PRUEBA01';

-- ---------- CRUD: diagnosticos_atencion ----------

-- C diagnosticos_atencion: agregar un diagnostico a una atencion de prueba
INSERT INTO diagnosticos_atencion (fecha_corte, id_registro_rel, coddia, tipo_diagnostico)
VALUES ('20250918', 'PRUEBA001', 'ZZ01', 'DEFINITIVO');

-- R diagnosticos_atencion: buscar la atencion de prueba
SELECT * FROM diagnosticos_atencion WHERE id_registro_rel = 'PRUEBA001';

-- U diagnosticos_atencion: cambiar el tipo de diagnostico
UPDATE diagnosticos_atencion SET tipo_diagnostico = 'REPETIDO' WHERE id_registro_rel = 'PRUEBA001';

-- R diagnosticos_atencion: ver el cambio
SELECT * FROM diagnosticos_atencion WHERE id_registro_rel = 'PRUEBA001';

-- ---------- CRUD: consumo_medicamentos ----------

-- C consumo_medicamentos: agregar un consumo a la atencion de prueba
INSERT INTO consumo_medicamentos (fecha_corte, id_registro_rel, coddia, cod_medicamento, cantidad_entregada, valor_neto)
VALUES ('20250918', 'PRUEBA001', 'ZZ01', 'PRUEBA01', 2, 15.50);

-- R consumo_medicamentos: buscar el consumo de prueba
SELECT * FROM consumo_medicamentos WHERE id_registro_rel = 'PRUEBA001';

-- U consumo_medicamentos: cambiar la cantidad y el valor
UPDATE consumo_medicamentos SET cantidad_entregada = 3, valor_neto = 23.25 WHERE id_registro_rel = 'PRUEBA001';

-- R consumo_medicamentos: ver el cambio
SELECT * FROM consumo_medicamentos WHERE id_registro_rel = 'PRUEBA001';

-- ---------- D: borrar los datos de prueba ----------
-- primero las tablas hijas y luego los catalogos, por las llaves foraneas

-- D consumo_medicamentos
DELETE FROM consumo_medicamentos WHERE id_registro_rel = 'PRUEBA001';

-- D diagnosticos_atencion
DELETE FROM diagnosticos_atencion WHERE id_registro_rel = 'PRUEBA001';

-- D medicamentos
DELETE FROM medicamentos WHERE cod_medicamento = 'PRUEBA01';

-- D diagnosticos
DELETE FROM diagnosticos WHERE coddia = 'ZZ01';

-- R: comprobar que ya no queda nada de prueba (todo debe salir 0)
SELECT (SELECT COUNT(*) FROM diagnosticos WHERE coddia = 'ZZ01') AS diagnosticos,
       (SELECT COUNT(*) FROM medicamentos WHERE cod_medicamento = 'PRUEBA01') AS medicamentos,
       (SELECT COUNT(*) FROM diagnosticos_atencion WHERE id_registro_rel = 'PRUEBA001') AS diag_atencion,
       (SELECT COUNT(*) FROM consumo_medicamentos WHERE id_registro_rel = 'PRUEBA001') AS consumo;

-- =====================================================
-- Consultas sobre todas las entidades
-- =====================================================

-- 1. Top 10 medicamentos con mas gasto (consumo + medicamentos)
SELECT m.cod_medicamento, m.nombre, m.forma_farmaceutica,
       COUNT(*) AS veces_entregado,
       ROUND(SUM(c.valor_neto), 2) AS gasto_total
FROM consumo_medicamentos c
JOIN medicamentos m ON c.cod_medicamento = m.cod_medicamento
GROUP BY m.cod_medicamento, m.nombre, m.forma_farmaceutica
ORDER BY gasto_total DESC
LIMIT 10;

-- 2. Top 10 diagnosticos mas frecuentes sin Z37 y Z38 (nacido vivo)
SELECT d.coddia, d.nombre, COUNT(*) AS atenciones
FROM diagnosticos_atencion da
JOIN diagnosticos d ON da.coddia = d.coddia
WHERE d.coddia NOT LIKE 'Z37%' AND d.coddia NOT LIKE 'Z38%'
GROUP BY d.coddia, d.nombre
ORDER BY atenciones DESC
LIMIT 10;

-- 3. Top 10 diagnosticos con mas gasto en medicamentos (consumo + diagnosticos)
SELECT d.coddia, d.nombre, ROUND(SUM(c.valor_neto), 2) AS gasto_total
FROM consumo_medicamentos c
JOIN diagnosticos d ON c.coddia = d.coddia
GROUP BY d.coddia, d.nombre
ORDER BY gasto_total DESC
LIMIT 10;

-- 4. Las 10 atenciones con mas gasto en medicamentos
SELECT id_registro_rel, COUNT(*) AS items, ROUND(SUM(valor_neto), 2) AS costo
FROM consumo_medicamentos
GROUP BY id_registro_rel
ORDER BY costo DESC
LIMIT 10;

-- 5. Buscar medicamentos por nombre
SELECT * FROM medicamentos WHERE nombre LIKE '%AMPICILINA%';

-- 6. Medicamentos usados para la sepsis del recien nacido (P369) usando la vista
SELECT medicamento, COUNT(*) AS veces, ROUND(SUM(valor_neto), 2) AS gasto
FROM vista_consumo_detalle
WHERE coddia = 'P369'
GROUP BY medicamento
ORDER BY gasto DESC
LIMIT 10;

-- 7. Diagnosticos de la atencion mas costosa (subconsulta)
SELECT da.id_registro_rel, d.coddia, d.nombre, da.tipo_diagnostico
FROM diagnosticos_atencion da
JOIN diagnosticos d ON da.coddia = d.coddia
WHERE da.id_registro_rel = (SELECT id_registro_rel
                            FROM consumo_medicamentos
                            GROUP BY id_registro_rel
                            ORDER BY SUM(valor_neto) DESC
                            LIMIT 1);
