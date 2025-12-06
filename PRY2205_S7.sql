--- Soluciones a los casos semana 7
--- Valeria Sifontes y Bastián Valdivia
--- grupo 12 

-- eliminar sinónimos
DROP SYNONYM trab_priv;
DROP SYNONYM ant_priv;
DROP SYNONYM tick_priv;
DROP SYNONYM bono_priv;
DROP SYNONYM asig_priv;

-- sinónimos privados
CREATE SYNONYM trab_priv FOR TRABAJADOR;
CREATE SYNONYM ant_priv FOR BONO_ANTIGUEDAD;
CREATE SYNONYM tick_priv FOR TICKETS_CONCIERTO;
CREATE SYNONYM bono_priv FOR BONO_ESCOLAR;
CREATE SYNONYM asig_priv FOR ASIGNACION_FAMILIAR;

---------------------------------------------------------------
-- CASO 1 
-- INSERT en DETALLE_BONIFICACIONES_TRABAJADOR

INSERT INTO DETALLE_BONIFICACIONES_TRABAJADOR (
    NUM,
    RUT,
    NOMBRE_TRABAJADOR,
    SUELDO_BASE,
    NUM_TICKET,
    DIRECCION,
    SISTEMA_SALUD,
    MONTO,
    BONIF_X_TICKET,
    SIMULACION_X_TICKET,
    SIMULACION_ANTIGUEDAD
)
SELECT 
    SEQ_DET_BONIF.NEXTVAL AS NUM,
    t.numrut || '-' || t.dvrut AS RUT,
    INITCAP(t.nombre || ' ' || t.appaterno || ' ' || NVL(t.apmaterno, '')) AS NOMBRE_TRABAJADOR, 
    TO_CHAR(t.sueldo_base, '$99G999G999') AS SUELDO_BASE,
    NVL(TO_CHAR(tc.nro_ticket), 'No hay info') AS NUM_TICKET,
    t.direccion AS DIRECCION,
    i.nombre_isapre AS SISTEMA_SALUD,
    NVL(TO_CHAR(tc.monto_ticket, '$99G999G999'), 'No hay info') AS MONTO,
    
    -- BONIF_X_TICKET 
    CASE 
        WHEN tc.monto_ticket IS NULL THEN 'No hay info'
        WHEN tc.monto_ticket <= 50000 THEN '0'
        WHEN tc.monto_ticket <= 100000 THEN TO_CHAR(ROUND(tc.monto_ticket * 0.05, 0), '$99G999G999')
        ELSE TO_CHAR(ROUND(tc.monto_ticket * 0.07, 0), '$99G999G999')
    END AS BONIF_X_TICKET,

    -- SIMULACION_X_TICKET 
    CASE 
        WHEN tc.monto_ticket IS NULL THEN 'No hay info' 
        WHEN tc.monto_ticket <= 50000 THEN TO_CHAR(t.sueldo_base, '$99G999G999') 
        WHEN tc.monto_ticket <= 100000 THEN TO_CHAR(ROUND(t.sueldo_base + (tc.monto_ticket * 0.05), 0), '$99G999G999')
        ELSE TO_CHAR(ROUND(t.sueldo_base + (tc.monto_ticket * 0.07), 0), '$99G999G999') 
    END AS SIMULACION_X_TICKET,

    -- SIMULACION_ANTIGUEDAD 
    TO_CHAR(ROUND(t.sueldo_base * (1 + NVL(ba.porcentaje, 0)), 0), '$99G999G999') AS SIMULACION_ANTIGUEDAD
FROM 
    trab_priv t
INNER JOIN 
    ISAPRE i ON t.cod_isapre = i.cod_isapre
LEFT JOIN 
    tick_priv tc ON t.numrut = tc.numrut_t
LEFT JOIN 
    ant_priv ba ON FLOOR(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) BETWEEN ba.limite_inferior AND ba.limite_superior
WHERE 
    i.porc_descto_isapre > 4
    AND FLOOR(MONTHS_BETWEEN(SYSDATE, t.fecnac) / 12) < 50;

-- consulta
SELECT * FROM DETALLE_BONIFICACIONES_TRABAJADOR 
ORDER BY 
    CASE WHEN MONTO = 'No hay info' THEN 0 ELSE TO_NUMBER(REPLACE(REPLACE(MONTO, '$'), '.')) END DESC,
    NOMBRE_TRABAJADOR ASC;

---------------------------------------------------------------
-- CASO 2
-- creación de la vista V_AUMENTOS_ESTUDIOS
-- sinónimos creados al principio

CREATE OR REPLACE VIEW V_AUMENTOS_ESTUDIOS AS
SELECT 
    t.numrut AS "RUT",
    INITCAP(t.nombre || ' ' || t.appaterno || ' ' || NVL(t.apmaterno, '')) AS "Nombre Completo",
    b.descrip AS "Nivel de Educación",
    TO_CHAR(b.porc_bono, 'FM0000009') || '%' AS "Porcentaje Bono (%)", 
    t.sueldo_base AS "Sueldo Actual",
    ROUND(t.sueldo_base * (b.porc_bono / 100), 0) AS "Aumento Calculado", 
    TO_CHAR(ROUND(t.sueldo_base + (t.sueldo_base * (b.porc_bono / 100)), 0), '$9G999G999') AS "Sueldo Simulado" 
FROM 
    trab_priv t
INNER JOIN 
    bono_priv b ON t.id_escolaridad_t = b.id_escolar
WHERE 
    t.id_categoria_t = 3  -- CAJERO
    OR (
        SELECT COUNT(*)
        FROM asig_priv af 
        WHERE af.numrut_t = t.numrut
    ) IN (1, 2)
ORDER BY 
    b.porc_bono ASC,
    "Nombre Completo" ASC;
    
-- consulta
SELECT * FROM V_AUMENTOS_ESTUDIOS;

---------------------------------------------------------------
-- CASO 3 
-- Índices

-- creación de índices
CREATE INDEX idx_trab_apmaterno ON TRABAJADOR (apmaterno);
CREATE INDEX idx_trab_upper_apmaterno ON TRABAJADOR (UPPER(apmaterno));

-- consulta de prueba
SELECT * FROM TRABAJADOR t
WHERE UPPER(t.apmaterno) = 'CASTILLO';

-- FIN DE LOS CASOS