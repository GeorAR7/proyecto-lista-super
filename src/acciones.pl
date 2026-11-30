:- encoding(utf8).
% =========================================================
%  Ampliación 1 — Despensa dinámica (assert/retract)
%  Cada acción valida TODO antes de modificar y guarda el estado al tener éxito.
%  Los errores se lanzan como error_usuario(Mensaje) con Mensaje string en español.
% =========================================================

% ---------- Validaciones ----------

validar_producto(P) :-
    (   atom(P), producto(P, _, _) -> true
    ;   format(string(M), "Producto desconocido: ~w", [P]), throw(error_usuario(M))
    ).

validar_receta(R) :-
    (   atom(R), receta(R) -> true
    ;   format(string(M), "Receta desconocida: ~w", [R]), throw(error_usuario(M))
    ).

validar_cantidad(C) :-
    (   integer(C), C > 0 -> true
    ;   format(string(M), "La cantidad debe ser un entero mayor que 0 (se recibió ~w)", [C]),
        throw(error_usuario(M))
    ).

% quitar_cantidad(+P, +C): resta C de la despensa; si queda 0, retracta el hecho.
% Supone que hay al menos C (lo verifica quien llama).
quitar_cantidad(P, C) :-
    retract(despensa(P, D)),
    Resto is D - C,
    (   Resto > 0 -> assertz(despensa(P, Resto)) ; true ).

% ---------- Acciones públicas ----------

%! agregar_despensa(+P, +Cantidad) is det.
%  Suma Cantidad de P a la despensa (un solo hecho por producto).
agregar_despensa(P, Cantidad) :-
    validar_producto(P), validar_cantidad(Cantidad),
    (   retract(despensa(P, D0)) -> D is D0 + Cantidad ; D = Cantidad ),
    assertz(despensa(P, D)),
    guardar_estado.

%! consumir(+P, +Cantidad) is det.
%  Resta Cantidad de P; error si no hay suficiente.
consumir(P, Cantidad) :-
    validar_producto(P), validar_cantidad(Cantidad),
    disponible(P, D),
    (   D >= Cantidad -> true
    ;   format(string(M), "No hay suficiente ~w: hay ~w y se pidieron ~w", [P, D, Cantidad]),
        throw(error_usuario(M))
    ),
    quitar_cantidad(P, Cantidad),
    guardar_estado.

%! eliminar_producto(+P) is det.
%  Quita P de la despensa (si no está, no hace nada).
eliminar_producto(P) :-
    validar_producto(P),
    retractall(despensa(P, _)),
    guardar_estado.

%! agregar_menu(+R) is det.
%  Agrega la receta R al menú sin duplicarla.
agregar_menu(R) :-
    validar_receta(R),
    (   menu(R) -> true ; assertz(menu(R)) ),
    guardar_estado.

%! quitar_menu(+R) is det.
%  Quita R del menú (si no estaba, no hace nada).
quitar_menu(R) :-
    validar_receta(R),
    retractall(menu(R)),
    guardar_estado.

%! reemplazar_menu(+ListaRecetas) is det.
%  El menú pasa a ser exactamente ListaRecetas (sin duplicados); todas deben existir.
reemplazar_menu(Lista) :-
    (   is_list(Lista) -> true
    ;   throw(error_usuario("Se esperaba una lista de recetas"))
    ),
    maplist(validar_receta, Lista),
    list_to_set(Lista, SinRepetir),
    retractall(menu(_)),
    forall(member(R, SinRepetir), assertz(menu(R))),
    guardar_estado.

%! cocinar(+R) is det.
%  Consume los ingredientes de R y la quita del menú; error si no se puede preparar.
cocinar(R) :-
    validar_receta(R),
    (   puede_preparar(R) -> true
    ;   findall(P, falta(R, P, _), Faltan),
        atomic_list_concat(Faltan, ', ', Texto),
        format(string(M), "No se puede preparar ~w; falta: ~w", [R, Texto]),
        throw(error_usuario(M))
    ),
    findall(P-Q, necesita(R, P, Q), Ingredientes),
    consumir_ingredientes(Ingredientes),
    retractall(menu(R)),
    guardar_estado.

%! consumir_ingredientes(+Lista) is det.
%  Recursión sobre [P-Q, ...]: resta cada ingrediente de la despensa.
consumir_ingredientes([]).
consumir_ingredientes([P-Q|Resto]) :-
    quitar_cantidad(P, Q),
    consumir_ingredientes(Resto).

%! reiniciar is det.
%  Vuelve al estado inicial de fábrica.
reiniciar :- reiniciar_estado.
