:- encoding(utf8).
% =========================================================
%  Ampliación 6 — Servidor web (SWI-Prolog como motor de inferencia)
%  Uso: swipl servidor.pl   →  http://localhost:8080
%  El servidor solo traduce JSON <-> consultas; toda la lógica está en src/.
% =========================================================

:- ensure_loaded(lista_super).

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).
:- use_module(library(http/http_parameters)).

% ---------- Rutas ----------
:- http_handler(root(api/estado),            api_estado,       [method(get)]).
:- http_handler(root(api/catalogo),          api_catalogo,     [method(get)]).
:- http_handler(root(api/recetas),           api_recetas,      [method(get)]).
:- http_handler(root(api/lista),             api_lista,        [method(get)]).
:- http_handler(root(api/sugerencias),       api_sugerencias,  [method(get)]).
:- http_handler(root(api/despensa/agregar),  api_desp_agregar, [method(post)]).
:- http_handler(root(api/despensa/consumir), api_desp_consumir,[method(post)]).
:- http_handler(root(api/despensa/eliminar), api_desp_eliminar,[method(post)]).
:- http_handler(root(api/menu/agregar),      api_menu_agregar, [method(post)]).
:- http_handler(root(api/menu/quitar),       api_menu_quitar,  [method(post)]).
:- http_handler(root(api/menu/reemplazar),   api_menu_reemplazar, [method(post)]).
:- http_handler(root(api/cocinar),           api_cocinar,      [method(post)]).
:- http_handler(root(api/planear),           api_planear,      [method(post)]).
:- http_handler(root(api/reiniciar),         api_reiniciar,    [method(post)]).

%! iniciar_servidor is det.
%  Registra los archivos estáticos de web/ y escucha solo en localhost:8080.
iniciar_servidor :-
    ruta_web(Web),
    http_handler(root(.), servir_web(Web), [prefix]),
    http_server(http_dispatch, [port(localhost:8080)]),
    format("Servidor listo en http://localhost:8080  (escribe halt. para salir)~n").

% servir_web(+Dir, +Request): archivos de web/. http_reply_from_files/3 FALLA si el
% archivo no existe y lanza permission_error si la ruta sale de Dir: ambos → 404.
servir_web(Dir, Request) :-
    (   catch(http_reply_from_files(Dir, [indexes(['index.html'])], Request),
              error(permission_error(_, _, _), _), fail)
    ->  true
    ;   http_404([], Request)
    ).

ruta_web(Web) :-
    source_file(ruta_web(_), Fuente),
    file_directory_name(Fuente, Raiz),
    directory_file_path(Raiz, web, Web).

:- initialization(iniciar_servidor).

% ---------- Respuesta común ----------

% responder(?Consulta, :Meta, -Datos): ejecuta Meta una vez y responde JSON.
% error_usuario(M) → 400; cualquier otra excepción o fallo → 500.
responder(Consulta, Meta, Datos) :-
    catch(( once(Meta) -> R = ok ; R = fallo ), E, R = excepcion(E)),
    enviar(R, Consulta, Datos).

enviar(ok, Consulta, Datos) :-
    reply_json_dict(_{ok:true, consulta:Consulta, datos:Datos}).
enviar(fallo, _, _) :-
    reply_json_dict(_{ok:false, error:"La consulta no tuvo solución"}, [status(500)]).
enviar(excepcion(error_usuario(M)), _, _) :- !,
    reply_json_dict(_{ok:false, error:M}, [status(400)]).
enviar(excepcion(E), _, _) :-
    term_string(E, M),
    reply_json_dict(_{ok:false, error:M}, [status(500)]).

% ---------- Conversión segura de entradas (nunca se evalúa texto como término) ----------

leer_cuerpo(Request, Cuerpo) :-
    catch(http_read_json_dict(Request, C0), _,
          throw(error_usuario("El cuerpo debe ser JSON válido (Content-Type: application/json)"))),
    (   is_dict(C0) -> Cuerpo = C0
    ;   throw(error_usuario("El cuerpo debe ser un objeto JSON"))
    ).

campo(Cuerpo, Clave, Valor) :-
    (   get_dict(Clave, Cuerpo, Valor) -> true
    ;   format(string(M), "Falta el campo \"~w\"", [Clave]), throw(error_usuario(M))
    ).

% Solo se obtiene un átomo si coincide con un producto/receta existente (no se crean átomos nuevos).
texto_producto(S, P) :-
    (   string(S), producto(P, _, _), atom_string(P, S) -> true
    ;   format(string(M), "Producto desconocido: ~w", [S]), throw(error_usuario(M))
    ).

texto_receta(S, R) :-
    (   string(S), receta(R), atom_string(R, S) -> true
    ;   format(string(M), "Receta desconocida: ~w", [S]), throw(error_usuario(M))
    ).

entero_positivo(Clave, V) :-
    (   integer(V), V > 0 -> true
    ;   format(string(M), "\"~w\" debe ser un entero mayor que 0", [Clave]), throw(error_usuario(M))
    ).

campo_producto(Cuerpo, P)  :- campo(Cuerpo, producto, S), texto_producto(S, P).
campo_receta(Cuerpo, R)    :- campo(Cuerpo, receta, S), texto_receta(S, R).
campo_cantidad(Cuerpo, C)  :- campo(Cuerpo, cantidad, C), entero_positivo(cantidad, C).

% ---------- Construcción de datos (consultas a la base de conocimiento) ----------

bool(Meta, B) :- ( call(Meta) -> B = true ; B = false ).

datos_estado(_{despensa:Despensa, menu:Menu}) :-
    findall(P-C, despensa(P, C), L0), msort(L0, L),
    findall(_{producto:P, cantidad:C, unidad:U, pasillo:Pa, texto:T},
            ( member(P-C, L), producto(P, U, Pa), cantidad_texto(P, C, T) ), Despensa),
    menu_actual(Menu).

datos_menu(_{menu:Menu}) :- menu_actual(Menu).

datos_catalogo(_{productos:Productos}) :-
    setof(P, U^Pa^producto(P, U, Pa), Nombres),
    findall(_{nombre:P, unidad:U, pasillo:Pa, presentaciones:Ps},
            ( member(P, Nombres), producto(P, U, Pa),
              presentaciones(P, L),
              findall(_{descripcion:D, contenido:Co, precio:Pr}, member(pres(D, Co, Pr), L), Ps) ),
            Productos).

datos_recetas(_{recetas:Recetas}) :-
    findall(_{nombre:R, ingredientes:Ings, puede_preparar:Puede, faltantes:Faltan, en_menu:EnMenu},
            ( receta(R),
              findall(_{producto:P, cantidad:Q, unidad:U, texto:T},
                      ( necesita(R, P, Q), producto(P, U, _), cantidad_texto(P, Q, T) ), Ings),
              bool(puede_preparar(R), Puede),
              findall(_{producto:P, cantidad:Q, unidad:U, texto:T},
                      ( falta(R, P, Q), producto(P, U, _), cantidad_texto(P, Q, T) ), Faltan),
              bool(menu(R), EnMenu) ),
            Recetas).

datos_lista(_{pasillos:Pasillos, total:Total}) :-
    findall(Pa, comprar_en_pasillo(Pa, _, _), Pas0), sort(Pas0, Pas),
    findall(_{pasillo:Pa, productos:Prods},
            ( member(Pa, Pas),
              findall(_{producto:P, cantidad:C, unidad:U, texto:T, paquetes:Pks, costo:Costo},
                      ( comprar_en_pasillo(Pa, P, C), producto(P, U, _), cantidad_texto(P, C, T),
                        mejor_compra(P, C, Paquetes, Costo),
                        findall(_{descripcion:D, contenido:Co, precio:Pr, n:N},
                                member(paquete(D, Co, Pr, N), Paquetes), Pks) ),
                      Prods) ),
            Pasillos),
    costo_total(Total).

datos_sugerencias(_{puede_preparar:Puede, casi_puede:Casi}) :-
    findall(R, puede_preparar(R), Puede),
    findall(_{receta:R, producto:P}, casi_puede(R, P), Casi).

% ---------- Handlers GET ----------

api_estado(_)      :- responder("despensa(P, C), menu(R)", datos_estado(D), D).
api_catalogo(_)    :- responder("producto(P, U, Pa), presentaciones(P, L)", datos_catalogo(D), D).
api_recetas(_)     :- responder("receta(R), necesita(R, P, Q), puede_preparar(R), falta(R, P, C)",
                                datos_recetas(D), D).
api_lista(_)       :- responder("comprar_en_pasillo(Pa, P, C), mejor_compra(P, C, Pk, Costo), costo_total(T)",
                                datos_lista(D), D).
api_sugerencias(_) :- responder("puede_preparar(R), casi_puede(R, P)", datos_sugerencias(D), D).

% ---------- Handlers POST ----------

api_desp_agregar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_producto(B, P), campo_cantidad(B, C),
                   agregar_despensa(P, C),
                   format(string(Q), "agregar_despensa(~q, ~q)", [P, C]),
                   datos_estado(D) ), D).

api_desp_consumir(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_producto(B, P), campo_cantidad(B, C),
                   consumir(P, C),
                   format(string(Q), "consumir(~q, ~q)", [P, C]),
                   datos_estado(D) ), D).

api_desp_eliminar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_producto(B, P),
                   eliminar_producto(P),
                   format(string(Q), "eliminar_producto(~q)", [P]),
                   datos_estado(D) ), D).

api_menu_agregar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_receta(B, R),
                   agregar_menu(R),
                   format(string(Q), "agregar_menu(~q)", [R]),
                   datos_menu(D) ), D).

api_menu_quitar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_receta(B, R),
                   quitar_menu(R),
                   format(string(Q), "quitar_menu(~q)", [R]),
                   datos_menu(D) ), D).

api_menu_reemplazar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo(B, recetas, Ss),
                   (   is_list(Ss) -> true
                   ;   throw(error_usuario("\"recetas\" debe ser una lista"))
                   ),
                   maplist(texto_receta, Ss, Rs),
                   reemplazar_menu(Rs),
                   format(string(Q), "reemplazar_menu(~q)", [Rs]),
                   datos_menu(D) ), D).

api_cocinar(Req) :-
    responder(Q, ( leer_cuerpo(Req, B), campo_receta(B, R),
                   cocinar(R),
                   format(string(Q), "cocinar(~q)", [R]),
                   datos_estado(D) ), D).

api_planear(Req) :-
    responder(Q, ( leer_cuerpo(Req, B),
                   campo(B, n, N), campo(B, presupuesto, P), campo(B, max, Max),
                   generar_menus(N, P, Max, Menus),
                   format(string(Q), "generar_menus(~q, ~q, ~q, R)", [N, P, Max]),
                   findall(_{recetas:Rs, costo:C}, member(menu(Rs, C), Menus), Lista) ),
              _{menus:Lista}).

api_reiniciar(_) :-
    responder("reiniciar", ( reiniciar, datos_estado(D) ), D).
