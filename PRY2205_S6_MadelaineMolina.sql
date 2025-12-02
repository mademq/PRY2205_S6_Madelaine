-- CASO 1: Profesionales con asesorías en banca y retail

SELECT
       id_profesional,
       nombre_completo,
       SUM(nro_asesorias_banca)  AS nro_asesorias_banca,
       TO_CHAR(SUM(total_banca), 'FM999G999G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') AS total_honorarios_banca,
       TO_CHAR(SUM(total_retail), 'FM999G999G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') AS total_honorarios_retail,
       ( SUM(nro_asesorias_banca)  + SUM(nro_asesorias_retail) ) AS total_asesorias,
       TO_CHAR(SUM(total_banca) + SUM(total_retail),'FM999G999G999G999','NLS_NUMERIC_CHARACTERS='',.''') AS total_honorarios
FROM (SELECT
      p.id_profesional,
      p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS nombre_completo,
      COUNT(*) AS nro_asesorias_banca,
      SUM(a.honorario) AS total_banca,
      0 AS nro_asesorias_retail,
      0 AS total_retail
 FROM profesional p
 JOIN asesoria a ON a.id_profesional = p.id_profesional
 JOIN empresa e ON e.cod_empresa = a.cod_empresa
 JOIN sector s ON s.cod_sector = e.cod_sector
 WHERE s.cod_sector = 3
 GROUP BY p.id_profesional, p.appaterno, p.apmaterno, p.nombre

UNION ALL

SELECT
    p.id_profesional,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS nombre_completo,
    0                                               AS nro_asesorias_banca,
    0                                               AS total_banca,
    COUNT(*)                                        AS nro_asesorias_retail,
    SUM(a.honorario)                                AS total_retail
 FROM profesional p
    JOIN asesoria a ON a.id_profesional = p.id_profesional
    JOIN empresa e ON e.cod_empresa = a.cod_empresa
    JOIN sector s ON s.cod_sector = e.cod_sector
    WHERE s.cod_sector = 4
    GROUP BY p.id_profesional, p.appaterno, p.apmaterno, p.nombre) x
    GROUP BY id_profesional, nombre_completo
    HAVING SUM(nro_asesorias_banca)  > 0
    AND SUM(nro_asesorias_retail) > 0
    ORDER BY id_profesional;


-- CASO 2: Carga de reporte para el mes de abril del año actual

CREATE TABLE REPORTE_MES (
    id_profesional NUMBER(10) NOT NULL,
    nombre_profesional VARCHAR2(80) NOT NULL,
    nombre_profesion VARCHAR2(50) NOT NULL,
    nombre_comuna VARCHAR2(50) NOT NULL,
    nro_asesorias NUMBER(5) NOT NULL,
    total_honorarios NUMBER(12) NOT NULL,
    promedio_honorarios NUMBER(12) NOT NULL,
    min_honorario NUMBER(12) NOT NULL,
    max_honorario NUMBER(12) NOT NULL
);

INSERT INTO REPORTE_MES (
    id_profesional,
    nombre_profesional,
    nombre_profesion,
    nombre_comuna,
    nro_asesorias,
    total_honorarios,
    promedio_honorarios,
    min_honorario,
    max_honorario
)
SELECT
    p.id_profesional,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre),
    pr.nombre_profesion,
    c.nom_comuna,
    COUNT(*),
    NVL(ROUND(SUM(a.honorario)), 0),
    NVL(ROUND(AVG(a.honorario)), 0),
    NVL(ROUND(MIN(a.honorario)), 0),
    NVL(ROUND(MAX(a.honorario)), 0)
FROM profesional p
JOIN profesion pr ON pr.cod_profesion = p.cod_profesion
JOIN comuna c ON c.cod_comuna = p.cod_comuna
JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE a.fin_asesoria BETWEEN
      ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
  AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9))
GROUP BY
    p.id_profesional,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre),
    pr.nombre_profesion,
    c.nom_comuna
ORDER BY id_profesional;



-- CASO 3: Ajuste de sueldo según honorarios de marzo


--REPORTE ANTES
SELECT
    p.id_profesional AS id_profesional,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_profesional,
    TO_CHAR( NVL(ROUND(SUM(a.honorario)), 0),'FM999G999G999G999','NLS_NUMERIC_CHARACTERS='',.''') AS total_honorarios_marzo,
    TO_CHAR( p.sueldo,'FM999G999G999G999','NLS_NUMERIC_CHARACTERS='',.''') AS sueldo_actual
FROM profesional p
JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE a.fin_asesoria BETWEEN
          ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10)
      AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10))
GROUP BY
    p.id_profesional,
    INITCAP(p.appaterno || ' ' ||p.apmaterno || ' ' ||p.nombre),
    p.sueldo
ORDER BY id_profesional;

--UPDATE DE LA INFORMACION

UPDATE profesional p
SET p.sueldo = (
    SELECT ROUND(p.sueldo *
               (1 + CASE
                        WHEN NVL(t.total_honorarios_marzo, 0) < 1000000
                             THEN 0.10
                        ELSE 0.15
                    END))
    FROM (

        SELECT
            a.id_profesional,
            SUM(a.honorario) AS total_honorarios_marzo
        FROM asesoria a
        WHERE a.fin_asesoria BETWEEN
                  ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10)
              AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10))
        GROUP BY a.id_profesional
    ) t
    WHERE t.id_profesional = p.id_profesional
)
WHERE p.id_profesional IN (
    SELECT a.id_profesional
    FROM asesoria a
    WHERE a.fin_asesoria BETWEEN
              ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10)
          AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10)));
          
-- REPORTE DESPUES DE LA ACTUALIZACION

SELECT
    p.id_profesional AS id_profesional,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_profesional,
    TO_CHAR( NVL(ROUND(SUM(a.honorario)), 0),'FM999G999G999G999','NLS_NUMERIC_CHARACTERS='',.''') AS total_honorarios_marzo,
    TO_CHAR( p.sueldo,'FM999G999G999G999','NLS_NUMERIC_CHARACTERS='',.''') AS sueldo_actual
FROM profesional p
JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE a.fin_asesoria BETWEEN
          ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10)
      AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -10))
GROUP BY
    p.id_profesional,
    INITCAP(p.appaterno || ' ' ||p.apmaterno || ' ' ||p.nombre),
    p.sueldo
ORDER BY id_profesional;