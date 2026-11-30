:- encoding(utf8).
% =========================================================
%  Base de conocimiento ESTÁTICA
%  producto/3, presentacion/4, necesita/3
% =========================================================

%! producto(?Nombre, ?Unidad, ?Pasillo) is nondet.
%  Catálogo de productos: unidad de medida y pasillo del súper.
producto(tortilla,  pieza,     panaderia).
producto(carne,     gramo,     carnes).
producto(cebolla,   pieza,     frutas_verduras).
producto(cilantro,  manojo,    frutas_verduras).
producto(limon,     pieza,     frutas_verduras).
producto(jitomate,  pieza,     frutas_verduras).
producto(huevo,     pieza,     lacteos).
producto(leche,     mililitro, lacteos).
producto(queso,     gramo,     lacteos).
producto(pasta,     gramo,     abarrotes).
producto(arroz,     gramo,     abarrotes).
producto(aceite,    mililitro, abarrotes).
producto(frijol,    gramo,     abarrotes).
producto(pollo,     gramo,     carnes).
producto(papa,      pieza,     frutas_verduras).
producto(zanahoria, pieza,     frutas_verduras).
producto(lechuga,   pieza,     frutas_verduras).
producto(crema,     mililitro, lacteos).
producto(chile,     pieza,     frutas_verduras).
producto(pan,       rebanada,  panaderia).
producto(jamon,     gramo,     salchichoneria).
producto(platano,   pieza,     frutas_verduras).

%! presentacion(?Producto, ?Descripcion, ?Contenido, ?Precio) is nondet.
%  Presentación comercial: Contenido en la unidad del producto, Precio en pesos por paquete.
presentacion(tortilla,  'paquete 10 piezas',  10,   6).
presentacion(tortilla,  'paquete 30 piezas',  30,   15).
presentacion(carne,     'paquete 500 g',      500,  95).
presentacion(carne,     'paquete 1 kg',       1000, 180).
presentacion(cebolla,   'pieza',              1,    6).
presentacion(cilantro,  'manojo',             1,    10).
presentacion(limon,     'pieza',              1,    2).
presentacion(limon,     'bolsa 12 piezas',    12,   18).
presentacion(jitomate,  'pieza',              1,    5).
presentacion(jitomate,  'bolsa 6 piezas',     6,    25).
presentacion(huevo,     'docena',             12,   40).
presentacion(huevo,     'tapa 30 piezas',     30,   90).
presentacion(leche,     'litro',              1000, 28).
presentacion(queso,     'paquete 200 g',      200,  35).
presentacion(queso,     'paquete 400 g',      400,  60).
presentacion(pasta,     'paquete 200 g',      200,  12).
presentacion(pasta,     'paquete 500 g',      500,  22).
presentacion(arroz,     'bolsa 500 g',        500,  18).
presentacion(arroz,     'bolsa 1 kg',         1000, 30).
presentacion(aceite,    'botella 500 ml',     500,  30).
presentacion(aceite,    'botella 1 L',        1000, 45).
presentacion(frijol,    'bolsa 500 g',        500,  22).
presentacion(frijol,    'bolsa 1 kg',         1000, 40).
presentacion(pollo,     'paquete 500 g',      500,  60).
presentacion(pollo,     'paquete 1 kg',       1000, 110).
presentacion(papa,      'pieza',              1,    4).
presentacion(zanahoria, 'pieza',              1,    3).
presentacion(lechuga,   'pieza',              1,    15).
presentacion(crema,     'vaso 200 ml',        200,  20).
presentacion(crema,     'vaso 450 ml',        450,  38).
presentacion(chile,     'pieza',              1,    1).
presentacion(pan,       'bolsa 20 rebanadas', 20,   45).
presentacion(jamon,     'paquete 250 g',      250,  45).
presentacion(platano,   'pieza',              1,    3).

%! necesita(?Receta, ?Producto, ?Cantidad) is nondet.
%  Ingredientes de cada receta, en la unidad del producto.
necesita(tacos, tortilla, 12).
necesita(tacos, carne, 500).
necesita(tacos, cebolla, 1).
necesita(tacos, cilantro, 1).
necesita(tacos, limon, 3).

necesita(huevos_a_la_mexicana, huevo, 4).
necesita(huevos_a_la_mexicana, jitomate, 2).
necesita(huevos_a_la_mexicana, cebolla, 1).
necesita(huevos_a_la_mexicana, tortilla, 6).

necesita(pasta_con_queso, pasta, 200).
necesita(pasta_con_queso, queso, 150).
necesita(pasta_con_queso, leche, 250).

necesita(arroz_rojo, arroz, 250).
necesita(arroz_rojo, jitomate, 2).
necesita(arroz_rojo, cebolla, 1).
necesita(arroz_rojo, aceite, 30).

necesita(enfrijoladas, tortilla, 8).
necesita(enfrijoladas, frijol, 300).
necesita(enfrijoladas, queso, 100).
necesita(enfrijoladas, crema, 100).
necesita(enfrijoladas, cebolla, 1).

necesita(sopa_de_verduras, papa, 2).
necesita(sopa_de_verduras, zanahoria, 2).
necesita(sopa_de_verduras, jitomate, 2).
necesita(sopa_de_verduras, cebolla, 1).
necesita(sopa_de_verduras, aceite, 15).

necesita(pollo_en_salsa, pollo, 600).
necesita(pollo_en_salsa, jitomate, 3).
necesita(pollo_en_salsa, chile, 2).
necesita(pollo_en_salsa, cebolla, 1).
necesita(pollo_en_salsa, aceite, 30).

necesita(ensalada, lechuga, 1).
necesita(ensalada, jitomate, 2).
necesita(ensalada, zanahoria, 1).
necesita(ensalada, limon, 2).

necesita(sandwiches, pan, 8).
necesita(sandwiches, jamon, 200).
necesita(sandwiches, queso, 100).
necesita(sandwiches, jitomate, 1).

necesita(licuado_de_platano, leche, 500).
necesita(licuado_de_platano, platano, 2).
