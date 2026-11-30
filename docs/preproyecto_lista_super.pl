:- encoding(utf8).
% =========================================================
%  Sistema experto: lista del súper (paradigma lógico)
% =========================================================

% ---------- HECHOS ----------
% producto(Nombre, Unidad, PrecioPorUnidad, Pasillo).
producto(tortilla,  pieza, 0.5,  panaderia).
producto(carne,     gramo, 0.18, carnes).
producto(cebolla,   pieza, 6,    frutas_verduras).
producto(cilantro,  manojo, 10,  frutas_verduras).
producto(limon,     pieza, 2,    frutas_verduras).
producto(jitomate,  pieza, 5,    frutas_verduras).
producto(huevo,     pieza, 3,    lacteos).
producto(leche,     litro, 28,   lacteos).
producto(queso,     gramo, 0.15, lacteos).
producto(pasta,     gramo, 0.04, abarrotes).
producto(arroz,     gramo, 0.03, abarrotes).
producto(aceite,    litro, 45,   abarrotes).

% necesita(Receta, Producto, Cantidad).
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
necesita(pasta_con_queso, leche, 1).

necesita(arroz_rojo, arroz, 250).
necesita(arroz_rojo, jitomate, 2).
necesita(arroz_rojo, cebolla, 1).
necesita(arroz_rojo, aceite, 1).

% despensa(Producto, CantidadDisponible).
despensa(tortilla, 10).
despensa(cebolla, 1).
despensa(huevo, 6).
despensa(jitomate, 1).
despensa(pasta, 500).
despensa(queso, 200).
despensa(leche, 1).
despensa(aceite, 1).

% menu(Receta): recetas planeadas para la semana.
menu(tacos).
menu(huevos_a_la_mexicana).
menu(arroz_rojo).

% ---------- REGLAS ----------
receta(R) :- setof(R0, P^C^necesita(R0, P, C), L), member(R, L).

% Cantidad disponible (0 si no hay en la despensa).
disponible(P, D) :- despensa(P, D), !.
disponible(_, 0).

% Lo que falta de cada producto para UNA receta.
falta(R, P, C) :-
    necesita(R, P, Q), disponible(P, D), Q > D, C is Q - D.

% Se puede preparar si hay suficiente de todos sus productos.
puede_preparar(R) :-
    receta(R),
    forall(necesita(R, P, Q), (disponible(P, D), D >= Q)).

% Total requerido de un producto sumando todas las recetas del menú.
requerido_menu(P, T) :-
    setof(P0, R^C^(menu(R), necesita(R, P0, C)), Ps), member(P, Ps),
    aggregate_all(sum(C), (menu(R), necesita(R, P, C)), T).

% Producto que hay que comprar para el menú y cuánto.
comprar(P, C) :-
    requerido_menu(P, T), disponible(P, D), T > D, C is T - D.

% Lista completa de compras: [Producto-Cantidad, ...].
lista_compras(L) :- findall(P-C, comprar(P, C), L).

% Costo de un producto en la lista y costo total.
costo(P, Costo) :- comprar(P, C), producto(P, _, Precio, _), Costo is C * Precio.
costo_total(T) :- aggregate_all(sum(X), costo(_, X), T).

% Lista agrupada por pasillo.
comprar_en_pasillo(Pasillo, P, C) :- comprar(P, C), producto(P, _, _, Pasillo).

% Recetas que usan un producto.
usa(P, R) :- necesita(R, P, _).

% Recetas que se podrían preparar si se compra un solo producto.
casi_puede(R, P) :-
    receta(R), \+ puede_preparar(R),
    findall(P0, falta(R, P0, _), [P]).
