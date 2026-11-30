:- encoding(utf8).
% Pruebas plunit. Uso: swipl -g run_tests -t halt tests/pruebas.pl
% Las pruebas usan datos/estado_pruebas.pl: nunca tocan datos/estado.pl.
% Cada prueba arranca y termina con reiniciar_estado; el archivo se borra al salir.

:- ensure_loaded('../lista_super').
:- use_module(library(plunit)).

:- usar_archivo_estado('datos/estado_pruebas.pl').
:- at_halt(borrar_estado_pruebas).

borrar_estado_pruebas :-
    ruta_estado_actual(F),
    (   exists_file(F) -> delete_file(F) ; true ).

% ---------- Fase 1: reglas del preproyecto ----------
:- begin_tests(reglas).

test(lista_compras, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    lista_compras(L),
    assertion(L == [arroz-250, carne-500, cebolla-2, cilantro-1, jitomate-3, limon-3, tortilla-8]).

test(disponible_cebolla, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    disponible(cebolla, D), assertion(D == 1).

test(disponible_carne, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    disponible(carne, D), assertion(D == 0).

test(puede_preparar, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    findall(R, puede_preparar(R), L0), sort(L0, L),
    assertion(L == [pasta_con_queso]).

test(casi_puede, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    findall(R-P, casi_puede(R, P), L0), sort(L0, L),
    assertion(L == [huevos_a_la_mexicana-jitomate, licuado_de_platano-platano]).

test(receta_cuenta, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    aggregate_all(count, receta(_), N), assertion(N == 10).

:- end_tests(reglas).

% ---------- Fase 2: presentaciones y mejor compra ----------
:- begin_tests(compras).

test(costo_total, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    costo_total(T), assertion(T =:= 162).

test(carne_1200, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    mejor_compra(carne, 1200, _, C), assertion(C =:= 275).

test(carne_1200_sobrante, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    sobrante(carne, 1200, S), assertion(S =:= 300).

test(carne_500, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    mejor_compra(carne, 500, Pk, 95),
    assertion(Pk == [paquete('paquete 500 g', 500, 95, 1)]).

test(otros_costos, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    mejor_compra(tortilla, 8, _, 6),
    mejor_compra(jitomate, 3, _, 15),
    mejor_compra(arroz, 250, _, 18).

test(presentaciones_orden, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    presentaciones(carne, L),
    assertion(L == [pres('paquete 1 kg', 1000, 180), pres('paquete 500 g', 500, 95)]).

test(costo_por_producto, [nondet, setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    costo(limon, C), assertion(C =:= 6).

:- end_tests(compras).

% ---------- Fase 3: planeador de menús ----------
:- begin_tests(planeador).

ascendente([]).
ascendente([_]).
ascendente([menu(_, A), menu(B, C)|T]) :- A =< C, ascendente([menu(B, C)|T]).

test(combinacion) :-
    findall(C, combinacion(2, [a,b,c], C), L),
    assertion(L == [[a,b],[a,c],[b,c]]).

test(todos_los_menus_de_3, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    generar_menus(3, 100000, 200, R),
    assertion(length(R, 120)),
    assertion(ascendente(R)).

test(presupuesto_150, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    generar_menus(3, 150, 200, R),
    assertion(R \== []),
    forall(member(menu(Rs, C), R),
           ( assertion(length(Rs, 3)), assertion(is_set(Rs)), assertion(C =< 150) )).

test(presupuesto_cero, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    generar_menus(1, 0, 10, R),
    assertion(R == [menu([pasta_con_queso], 0)]).

test(n_invalido, [throws(error_usuario(_)), setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    generar_menus(0, 100, 10, _).

test(max_respeta_limite, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    generar_menus(2, 100000, 5, R), assertion(length(R, 5)).

:- end_tests(planeador).

% ---------- Fase 4: despensa dinámica y persistencia ----------
:- begin_tests(acciones).

test(agregar_carne, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(carne, 500),
    disponible(carne, D), assertion(D == 500),
    lista_compras(L), assertion(\+ memberchk(carne-_, L)).

test(agregar_suma, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(tortilla, 5),
    disponible(tortilla, D), assertion(D == 15),
    aggregate_all(count, despensa(tortilla, _), N), assertion(N == 1).

test(consumir_parcial, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    consumir(tortilla, 4),
    disponible(tortilla, D), assertion(D == 6).

test(consumir_todo, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    consumir(tortilla, 10),
    assertion(\+ despensa(tortilla, _)).

test(consumir_sin_existencia, [throws(error_usuario(_)), setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    consumir(carne, 1).

test(cocinar_pasta, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    cocinar(pasta_con_queso),
    disponible(pasta, P), assertion(P == 300),
    disponible(queso, Q), assertion(Q == 50),
    disponible(leche, L), assertion(L == 750).

test(cocinar_tacos, [throws(error_usuario(_)), setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    cocinar(tacos).

test(cocinar_quita_del_menu, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_menu(pasta_con_queso),
    cocinar(pasta_con_queso),
    assertion(\+ menu(pasta_con_queso)).

test(producto_desconocido, [throws(error_usuario(_)), setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(unicornio, 1).

test(cantidad_invalida, [throws(error_usuario(_)), setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(arroz, 0).

test(reemplazar_menu, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    reemplazar_menu([ensalada]),
    menu_actual(M), assertion(M == [ensalada]).

test(agregar_menu_sin_duplicar, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_menu(tacos),
    aggregate_all(count, menu(tacos), N), assertion(N == 1).

test(persistencia, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(arroz, 100),
    cargar_estado,
    disponible(arroz, D), assertion(D == 100).

test(reiniciar_vuelve_al_inicial, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    agregar_despensa(arroz, 100),
    reiniciar,
    disponible(arroz, D), assertion(D == 0),
    lista_compras(L), assertion(L == [arroz-250, carne-500, cebolla-2, cilantro-1, jitomate-3, limon-3, tortilla-8]).

:- end_tests(acciones).

% ---------- Texto de cantidades (plural y abreviaturas) ----------
:- begin_tests(cantidad_texto).

test(plural_pieza)    :- cantidad_texto(jitomate, 2, T), assertion(T == "2 piezas de jitomate").
test(singular_pieza)  :- cantidad_texto(cebolla, 1, T),  assertion(T == "1 pieza de cebolla").
test(gramos)          :- cantidad_texto(arroz, 250, T),  assertion(T == "250 g de arroz").
test(mililitros)      :- cantidad_texto(aceite, 30, T),  assertion(T == "30 ml de aceite").
test(singular_manojo) :- cantidad_texto(cilantro, 1, T), assertion(T == "1 manojo de cilantro").
test(plural_rebanada) :- cantidad_texto(pan, 8, T),      assertion(T == "8 rebanadas de pan").
test(abreviatura_sin_plural) :- cantidad_texto(queso, 1, T), assertion(T == "1 g de queso").

:- end_tests(cantidad_texto).
