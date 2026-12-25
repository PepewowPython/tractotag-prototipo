-- Anota un pago que ya se vio en el banco (RF-44). No guarde aquí números de cuenta ni datos de quien paga.
-- Uso:  make pago DOC=900123456-8 VALOR=600000 MEDIO=pse REF=123456   (FECHA=2027-02-03 si no fue hoy)
SELECT tt.anotar_pago(:'doc', :'valor'::int, :'medio', :'ref', coalesce(nullif(:'fecha', '')::date, (now() AT TIME ZONE 'America/Bogota')::date));
