:- encoding(utf8).
% =========================================================
%  Ampliación 2 — Presentaciones comerciales y mejor compra
%  Recursión explícita + backtracking con between/3.
% =========================================================

%! presentaciones(+P, -Lista) is det.
%  Lista = [pres(Descripcion, Contenido, Precio), ...] ordenada por Contenido descendente.
presentaciones(P, Lista) :-
    findall(pres(D, Co, Pr), presentacion(P, D, Co, Pr), L0),
    sort(2, @>=, L0, Lista).

% cubrir(+Restante, +Presentaciones, -Seleccion, -Costo) is nondet.
% Enumera por backtracking cuántos paquetes de cada presentación comprar
% para cubrir al menos Restante. Seleccion = [paquete(D, Co, Pr, N), ...].
cubrir(Restante, Ps, Sel, 0) :-                     % ya cubierto: todo lo demás es 0
    Restante =< 0, !,
    maplist(sin_paquetes, Ps, Sel).
cubrir(Restante, [pres(D, Co, Pr)], [paquete(D, Co, Pr, N)], Costo) :-   % caso base
    !,
    N is max(0, ceiling(Restante / Co)),
    Costo is N * Pr.
cubrir(Restante, [pres(D, Co, Pr)|Ps], [paquete(D, Co, Pr, N)|Sel], Costo) :-  % caso recursivo
    Max is ceiling(Restante / Co),
    between(0, Max, N),
    Restante1 is Restante - N * Co,
    cubrir(Restante1, Ps, Sel, Costo1),
    Costo is N * Pr + Costo1.

sin_paquetes(pres(D, Co, Pr), paquete(D, Co, Pr, 0)).

% contenido_total(+Seleccion, -Total): unidades compradas en total.
contenido_total(Sel, Total) :-
    aggregate_all(sum(N * Co), member(paquete(_, Co, _, N), Sel), Total).

%! mejor_compra(+P, +Cantidad, -Paquetes, -Costo) is semidet.
%  Combinación de presentaciones de menor costo que cubre Cantidad de P;
%  en empate, la de menor sobrante. Paquetes solo incluye N > 0.
%  Falla si P no tiene presentaciones.
mejor_compra(P, Cantidad, Paquetes, Costo) :-
    presentaciones(P, Ps), Ps \== [],
    findall(k(C, S)-Sel,
            ( cubrir(Cantidad, Ps, Sel, C),
              contenido_total(Sel, T), S is T - Cantidad ),
            Opciones),
    keysort(Opciones, [k(Costo, _)-Mejor|_]),
    exclude(paquete_vacio, Mejor, Paquetes).

paquete_vacio(paquete(_, _, _, 0)).

%! sobrante(+P, +Cantidad, -Sobrante) is semidet.
%  Contenido total de la mejor compra menos Cantidad.
sobrante(P, Cantidad, Sobrante) :-
    mejor_compra(P, Cantidad, Paquetes, _),
    contenido_total(Paquetes, T),
    Sobrante is T - Cantidad.
