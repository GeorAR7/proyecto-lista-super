:- encoding(utf8).
% =========================================================
%  Reglas de inferencia (preproyecto, parametrizadas por menú)
% =========================================================

% ---------- Reglas del preproyecto ----------

%! receta(?R) is nondet.
%  Recetas conocidas, sin repetir y en orden alfabético.
receta(R) :- setof(R0, P^C^necesita(R0, P, C), L), member(R, L).

%! disponible(+P, -D) is det.
%  Cantidad de P en la despensa; 0 si no hay.
disponible(P, D) :- despensa(P, D), !.
disponible(_, 0).

%! falta(?R, ?P, -C) is nondet.
%  Para preparar UNA vez la receta R faltan C unidades de P.
falta(R, P, C) :-
    necesita(R, P, Q), disponible(P, D), Q > D, C is Q - D.

%! puede_preparar(?R) is nondet.
%  Hay suficiente de todos los ingredientes de R.
puede_preparar(R) :-
    receta(R),
    forall(necesita(R, P, Q), (disponible(P, D), D >= Q)).

%! usa(?P, ?R) is nondet.
%  La receta R usa el producto P.
usa(P, R) :- necesita(R, P, _).

%! casi_puede(?R, ?P) is nondet.
%  R no se puede preparar, pero solo le falta el producto P.
casi_puede(R, P) :-
    receta(R), \+ puede_preparar(R),
    findall(P0, falta(R, P0, _), [P]).

%! cantidad_texto(+P, +Cantidad, -Texto) is det.
%  Texto legible de una cantidad de P, con abreviatura o plural:
%  "250 g de arroz", "30 ml de aceite", "1 pieza de cebolla", "2 piezas de jitomate".
cantidad_texto(P, Cantidad, Texto) :-
    producto(P, Unidad, _),
    unidad_texto(Unidad, Cantidad, U),
    format(string(Texto), "~w ~w de ~w", [Cantidad, U, P]).

abreviatura(gramo, g).
abreviatura(mililitro, ml).

% unidad_texto(+Unidad, +Cantidad, -Texto): abreviatura (sin plural) o singular/plural.
unidad_texto(Unidad, _, Abrev) :- abreviatura(Unidad, Abrev), !.
unidad_texto(Unidad, 1, Unidad) :- !.
unidad_texto(Unidad, _, Plural) :- atom_concat(Unidad, s, Plural).

% ---------- Reglas parametrizadas por menú ----------

%! requerido(+Menu:list, ?P, -Total) is nondet.
%  Total de P que piden las recetas de Menu (cada P una vez, orden alfabético).
requerido(Menu, P, Total) :-
    setof(P0, R^C^(member(R, Menu), necesita(R, P0, C)), Ps),
    member(P, Ps),
    aggregate_all(sum(C), (member(R, Menu), necesita(R, P, C)), Total).

%! comprar_para(+Menu:list, ?P, -Cantidad) is nondet.
%  Para Menu hay que comprar Cantidad de P (lo requerido menos lo disponible).
comprar_para(Menu, P, Cantidad) :-
    requerido(Menu, P, Total), disponible(P, D), Total > D, Cantidad is Total - D.

%! lista_compras_para(+Menu:list, -Lista) is det.
%  Lista = [P-C, ...] en orden alfabético; [] si no falta nada.
lista_compras_para(Menu, Lista) :- findall(P-C, comprar_para(Menu, P, C), Lista).

%! costo_compra_para(+Menu:list, -Costo) is det.
%  Suma del costo de la mejor compra de cada producto faltante; 0 si no falta nada.
costo_compra_para(Menu, Costo) :-
    lista_compras_para(Menu, Lista),
    aggregate_all(sum(X), (member(P-C, Lista), mejor_compra(P, C, _, X)), Costo).

% ---------- Reglas del preproyecto sobre el menú actual ----------

%! menu_actual(-L) is det.
%  Recetas del menú actual.
menu_actual(L) :- findall(R, menu(R), L).

%! requerido_menu(?P, -T) is nondet.
%  Total de P que pide el menú actual.
requerido_menu(P, T) :- menu_actual(M), requerido(M, P, T).

%! comprar(?P, -C) is nondet.
%  Para el menú actual hay que comprar C de P.
comprar(P, C) :- menu_actual(M), comprar_para(M, P, C).

%! lista_compras(-L) is det.
%  Lista de compras del menú actual: [P-C, ...].
lista_compras(L) :- menu_actual(M), lista_compras_para(M, L).

%! costo(?P, -Costo) is nondet.
%  Costo de comprar lo que falta de P (mejor combinación de presentaciones).
costo(P, Costo) :- comprar(P, C), mejor_compra(P, C, _, Costo).

%! costo_total(-T) is det.
%  Costo total de la lista de compras del menú actual.
costo_total(T) :- menu_actual(M), costo_compra_para(M, T).

%! comprar_en_pasillo(?Pasillo, ?P, -C) is nondet.
%  Lista de compras agrupada por pasillo.
comprar_en_pasillo(Pa, P, C) :- comprar(P, C), producto(P, _, Pa).
