:- encoding(utf8).
% =========================================================
%  Estado dinámico: despensa/2 y menu/1 + persistencia
% =========================================================

:- dynamic despensa/2.   % despensa(Producto, Cantidad) — a lo más un hecho por producto, Cantidad > 0
:- dynamic menu/1.       % menu(Receta)                 — sin duplicados

:- dynamic archivo_estado/1.  % archivo_estado(RutaRelativa) — archivo del estado actual
archivo_estado('datos/estado.pl').

%! usar_archivo_estado(+Relativa) is det.
%  Cambia el archivo donde se guarda/carga el estado actual (p. ej. para pruebas).
usar_archivo_estado(Relativa) :-
    retractall(archivo_estado(_)),
    assertz(archivo_estado(Relativa)).

%! ruta_proyecto(+Relativa, -Ruta) is det.
%  Ruta absoluta de Relativa respecto a la raíz del proyecto (no al cwd).
ruta_proyecto(Relativa, Ruta) :-
    source_file(ruta_proyecto(_, _), Fuente),
    file_directory_name(Fuente, Src),
    file_directory_name(Src, Raiz),
    directory_file_path(Raiz, Relativa, Ruta).

% ruta_estado_actual(-Ruta): ruta absoluta del archivo de estado en uso.
ruta_estado_actual(Ruta) :- archivo_estado(Rel), ruta_proyecto(Rel, Ruta).

%! cargar_estado is det.
%  Carga el archivo de estado actual si existe; si no, datos/estado_inicial.pl.
cargar_estado :-
    ruta_estado_actual(Actual),
    (   exists_file(Actual) -> Archivo = Actual
    ;   ruta_proyecto('datos/estado_inicial.pl', Archivo)
    ),
    retractall(despensa(_, _)),
    retractall(menu(_)),
    setup_call_cleanup(open(Archivo, read, S, [encoding(utf8)]),
                       leer_hechos(S),
                       close(S)).

% leer_hechos(+Stream): assertz solo de despensa/2 y menu/1; ignora todo lo demás.
leer_hechos(S) :-
    read_term(S, T, []),
    (   T == end_of_file -> true
    ;   (   T = despensa(P, C) -> assertz(despensa(P, C))
        ;   T = menu(R)        -> assertz(menu(R))
        ;   true
        ),
        leer_hechos(S)
    ).

%! guardar_estado is det.
%  Escribe despensa/2 y menu/1 en el archivo de estado actual.
guardar_estado :-
    ruta_estado_actual(Archivo),
    setup_call_cleanup(open(Archivo, write, S, [encoding(utf8)]),
                       escribir_hechos(S),
                       close(S)).

escribir_hechos(S) :-
    format(S, ":- encoding(utf8).~n% Estado actual (generado automáticamente).~n~n", []),
    forall(despensa(P, C), portray_clause(S, despensa(P, C))),
    forall(menu(R), portray_clause(S, menu(R))).

%! reiniciar_estado is det.
%  Borra el archivo de estado actual si existe y carga el estado inicial.
reiniciar_estado :-
    ruta_estado_actual(Archivo),
    (   exists_file(Archivo) -> delete_file(Archivo) ; true ),
    cargar_estado.
