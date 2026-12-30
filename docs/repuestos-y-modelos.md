# Tractotag — Modelos, torques y repuestos predeterminados

Lo que trae la app sin señal: 60 modelos, 175 repuestos, 13 torques y 13 motores. Lo arma `tools/gen_repuestos_md.py` desde `apps/mobile/assets/catalogo/`; no se edita a mano.

**Confirme cada dato con el manual o el VIN antes de comprar o apretar.** Salieron de fichas, boletines y catálogos leídos en línea. Los repuestos se revisaron uno por uno el 27 de diciembre de 2026: los filtros de PACCAR, Detroit, Cummins, Mack y Volvo salen de las guías de Donaldson; lo demás, casi todo de vendedores. Ninguno se comprobó en un vehículo.

## Torques de requinteo

La app muestra el del modelo; si no hay, el de la marca; si no, el del tipo de vehículo. "Sin ficha" significa que se buscó y no se encontró: la app lo dice y no sugiere el de otro.

| Qué | Para | Tornillo | Torque | Nota | Fuente |
| --- | --- | --- | --- | --- | --- |
| Tuercas de rueda | Cualquier tractocamión o remolque | M22 x 1,5, rin centrado en la maza | 610 a 680 N·m (450 a 500 lb-pie) | Vuelva a apretar entre los 80 y los 160 km. | [new.truck.net.au](https://new.truck.net.au/wp-content/uploads/2025/05/TAP-Wheel-End-Security-November-2024-Final.pdf) |
| Tuercas de rueda | Kenworth, Freightliner, Volvo | M22 x 1,5, rin centrado en la maza | 610 a 680 N·m (450 a 500 lb-pie) | Vuelva a apretar entre los 80 y los 160 km. | [new.truck.net.au](https://new.truck.net.au/wp-content/uploads/2025/05/TAP-Wheel-End-Security-November-2024-Final.pdf) |
| Tuercas de rueda | Mack | M22 x 1,5, rin centrado en la maza | 610 a 678 N·m (450 a 500 lb-pie) | Vuelva a apretar entre los 80 y los 160 km. | [calibr.pro](https://calibr.pro/tables/wheel-torque-chart/) |
| Tuercas de rueda | International | M22 x 1,5, rin centrado en la maza | 610 a 678 N·m (450 a 500 lb-pie) | Con la rosca limpia y seca. Vuelva a apretar entre los 80 y los 160 km. | [repairius.com](https://repairius.com/specs/international/lt/2021/torque-specs) |
| Tuercas de rueda | Chevrolet NPR, Chevrolet NQR, Isuzu NPR, Isuzu NQR |  | 490 a 500 N·m (360 a 370 lb-pie) | Algunos tornillos son de rosca izquierda, marcados con L. Vuelva a apretar entre los 80 y los 160 km. | [isuzucv.com](https://www.isuzucv.com/pdfs/manuals/2007_N_Series_Diesel_NPR.pdf) |
| Tuercas de rueda | Chevrolet NHR, Chevrolet NLR, Chevrolet NKR, Chevrolet FRR, Chevrolet FVR, Chevrolet MS |  | **Sin ficha** |  |  |
| Grapas en U | Freightliner Cascadia | 5/8-18 | 245 a 313 N·m (180 a 230 lb-pie) | Apriete en diagonal. | [dtnacontent-dtna.prd.freightliner.com](https://dtnacontent-dtna.prd.freightliner.com/content/dam/public/dtna-servicelit/dtna/pdfs/en_us/freightliner/drivers-manuals/New%20Cascadia%20Maintenance%20Manual_.pdf) |
| Grapas en U | Freightliner Cascadia | 3/4-16 | 367 a 449 N·m (270 a 330 lb-pie) | Apriete en diagonal. | [dtnacontent-dtna.prd.freightliner.com](https://dtnacontent-dtna.prd.freightliner.com/content/dam/public/dtna-servicelit/dtna/pdfs/en_us/freightliner/drivers-manuals/New%20Cascadia%20Maintenance%20Manual_.pdf) |
| Grapas en U | Freightliner Cascadia | 7/8-14 | 571 a 680 N·m (420 a 500 lb-pie) | Apriete en diagonal. | [dtnacontent-dtna.prd.freightliner.com](https://dtnacontent-dtna.prd.freightliner.com/content/dam/public/dtna-servicelit/dtna/pdfs/en_us/freightliner/drivers-manuals/New%20Cascadia%20Maintenance%20Manual_.pdf) |
| Grapas en U | Freightliner Cascadia | 1-14 | 707 a 816 N·m (520 a 600 lb-pie) | Apriete en diagonal. | [dtnacontent-dtna.prd.freightliner.com](https://dtnacontent-dtna.prd.freightliner.com/content/dam/public/dtna-servicelit/dtna/pdfs/en_us/freightliner/drivers-manuals/New%20Cascadia%20Maintenance%20Manual_.pdf) |
| Grapas en U | Freightliner Cascadia | M20 | 292 a 372 N·m (215 a 275 lb-pie) | Apriete en diagonal. | [dtnacontent-dtna.prd.freightliner.com](https://dtnacontent-dtna.prd.freightliner.com/content/dam/public/dtna-servicelit/dtna/pdfs/en_us/freightliner/drivers-manuals/New%20Cascadia%20Maintenance%20Manual_.pdf) |
| Grapas en U | Mack Anthem, Mack Pinnacle, Mack Granite | M20 grado 10.9 | 465 a 615 N·m (345 a 455 lb-pie) | Solo con suspensión y tornillos Hendrickson de 38.000 libras. | [macktrucks.com](https://www.macktrucks.com/media/files/body-builder/2023/mack-section-6-axle-and-suspension-new.pdf) |
| Grapas en U | Chevrolet NPR, Isuzu NPR |  | 177 N·m (130 lb-pie) | Eje trasero. | [isuzu.oemdtc.com](https://isuzu.oemdtc.com/304/2015-2021-isuzu-v2103-rear-axle-u-bolt-nuts-inspection/) |
| Grapas en U | Chevrolet NQR, Isuzu NQR |  | 284 N·m (210 lb-pie) | Eje trasero. | [isuzu.oemdtc.com](https://isuzu.oemdtc.com/304/2015-2021-isuzu-v2103-rear-axle-u-bolt-nuts-inspection/) |

**Sin ficha, y son importantes:** las grapas de Kenworth (AG400, AG460) y las de Mack con suspensión propia (camelback, mRIDE), las de International y Volvo, y todo lo de Hino, JAC, Foton, Scania y Mercedes-Benz. Hay que pedirlas al concesionario.

**Las fuentes no coinciden** en si la rosca del M22 va aceitada o seca: la mayoría pide una gota de aceite y la de International, rosca limpia y seca. También hay otras cifras para la NPR en foros y tiendas; se usó la del manual de Isuzu.

## Motores

| Motor | Cambio de aceite | Válvulas | Nota | Fuente |
| --- | --- | --- | --- | --- |
| Cummins X15 | 40.000 a 80.000 km | Cada 800.000 km | Los kilómetros de aceite son de un tercero; las válvulas, de Cummins. Refrigerante: 400.000 km o 48 meses. | [mart.cummins.com](https://mart.cummins.com/imagelibrary/data/assetfiles/0059609.pdf) |
| Cummins ISX15 | 40.000 a 80.000 km | Cada 800.000 km | Los kilómetros de aceite son de un tercero. Desde 2010 usa el filtro LF14000NN. | [mart.cummins.com](https://mart.cummins.com/imagelibrary/data/assetfiles/0059609.pdf) |
| PACCAR MX-13 | 40.000 a 96.000 km | La primera a los 96.000 km y luego cada 480.000 km | El plan de 2025 permite 96.000 km en carretera; en trabajo pesado, 40.000. | [paccarpowertrain.com](https://paccarpowertrain.com/wp-content/uploads/2025/06/MX-MaintenanceIntervalsEnglish_06242025.pdf) |
| Mack MP8 | 48.000 a 96.000 km | La primera a los 240.000 km y luego cada 500.000 km | Con aceite EOS-4.5. Si pasa más del 30 % del tiempo en ralentí, use el intervalo menor. | [macktrucks.com](https://www.macktrucks.com/media/files/parts-and-service/support/2010-2016-mack-trucks-granite-pinnacle-granite-terrapro-titan-anthem-service-maintenance-schedules.pdf) |
| Mack MP7 | 48.000 a 96.000 km | La primera a los 240.000 km y luego cada 500.000 km | Con aceite EOS-4.5. Si pasa más del 30 % del tiempo en ralentí, use el intervalo menor. | [macktrucks.com](https://www.macktrucks.com/media/files/parts-and-service/support/2010-2016-mack-trucks-granite-pinnacle-granite-terrapro-titan-anthem-service-maintenance-schedules.pdf) |
| Cummins ISM | Sin ficha |  |  |  |
| Caterpillar C15 | Sin ficha |  |  |  |
| Cummins ISG | Sin ficha |  |  |  |
| Cummins X15N | Sin ficha |  | Motor a gas: use aceite para gas. El de diésel acorta la vida de la bujía. | [cummins.com](https://www.cummins.com/es-la/engines/products/isx12n-2018) |
| Detroit DD15 | Sin ficha |  |  |  |
| Volvo D13 | Sin ficha |  |  |  |
| International S13 | Sin ficha |  |  |  |
| Isuzu 4HK1 | Sin ficha |  |  |  |

El menor es para trabajo pesado y el mayor para carretera, con los aceites y el combustible de Estados Unidos. Aquí conviene empezar por el menor.

## Cuánto suele durar

Con estos kilómetros la app avisa que un repuesto se acerca al final y compara las marcas. El administrador los cambia en el catálogo.

| Clase | Referencia en la app | Lo que dicen las fuentes |
| --- | --- | --- |
| Llanta | 240.000 km | 240.000 a 400.000 en tracción y 240.000 a 320.000 en dirección, según [un distribuidor colombiano](https://www.hanksugi.com/co/llantas/larga-distancia.html); otras hablan de 130.000 a 190.000 |
| Bandas | 160.000 km | [160.000 a 240.000](https://oxmaint.com/industries/fleet-management/fleet-brake-system-maintenance-service-intervals-guide); en montaña o con sobrepeso, [40.000 a 60.000](https://www.camel-truck.com/industry-news/heavy-truck-0.html) |
| Campana | 400.000 km | [400.000](https://oxmaint.com/industries/fleet-management/fleet-brake-system-maintenance-service-intervals-guide) |
| Embrague | 400.000 km | [400.000 a 800.000](https://heavydutyjournal.com/clutch-maintenance-heavy-duty-truck-clutch-maintenance/); en trabajo pesado, 240.000 a 400.000 |
| Amortiguador | 240.000 km | [240.000 a 400.000](https://www.4statetrucks.com/blog/what-are-the-most-frequently-replaced-semi-truck-parts/) |
| Bolsas de aire, baterías, turbo, alternador, arranque, bomba | Sin referencia | No se encontró una cifra con respaldo |

Son de vendedores y programas de mantenimiento, no de fabricantes, y casi todas de carretera plana. Lo que mida cada flota vale más: está en Repuestos, Cuánto duran.

## Repuestos con referencia

"Le sirve a" es lo que la app usa para marcar "Para este vehículo". Vacío: la fuente no lo dice y se muestra a todos.

| Repuesto | Marca | Referencia | Detalle | Le sirve a | Fuente |
| --- | --- | --- | --- | --- | --- |
| Llanta | Kumho | KRS03 295/80R22.5 | Toda posición | Tractocamión, Remolque, Camión, Bus | [homecenter.com.co](https://www.homecenter.com.co/homecenter-co/product/3009622/llanta-295-80r225-16pr-152m-krs03-dir-kumho-korea/3009622/) |
| Llanta | Kumho | KXS10 295/80R22.5 | Eje direccional | Tractocamión, Remolque, Camión, Bus | [homecenter.com.co](https://www.homecenter.com.co/homecenter-co/product/3009611/llanta-295-80r225-18pr-154-149l-kxs10-dir-kumho-korea/3009611/) |
| Llanta | Triangle | TRS02 295/80R22.5 | Toda posición | Tractocamión, Remolque, Camión, Bus | [alkomprar.com](https://www.alkomprar.com/llanta-camion-triangle-trs02-295-80-r225/p/6959753214452) |
| Llanta | Triangle | TRD06 295/80R22.5 | Ejes de tracción | Tractocamión, Remolque, Camión, Bus | [alkosto.com](https://www.alkosto.com/llanta-triangle-trd06-295-80-r225-camion/p/6959753236508) |
| Llanta | Triangle | TR688 295/80R22.5 | Ejes de tracción | Tractocamión, Remolque, Camión, Bus | [en.triangle.com.cn](https://en.triangle.com.cn/Cn/Index/pageView/catid/29/id/239.html) |
| Llanta | Supercargo | SC519 295/80R22.5 | Eje direccional | Tractocamión, Remolque, Camión, Bus | [homecenter.com.co](https://www.homecenter.com.co/homecenter-co/product/3029413/llanta-camion-direccional-295-80r225-sc519-supercargo/3029413/) |
| Llanta | Supercargo | SC668 295/80R22.5 | Eje direccional | Tractocamión, Remolque, Camión, Bus | [homecenter.com.co](https://www.homecenter.com.co/homecenter-co/product/3029415/llanta-camion-direccional-295-80r225-sc668-supercargo/3029415/) |
| Llanta | Zeta | ZHD05 295/80R22.5 | Ejes de tracción | Tractocamión, Remolque, Camión, Bus | [homecenter.com.co](https://www.homecenter.com.co/homecenter-co/product/3009597/llanta-295-80r225-18pr-152-149l-zhd05-trac-zeta/3009597/) |
| Filtro de aceite | Fleetguard | LF16233 | Motores EPA13 (2013 a 2016) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | PACCAR | 1948921 | Motores EPA13 (2013 a 2016) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Donaldson | P551807 | Flujo total, lleva dos | Mack MP7, Mack MP8, Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de aceite | Fleetguard | LF17503 | Flujo total, lleva dos | Mack MP7, Mack MP8, Volvo D13 | [allprodiesel.net](https://www.allprodiesel.net/products/fleetguard-lf17503) |
| Filtro de aceite | Fleetguard | LF14000NN | Cummins ISX15, X15 e ISM | Cummins ISX15, Cummins X15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de aceite | Donaldson | P559000 | Cambia por LF14000NN | Cummins ISX15, Cummins X15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de aceite | WIX | WL10107 | Cambia por LF14000NN | Cummins ISX15, Cummins X15 | [finditparts.com](https://www.finditparts.com/products/7893158/fleetguard-lf14000nn) |
| Filtro de aceite | Donaldson | P550812 | Motores EPA13 (2013 a 2016) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Baldwin | P40019 | Motores EPA13 (2013 a 2016) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | PACCAR | 2234788 | Motores EPA17 en adelante (desde 2017) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Fleetguard | LF16368 | Motores EPA17 en adelante (desde 2017) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Donaldson | P957929 | Motores EPA17 en adelante (desde 2017) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Baldwin | P40069 | Motores EPA17 en adelante (desde 2017) | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | PACCAR | 1922496 | Centrífugo, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Fleetguard | CS41044 | Centrífugo, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Donaldson | P550952 | Centrífugo, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de aceite | Fleetguard | LF9070 | Combinado, motores de 1998 a 2009 | Cummins ISM | [finditparts.com](https://www.finditparts.com/products/1868265/fleetguard-lf9070) |
| Filtro de aceite | Baldwin | BD7153 | Combinado, motores de 1998 a 2009 | Cummins ISM | [finditparts.com](https://www.finditparts.com/products/1868265/fleetguard-lf9070) |
| Filtro de aceite | Detroit | A4721800109 | Motores hasta 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Fleetguard | LF17511 | Motores hasta 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Donaldson | P551005 | Motores hasta 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Baldwin | P7505 | Motores hasta 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Detroit | A4711800209 | Motores desde 2021 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Fleetguard | LF17800 | Motores desde 2021 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Donaldson | P582506 | Motores desde 2021 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de aceite | Donaldson | P550425 | Desvío (bypass) | Mack MP7, Mack MP8, Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de aceite | Caterpillar | 1R-1808 | Caterpillar C15 | Caterpillar C15 | [thedieselstore.com](https://www.thedieselstore.com/product/cat-c9-c13-c15-c18-c32-3408-3508-high-efficiency-spin-on-oil-filter-balb7299) |
| Filtro de aceite | Donaldson | P551808 | Caterpillar C15 | Caterpillar C15 | [thedieselstore.com](https://www.thedieselstore.com/product/cat-c9-c13-c15-c18-c32-3408-3508-high-efficiency-spin-on-oil-filter-balb7299) |
| Filtro de aceite | Fleetguard | LF691A | Caterpillar C15 | Caterpillar C15 | [thedieselstore.com](https://www.thedieselstore.com/product/cat-c9-c13-c15-c18-c32-3408-3508-high-efficiency-spin-on-oil-filter-balb7299) |
| Filtro de aceite | Baldwin | B7299 | Caterpillar C15 | Caterpillar C15 | [thedieselstore.com](https://www.thedieselstore.com/product/cat-c9-c13-c15-c18-c32-3408-3508-high-efficiency-spin-on-oil-filter-balb7299) |
| Filtro de aceite | Isuzu | 8-98298404-0 | Camiones de 2011 a 2019; confirme por el VIN | Isuzu 4HK1 | [fridayparts.com](https://www.fridayparts.com/filter-kit-8982984040-2945611040-8944838500-8970622940-for-isuzu-engine-4hk1-4hk1-tc-truck-npr-hd-nqr-nrr-2016-2018) |
| Filtro de aceite | Fleetguard | LF17537 | Camiones de 2011 a 2019; confirme por el VIN | Isuzu 4HK1 | [fridayparts.com](https://www.fridayparts.com/filter-kit-8982984040-2945611040-8944838500-8970622940-for-isuzu-engine-4hk1-4hk1-tc-truck-npr-hd-nqr-nrr-2016-2018) |
| Filtro de aceite | Baldwin | B40137 | Camiones de 2011 a 2019; confirme por el VIN | Isuzu 4HK1 | [fridayparts.com](https://www.fridayparts.com/filter-kit-8982984040-2945611040-8944838500-8970622940-for-isuzu-engine-4hk1-4hk1-tc-truck-npr-hd-nqr-nrr-2016-2018) |
| Filtro de combustible | Baldwin | BF46129 | Cambia por FF5825NN | Cummins ISX15, Cummins X15 | [allprodiesel.net](https://www.allprodiesel.net/products/fleetguard-ff5825nn-fuel-filter-replaces-ff5776) |
| Filtro de combustible | Fleetguard | FF5825NN | Cummins ISX15 y X15 | Cummins ISX15, Cummins X15 | [allprodiesel.net](https://www.allprodiesel.net/products/fleetguard-ff5825nn-fuel-filter-replaces-ff5776) |
| Filtro de combustible | Fleetguard | FS36401 | Separador de agua, motores EPA13 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Donaldson | P581298 | Separador de agua, motores EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Fleetguard | FS20173 | Separador de agua, motores EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Mack | 21380521 | Primario | Mack MP7, Mack MP8 | [heavydutypros.com](https://heavydutypros.com/mack-volvo-filter-kit-85114535.aspx) |
| Filtro de combustible | Mack | 20972295 | Secundario | Mack MP7, Mack MP8 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | PACCAR | K37-1004 | Separador de agua, motores EPA13 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Donaldson | P557004 | Separador de agua, motores EPA13 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Baldwin | PF9928 | Separador de agua, motores EPA13 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | PACCAR | K37-1012 | Separador de agua, motores EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Baldwin | PF46082 | Separador de agua, motores EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Fleetguard | FS20172 | Separador de agua, carcasa GreenMAX | Cummins X15, PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Donaldson | P581299 | Separador de agua, carcasa GreenMAX | Cummins X15, PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Baldwin | PF46081 | Separador de agua, carcasa GreenMAX | Cummins X15, PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | PACCAR | 2277129 | Secundario, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Donaldson | P581406 | Secundario, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Baldwin | PF46106 | Secundario, motores EPA13 y EPA17 | PACCAR MX-13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/f115410-eng/Engine-Liquid-Filters-for-PACCAR-Engines.pdf) |
| Filtro de combustible | Donaldson | DBF6776 | Cambia por Fleetguard FF5825NN | Cummins ISX15, Cummins X15 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FS19764 | Separador de agua | Cummins ISX15, Cummins X15 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P550849 | Separador de agua | Cummins ISX15, Cummins X15 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FF5686 | Secundario, motores desde 2010 | Cummins ISX15 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P555686 | Secundario, motores desde 2010 | Cummins ISX15 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FF2200 | Secundario, motores de antes de 2010 | Cummins ISX15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P552200 | Secundario, motores de antes de 2010 | Cummins ISX15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FF2203 | Primario | Cummins ISX15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P552203 | Primario | Cummins ISX15, Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FS1003 | Separador de agua | Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P551103 | Separador de agua | Cummins ISM | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FK48555 | Juego, motores de 2008 a 2012 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P550954 | Juego, motores de 2008 a 2012 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Baldwin | PF9806KIT | Juego, motores de 2008 a 2012 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Fleetguard | FK13850NN | Juego, motores de 2013 a 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P551063 | Juego, motores de 2013 a 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Baldwin | PF9908KIT | Juego, motores de 2013 a 2020 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Detroit | A4720921705 | Juego, motores desde 2021 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P582831 | Juego, motores desde 2021 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Fleetguard | FS19915 | Separador de agua, carcasa Davco 482 y 483 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P551011 | Separador de agua, carcasa Davco 482 y 483 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Baldwin | PF9804 | Separador de agua, carcasa Davco 482 y 483 | Detroit DD15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Fleetguard | FS20083 | Separador de agua, carcasa Davco 485, 487 y 488 | Detroit DD15, Cummins X15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P580710 | Separador de agua, carcasa Davco 485, 487 y 488 | Detroit DD15, Cummins X15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Baldwin | PF46145 | Separador de agua, carcasa Davco 485, 487 y 488 | Detroit DD15, Cummins X15 | [maxiparts.com.au](https://www.maxiparts.com.au/Documents/Supplier/Donaldson/Engine-Liquid-Filters-for-Detroit-DD13-15-16-Engines.pdf) |
| Filtro de combustible | Donaldson | P550529 | Secundario | Mack MP7, Mack MP8, Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P551838 | Separador de agua o primario | Mack MP7, Mack MP8 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P551843 | Separador de agua | Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Donaldson | P550372 | Primario | Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Volvo | 20972293 | Secundario | Volvo D13 | [western.donaldson.com](https://western.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/literature/north-america/engine-liquid/F111289-ENG/Popular-Engine-Fuel-and-Lube-Truck-Filters.pdf) |
| Filtro de combustible | Fleetguard | FE0040A | Camiones de 2011 a 2019; confirme por el VIN | Isuzu 4HK1 | [fridayparts.com](https://www.fridayparts.com/filter-kit-8982984040-2945611040-8944838500-8970622940-for-isuzu-engine-4hk1-4hk1-tc-truck-npr-hd-nqr-nrr-2016-2018) |
| Filtro de combustible | Baldwin | PF46059 | Camiones de 2011 a 2019; confirme por el VIN | Isuzu 4HK1 | [fridayparts.com](https://www.fridayparts.com/filter-kit-8982984040-2945611040-8944838500-8970622940-for-isuzu-engine-4hk1-4hk1-tc-truck-npr-hd-nqr-nrr-2016-2018) |
| Filtro de aire | PACCAR | P621725 | Kenworth T680 y T880 | Kenworth T680, Kenworth T880 | [donaldson.com](https://www.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/shop/north-america/Donaldson-On-Road-Trucks-New-Products-Feb-2019.pdf) |
| Filtro de aire | Baldwin | PA32000 | Kenworth T680 y T880 | Kenworth T680, Kenworth T880 | [donaldson.com](https://www.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/shop/north-america/Donaldson-On-Road-Trucks-New-Products-Feb-2019.pdf) |
| Filtro de aire | Donaldson | P637453 | Kenworth T680 y T880 | Kenworth T680, Kenworth T880 | [donaldson.com](https://www.donaldson.com/content/dam/donaldson/engine-hydraulics-bulk/shop/north-america/Donaldson-On-Road-Trucks-New-Products-Feb-2019.pdf) |
| Embrague | Eaton Fuller | 308925-51 | Easy Pedal Advantage, 15,5 pulgadas, 2.237 N·m (1.650 lb-pie) | Tractocamión | [finditparts.com](https://www.finditparts.com/products/8596220/eaton-308925-51) |
| Embrague | Eaton Fuller | 108925-25AM | Easy Pedal, 15,5 pulgadas, 2.779 N·m (2.050 lb-pie) | Tractocamión | [finditparts.com](https://www.finditparts.com/products/2138979/eaton-108925-25am) |
| Amortiguador | Gabriel | 85061 | Cambia por Monroe 65494 | Volvo VNL, Mack Pinnacle | [allprodiesel.net](https://www.allprodiesel.net/products/monroe-65494-shock-absorber) |
| Amortiguador | Monroe | 65494 | Volvo VNL y Mack Pinnacle; confirme si es delantero o trasero | Volvo VNL, Mack Pinnacle | [allprodiesel.net](https://www.allprodiesel.net/products/monroe-65494-shock-absorber) |
| Amortiguador | Monroe | 65486 | Cambia por Gabriel 85066 | Volvo VNL, Mack Pinnacle | [woffordtruckparts.com](https://www.woffordtruckparts.com/products/steering-suspension/shock-absorbers/suspension-shock-absorber/85066) |
| Amortiguador | Gabriel | 85066 | Trasero, Volvo VNL y Mack Pinnacle (CHU, CXU) | Volvo VNL, Mack Pinnacle | [woffordtruckparts.com](https://www.woffordtruckparts.com/products/steering-suspension/shock-absorbers/suspension-shock-absorber/85066) |
| Amortiguador | Gabriel | 85937 | Kenworth T680, T800, T880, W900 | Kenworth T680, Kenworth T800, Kenworth T880, Kenworth W900, Kenworth T660 | [finditparts.com](https://www.finditparts.com/products/31638/gabriel-85937) |
| Amortiguador | Monroe | 65523 | Cambia por Gabriel 85937 | Kenworth T680, Kenworth T800, Kenworth T880, Kenworth W900, Kenworth T660 | [finditparts.com](https://www.finditparts.com/products/31638/gabriel-85937) |
| Amortiguador | Gabriel | 85069 | Kenworth T680 | Kenworth T680 | [finditparts.com](https://www.finditparts.com/products/31440/gabriel-85069) |
| Amortiguador | Monroe | 65508 | Cambia por Gabriel 83142 | Kenworth T800, Kenworth W900, Freightliner M2 112 | [finditparts.com](https://finditparts.com/products/395921/monroe-65508) |
| Amortiguador | Gabriel | 83142 | Kenworth T800 y W900, Freightliner M2 | Kenworth T800, Kenworth W900, Freightliner M2 112 | [finditparts.com](https://www.finditparts.com/products/31355/gabriel-83142) |
| Bolsa de aire | Firestone | W01-358-9781 | Freightliner con suspensión trasera Airliner | Freightliner Columbia, Freightliner M2 112 | [fastlanetruckparts.com](https://fastlanetruckparts.com/firestone-w01-358-9781-air-spring.html) |
| Bolsa de aire | Goodyear | 1R12-603 | Cambia por Firestone W01-358-9781 | Freightliner Columbia, Freightliner M2 112 | [fastlanetruckparts.com](https://fastlanetruckparts.com/firestone-w01-358-9781-air-spring.html) |
| Bolsa de aire | Firestone | W01-358-9978 | Remolque, Hendrickson INTRAAX | Remolque | [finditparts.com](https://www.finditparts.com/products/1982253/firestone-w013589978) |
| Motor de arranque | Delco Remy | 8200308 | 39MT, Cummins ISX15 e ISM, Caterpillar C15 | Cummins ISX15, Cummins ISM, Caterpillar C15 | [delcoremy.com](https://www.delcoremy.com/getmedia/a12f306b-50f3-41a3-87ef-c15b6909ffb0/Delco-Paccar-Applications-Flyer-8-17.pdf.aspx) |
| Motor de arranque | Delco Remy | 61013765 | 39MT, Freightliner con Cummins ISX 15 | Cummins ISX15; Freightliner Cascadia | [delcoremy.com](https://www.delcoremy.com/the-latest/2020/march-2020/new-part-numbers) |
| Alternador | Delco Remy | 8600201 | 28SI, 160 A |  | [fastlanetruckparts.com](https://fastlanetruckparts.com/delco-remy-8600201-alternator-28si-new-12-volt-160amp.html) |
| Bujías | Cummins | 5633754 | Juego para ISX12 G e ISX12N, a gas | Cummins ISX12N | [fridayparts.com](https://www.fridayparts.com/spark-plug-4309391-5633754-for-cummins-engine-isx12g-isx12n-qsx) |
| Correa y tensor | Gates | 38610 | Tensor, Cascadia y ProStar; cambia según el año | Cummins ISX15; Freightliner Cascadia, International ProStar | [finditparts.com](https://www.finditparts.com/products/625376/gates-38610) |
| Correa y tensor | Gates | 38587 | Tensor, Cascadia y ProStar; cambia según el año | Cummins ISX15; Freightliner Cascadia, International ProStar | [finditparts.com](https://www.finditparts.com/products/625275/gates-38587) |
| Turbo | Holset | 5459710 | HE400VG, 2016 a 2025; confirme por el número del motor | Cummins ISX15, Cummins X15 | [dieselpowersource.com](https://www.dieselpowersource.com/he400vg-turbo-isx15-5459710/) |
| Bandas | Fras-le | 4515 | Freno Meritor Q o P de 16,5 x 7 pulgadas; no le sirve al Q Plus |  | [finditparts.com](https://www.finditparts.com/products/37082/arvin-meritor-f5504515) |
| Bandas | Fras-le | 4707 | Freno Meritor Q Plus de 16,5 x 7 pulgadas |  | [grcautopartes.com.mx](https://grcautopartes.com.mx/website/catalogos/guia_blocks.pdf) |

## Marcas sin referencia

- **Llanta:** Michelin, Bridgestone, Goodyear, Continental, Firestone, Pirelli, Hankook
- **Filtro de aceite:** Fleetguard, Donaldson, Baldwin, Mann-Filter
- **Filtro de combustible:** Fleetguard, Donaldson, Baldwin, Mann-Filter
- **Filtro de aire:** Fleetguard, Donaldson, Baldwin, Mann-Filter
- **Embrague:** Eaton Fuller, Sachs, LuK, Valeo
- **Amortiguador:** Gabriel, Monroe, Sachs, Bilstein
- **Bolsa de aire:** Firestone Airide, Goodyear, Contitech, Hendrickson
- **Motor de arranque:** Delco Remy, Bosch, Prestolite
- **Alternador:** Delco Remy, Bosch, Prestolite
- **Correa y tensor:** Gates, Dayco
- **Turbo:** Holset, Garrett, BorgWarner
- **Bandas:** Fras-le, Meritor, Incolbestos
- **Campana:** Gunite, Webb, Meritor
- **Inyectores:** Bosch, Cummins
- **Cardán y crucetas:** Dana Spicer, Meritor
- **Batería:** MAC, Willard, Bosch
- **Quinta rueda:** Jost, Fontaine, Holland

## Modelos

Con fuente, la app sugiere la suspensión, el combustible o los frenos. "Por confirmar": la persona mira el vehículo y elige.

| Tipo | Marca | Modelo | Suspensión | Combustible | Frenos | Fuente |
| --- | --- | --- | --- | --- | --- | --- |
| Tractocamión | Kenworth | T680 | Bolsas de aire |  |  | [ttnews.com](https://www.ttnews.com/articles/kenworth-makes-proprietary-suspension-standard-t680) |
| Tractocamión | Kenworth | T800 | Por confirmar |  |  |  |
| Tractocamión | Kenworth | T880 | Por confirmar |  |  |  |
| Tractocamión | Kenworth | W900 | Por confirmar |  |  |  |
| Tractocamión | Kenworth | T660 | Por confirmar |  |  |  |
| Tractocamión | Freightliner | Cascadia | Bolsas de aire |  |  | [freightliner.com](https://freightliner.com/trucks/cascadia/specifications/) |
| Tractocamión | Freightliner | Columbia | Por confirmar |  |  |  |
| Tractocamión | Freightliner | Coronado | Por confirmar |  |  |  |
| Tractocamión | Freightliner | M2 112 | Por confirmar |  |  |  |
| Tractocamión | International | LT | Bolsas de aire |  |  | [static.nhtsa.gov](https://static.nhtsa.gov/odi/tsbs/2024/MC-11010428-0001.pdf) |
| Tractocamión | International | ProStar | Bolsas de aire |  |  | [rm.pensketruckleasing.com](https://rm.pensketruckleasing.com/pdfs/2011IHCProStar73HRSleeper450.pdf) |
| Tractocamión | International | 9400i | Por confirmar |  |  |  |
| Tractocamión | International | HX | Por confirmar |  |  |  |
| Tractocamión | Volvo | VNL | Bolsas de aire |  |  | [volvotrucks.us](https://www.volvotrucks.us/trucks/all-new-vnl/files/updated-files/volvo-rear-air-suspension-sales-sheet.pdf) |
| Tractocamión | Volvo | FH | Por confirmar |  |  |  |
| Tractocamión | Mack | Anthem | Bolsas de aire |  |  | [macktrucks.com.co](https://www.macktrucks.com.co/trucks/anthem/) |
| Tractocamión | Mack | Pinnacle | Por confirmar |  |  |  |
| Tractocamión | Mack | Vision | Por confirmar |  |  |  |
| Tractocamión | Mack | Granite | Por confirmar |  |  |  |
| Tractocamión | Foton | Auman EST | Por confirmar | Diésel |  | [navitrans.azurewebsites.net](https://navitrans.azurewebsites.net/wp-content/uploads/2023/04/Ficha-tenica-tracto-EST-AMT.pdf) |
| Tractocamión | Foton | Auman EST GNV | Por confirmar | Gas |  | [navitrans.azurewebsites.net](https://navitrans.azurewebsites.net/wp-content/uploads/2023/04/Ficha-tenica-tracto-EST-GNV.pdf) |
| Tractocamión | Sitrak | G7S | Por confirmar |  |  |  |
| Tractocamión | Sitrak | G7H | Por confirmar |  |  |  |
| Tractocamión | Sinotruk | Howo T7H | Por confirmar |  |  |  |
| Tractocamión | Scania | R 460 | Por confirmar |  |  |  |
| Tractocamión | Scania | G 410 | Por confirmar |  |  |  |
| Tractocamión | DAF | CF 480 | Por confirmar |  |  |  |
| Tractocamión | Mercedes-Benz | Actros | Por confirmar |  |  |  |
| Tractocamión | JAC | Gallop | Por confirmar |  |  |  |
| Camión | Chevrolet | NHR | Por confirmar |  |  |  |
| Camión | Chevrolet | NLR | Por confirmar |  |  |  |
| Camión | Chevrolet | NKR | Por confirmar |  |  |  |
| Camión | Chevrolet | NPR | Por confirmar |  | De aire | [elcarrocolombiano.com](https://www.elcarrocolombiano.com/?p=9606) |
| Camión | Chevrolet | NQR | Por confirmar |  | De aire | [elcarrocolombiano.com](https://www.elcarrocolombiano.com/?p=9606) |
| Camión | Chevrolet | FRR | Por confirmar |  |  |  |
| Camión | Chevrolet | FVR | Por confirmar |  |  |  |
| Camión | JMC | Carrying | Por confirmar |  |  |  |
| Camión | JAC | JHR | Por confirmar |  |  |  |
| Camión | Foton | Aumark | Por confirmar |  |  |  |
| Camión | Hino | Dutro | Por confirmar |  |  |  |
| Camión | Hino | FC | Por confirmar |  |  |  |
| Camión | Mitsubishi Fuso | Canter | Por confirmar |  |  |  |
| Camión | Hyundai | HD | Por confirmar |  |  |  |
| Camión | Volkswagen | Delivery | Por confirmar |  |  |  |
| Camión | International | MV | Por confirmar |  |  |  |
| Camión | Kenworth | T370 | Por confirmar |  |  |  |
| Bus | Scania | K | Bolsas de aire |  | De aire | [scania.com](https://www.scania.com/content/dam/www/market/mx/fichas-técnicas-buses-euro-6/K500C%20B4X2%20NB_FORANEO_TURISMO.pdf) |
| Bus | Chevrolet | NPR | Por confirmar |  |  |  |
| Bus | Chevrolet | MS | Por confirmar |  |  |  |
| Bus | Mercedes-Benz | OF | Por confirmar |  |  |  |
| Bus | Mercedes-Benz | O 500 | Por confirmar |  |  |  |
| Bus | Mercedes-Benz | Sprinter | Por confirmar |  |  |  |
| Bus | Hino | RK8 | Por confirmar |  |  |  |
| Bus | Volkswagen | Volksbus | Por confirmar |  |  |  |
| Bus | Foton | Busetón | Por confirmar |  |  |  |
| Bus | Volvo | B | Por confirmar |  |  |  |
| Bus | Renault | Master | Por confirmar |  |  |  |
| Camión | Mack | Granite | Por confirmar |  |  |  |
| Camión | Kenworth | T800 | Por confirmar |  |  |  |
| Camión | Kenworth | T880 | Por confirmar |  |  |  |

## Luces del tablero

Lo que la app dice cuando alguien reporta una luz (RF-39). El manual del vehículo manda.

| Luz | Urgencia | Qué hacer | Fuente |
| --- | --- | --- | --- |
| Parar motor (roja) | No siga | Detenga el vehículo en cuanto sea seguro y no siga: pida servicio. Si titila, el motor puede apagarse solo en 30 segundos. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |
| Presión de aceite | No siga | Detenga el vehículo en un sitio seguro y apague el motor. No lo encienda hasta encontrar y corregir la causa. | [rvtechlibrary.com](https://rvtechlibrary.com/chassis/fliner2007_XC_owners_manual.pdf) |
| Temperatura del motor | No siga | Detenga el vehículo en un sitio seguro y busque la causa antes de seguir. | [rvtechlibrary.com](https://rvtechlibrary.com/chassis/fliner2007_XC_owners_manual.pdf) |
| Baja presión de aire | No siga | Detenga el vehículo de inmediato en un sitio seguro. No espere a que el freno se aplique solo ni siga hasta corregir la fuga. | [rvtechlibrary.com](https://rvtechlibrary.com/chassis/fliner2007_XC_owners_manual.pdf) |
| Revisar motor (ámbar) | Atiéndala pronto | Puede terminar el turno. Llévelo al taller en la primera oportunidad. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |
| Emisiones del motor (MIL) | Atiéndala pronto | Programe pronto la revisión. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |
| ABS | Atiéndala pronto | Hágalo reparar de inmediato: sin ABS hay más riesgo de accidente. | [rvtechlibrary.com](https://rvtechlibrary.com/chassis/fliner2007_XC_owners_manual.pdf) |
| Filtro de partículas (DPF) | Atiéndala pronto | Pide limpieza. Maneje a velocidad de carretera al menos 20 minutos o haga la regeneración con el vehículo parqueado. Si titila, el motor puede perder fuerza. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |
| Urea (DEF) | Atiéndala pronto | Llene el tanque con la urea correcta lo antes posible. Si la luz sigue, pida servicio. Si titila, el motor pierde mucha fuerza. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |
| Batería o carga | Atiéndala pronto | Si no se apaga, haga revisar las baterías y el sistema de carga. | [rvtechlibrary.com](https://rvtechlibrary.com/chassis/fliner2007_XC_owners_manual.pdf) |
| Escape caliente | Tenga en cuenta | Suele salir durante la limpieza del filtro. No deje la salida del escape hacia algo que se pueda quemar. | [cummins.com](https://www.cummins.com/sites/default/files/files/brochures/Cummins%20Driver%20Lamp%20Identification%20Card%204971518.pdf) |

## Códigos de falla del motor

El SPN dice qué parte es y el FMI qué le pasa. Con otro número, la app lo guarda sin significado.

| SPN | Parte | Fuente |
| --- | --- | --- |
| 27 | Posición de la válvula EGR | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 84 | Velocidad del vehículo | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 91 | Posición del pedal del acelerador | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 97 | Agua en el combustible | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 100 | Presión de aceite del motor | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 102 | Presión del múltiple de admisión | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 103 | Velocidad del turbo | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 105 | Temperatura del múltiple de admisión | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 110 | Temperatura del refrigerante | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 111 | Nivel del refrigerante | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 157 | Presión del riel de inyectores | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 168 | Voltaje de la batería | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 175 | Temperatura del aceite del motor | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 190 | Velocidad y posición del cigüeñal | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 191 | Velocidad del eje de salida de la transmisión | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 411 | Presión diferencial de la EGR | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 412 | Temperatura de la EGR | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 629 | Computador del motor (ECM) | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 641 | Actuador del turbo de geometría variable | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 651 | Inyector del cilindro 1 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 652 | Inyector del cilindro 2 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 653 | Inyector del cilindro 3 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 654 | Inyector del cilindro 4 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 655 | Inyector del cilindro 5 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 656 | Inyector del cilindro 6 | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 1569 | Reducción de fuerza para proteger el motor | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 1761 | Nivel del tanque de urea | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 3031 | Temperatura del tanque de urea | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 3216 | Sensor de NOx a la entrada | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 3226 | Sensor de NOx a la salida | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 3251 | Presión diferencial del filtro de partículas | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 3364 | Calidad de la urea | [repair.diesellaptops.com](https://repair.diesellaptops.com/cummins-isx15-2013-2018-fault-codes-list/) |
| 4364 | Eficiencia del catalizador SCR | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |
| 5246 | Restricción por falla del sistema de urea | [rvtechlibrary.com](https://www.rvtechlibrary.com/engine/Cummins_Faultcodes.pdf) |

| FMI | Qué le pasa |
| --- | --- |
| 0 | por encima de lo normal, nivel más grave |
| 1 | por debajo de lo normal, nivel más grave |
| 2 | dato errático o incorrecto |
| 3 | voltaje alto o corto a positivo |
| 4 | voltaje bajo o corto a negativo |
| 5 | corriente baja o circuito abierto |
| 6 | corriente alta o circuito a tierra |
| 7 | el mecanismo no responde o está desajustado |
| 8 | frecuencia anormal |
| 9 | se actualiza a un ritmo anormal |
| 10 | cambia a un ritmo anormal |
| 11 | causa desconocida |
| 12 | dispositivo dañado |
| 13 | descalibrado |
| 14 | instrucciones especiales del fabricante |
| 15 | por encima de lo normal, nivel leve |
| 16 | por encima de lo normal, nivel moderado |
| 17 | por debajo de lo normal, nivel leve |
| 18 | por debajo de lo normal, nivel moderado |
| 19 | error en los datos de la red |
| 20 | dato desviado hacia arriba |
| 21 | dato desviado hacia abajo |
| 31 | la condición existe |

Los FMI salen de [content.helpme-codesys.com](https://content.helpme-codesys.com/en/libs/IoDrvJ1939/Current/API/Diagnosis/DMx/DTC/FMI.html).

## Suspensión

- **Ballesta:** las hojas de acero cargan el peso. Se revisan hojas, grapas en U, bujes y pasadores.
- **Bolsas de aire:** el aire carga el peso y una válvula mantiene la altura. Llevan amortiguadores hidráulicos, que controlan el rebote pero no cargan. Se revisan fugas, roces y altura.

## Intervalos del catálogo inicial

Los del motor son para empezar; la ficha de cada vehículo muestra los de su fabricante. **Faltan por validar con un taller.**

| Revisión | Intervalo | De dónde sale |
| --- | --- | --- |
| Aceite de motor, tractocamión | 25.000 km o 180 días | Por debajo de lo que piden Cummins, Mack y PACCAR |
| Aceite de motor, camión o bus | 10.000 km o 180 días | Supuesto nuestro: no se encontró el plan de Chevrolet para la serie N |
| Aceite de caja | 95.000 km o 1 año | [Eaton](https://www.eaton.com.cn/cn/zh-cn/products/transmissions/lubricants/eaton-transmission-and-clutch-lubrication-specifications.html), mineral. Con sintético, hasta 800.000 km en carretera |
| Aceite de diferencial | 160.000 km o 1 año | [Prevost](https://techpub.prevostcar.com/content/media/18816/view), mineral. Con sintético, hasta 800.000 km en carretera |
| Refrigerante | 400.000 km o 4 años | [Cummins X15](https://mart.cummins.com/imagelibrary/data/assetfiles/0059609.pdf) |
| Válvulas | 800.000 km | Cummins X15. Mack y PACCAR piden la primera mucho antes: vea la tabla de motores |
| Bujías, gas o gasolina | 1.500 horas | [Cummins L9N](https://www.cummins.com/es-la/engines/products/l9n-2018), motor a gas de la misma familia |
| Requinteo de ruedas | 100 km después del cambio | Las fuentes piden entre 80 y 160 km |
| Requinteo de grapas | 800 km después del cambio | International pide a los 1.600 km y luego cada 58.000 |
| Las demás | Ver el catálogo | Supuestos nuestros, sin fuente |
