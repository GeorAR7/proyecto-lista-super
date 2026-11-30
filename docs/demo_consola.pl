:- encoding(utf8).
% =========================================================
%  Demostración en consola para el artículo.
%  Uso (desde la raíz del proyecto):
%    swipl -g demo -t halt docs/demo_consola.pl > docs/resultados_consola.txt
%  Usa su propio archivo de estado (datos/estado_demo.pl) y lo borra al final,
%  así que no toca datos/estado.pl.
% =========================================================

:- ensure_loaded('../lista_super').
:- use_module(library(pprint)).

%! demo is det.
%  Ejecuta las consultas de demostración partiendo del estado inicial.
demo :-
    set_stream(user_output, encoding(utf8)),
    usar_archivo_estado('datos/estado_demo.pl'),
    reiniciar_estado,
    current_prolog_flag(version_data, swi(Ma, Mi, Pa, _)),
    format("% Sistema experto: lista del súper — salida real de consola~n"),
    format("% SWI-Prolog ~w.~w.~w · estado inicial (datos/estado_inicial.pl)~n", [Ma, Mi, Pa]),

    seccion("1. Lista de compras del menú actual"),
    mostrar("lista_compras(L)", lista_compras(L1), ['L'=L1]),

    seccion("2. Costo total (paquetes completos)"),
    mostrar("costo_total(T)", costo_total(T2), ['T'=T2]),

    seccion("3. Compras en el pasillo de frutas y verduras (todas las soluciones)"),
    mostrar("comprar_en_pasillo(frutas_verduras, P, C)",
            comprar_en_pasillo(frutas_verduras, P3, C3), ['P'=P3, 'C'=C3]),

    seccion("4. Mejor compra de 1200 g de carne"),
    mostrar("mejor_compra(carne, 1200, Pk, C)", mejor_compra(carne, 1200, Pk4, C4), ['Pk'=Pk4, 'C'=C4]),

    seccion("5. Sugerencias"),
    mostrar("puede_preparar(R)", puede_preparar(R5), ['R'=R5]),
    mostrar("casi_puede(R, P)", casi_puede(R5b, P5), ['R'=R5b, 'P'=P5]),

    seccion("6. Planeador: menús de 3 recetas con presupuesto de $150 (máx. 5)"),
    mostrar("generar_menus(3, 150, 5, R)", generar_menus(3, 150, 5, R6), ['R'=R6]),

    seccion("7. Base dinámica: agregar 500 g de carne a la despensa"),
    mostrar("agregar_despensa(carne, 500)", agregar_despensa(carne, 500), []),
    mostrar("lista_compras(L)", lista_compras(L7), ['L'=L7]),
    mostrar("costo_total(T)", costo_total(T7), ['T'=T7]),

    seccion("8. Base dinámica: cocinar pasta con queso"),
    mostrar("cocinar(pasta_con_queso)", cocinar(pasta_con_queso), []),
    mostrar("disponible(pasta, D)", disponible(pasta, D8a), ['D'=D8a]),
    mostrar("disponible(queso, D)", disponible(queso, D8b), ['D'=D8b]),
    mostrar("disponible(leche, D)", disponible(leche, D8c), ['D'=D8c]),

    % Restaurar: borrar el archivo de la demo y volver al estado inicial en memoria.
    reiniciar_estado,
    ruta_estado_actual(F),
    (   exists_file(F) -> delete_file(F) ; true ),
    format("~n% Estado inicial restaurado.~n").

seccion(Titulo) :- format("~n% ---------- ~s ----------~n", [Titulo]).

% mostrar(+Texto, :Meta, +Vars): imprime la consulta y todas sus soluciones
% al estilo del intérprete (Vars = ['Nombre'=Variable, ...]).
mostrar(Texto, Meta, Vars) :-
    format("?- ~s.~n", [Texto]),
    findall(Vars, Meta, Sols),
    (   Sols == []        -> format("false.~n")
    ;   Vars == []        -> format("true.~n")
    ;   imprimir_soluciones(Sols)
    ).

imprimir_soluciones([S]) :- !, imprimir_vars(S), format(".~n").
imprimir_soluciones([S|Ss]) :- imprimir_vars(S), format(" ;~n"), imprimir_soluciones(Ss).

imprimir_vars(Vs) :-
    findall(Txt, ( member(N=V, Vs), valor_texto(N, V, Txt) ), Txts),
    atomic_list_concat(Txts, ',\n', Linea),
    format("~w", [Linea]).

% valor_texto(+Nombre, +Valor, -Texto): "N = Valor", partiendo listas largas en varias líneas.
valor_texto(N, V, Txt) :-
    with_output_to(string(S), print_term(V, [right_margin(90), output(current_output)])),
    format(string(Txt), "~w = ~s", [N, S]).
