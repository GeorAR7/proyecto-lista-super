:- encoding(utf8).
% =========================================================
%  Ampliación 3 — Planeador de menús con presupuesto
%  Búsqueda combinatoria recursiva con backtracking.
% =========================================================

%! combinacion(+N, +Lista, -Comb) is nondet.
%  Combinaciones de N elementos de Lista, sin repetir y sin permutaciones.
combinacion(0, _, []).
combinacion(N, [X|Xs], [X|Ys]) :- N > 0, N1 is N - 1, combinacion(N1, Xs, Ys).
combinacion(N, [_|Xs], Ys)     :- N > 0, combinacion(N, Xs, Ys).

%! menu_valido(+N, +Presupuesto, -Menu, -Costo) is nondet.
%  Menu = N recetas distintas cuya compra (con la despensa actual) cuesta Costo =< Presupuesto.
menu_valido(N, Presupuesto, Menu, Costo) :-
    findall(R, receta(R), Recetas),
    combinacion(N, Recetas, Menu),
    costo_compra_para(Menu, Costo),
    Costo =< Presupuesto.

%! generar_menus(+N, +Presupuesto, +Max, -Resultados) is det.
%  Resultados = [menu(Recetas, Costo), ...] por Costo ascendente (desempate alfabético),
%  a lo más Max elementos. [] si ninguno cabe. Lanza error_usuario/1 si los datos son inválidos.
generar_menus(N, Presupuesto, Max, Resultados) :-
    validar_planeacion(N, Presupuesto, Max),
    findall(Costo-Menu, menu_valido(N, Presupuesto, Menu, Costo), Pares),
    msort(Pares, Ordenados),
    primeros(Max, Ordenados, Mejores),
    findall(menu(M, C), member(C-M, Mejores), Resultados).

% primeros(+Max, +Lista, -Prefijo): los primeros Max elementos (o todos si hay menos).
primeros(0, _, []) :- !.
primeros(_, [], []) :- !.
primeros(K, [X|Xs], [X|Ys]) :- K1 is K - 1, primeros(K1, Xs, Ys).

validar_planeacion(N, Presupuesto, Max) :-
    aggregate_all(count, receta(_), Total),
    (   integer(N), between(1, Total, N) -> true
    ;   format(string(M), "El número de recetas debe ser un entero entre 1 y ~w", [Total]),
        throw(error_usuario(M))
    ),
    (   number(Presupuesto), Presupuesto >= 0 -> true
    ;   throw(error_usuario("El presupuesto debe ser un número mayor o igual a 0"))
    ),
    (   integer(Max), between(1, 200, Max) -> true
    ;   throw(error_usuario("El máximo de resultados debe ser un entero entre 1 y 200"))
    ).
