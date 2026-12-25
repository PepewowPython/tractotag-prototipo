-- Pasa una empresa a pago anual desde el día 1 de este mes o del siguiente (RF-44): paga 10 meses y usa 12.
-- Uso:  make anual DOC=900123456-8 DESDE=2027-02-01
SELECT tt.pagar_por_ano(:'doc', :'desde'::date);
