:- encoding(utf8).
% =========================================================
%  Sistema experto: lista del súper (paradigma lógico)
%  Punto de entrada de consola: carga todo el sistema.
%  Uso: swipl lista_super.pl
% =========================================================

:- ensure_loaded('src/base_conocimiento').
:- ensure_loaded('src/estado').
:- ensure_loaded('src/reglas').
:- ensure_loaded('src/compras').
:- ensure_loaded('src/planeador').
:- ensure_loaded('src/acciones').

:- initialization(cargar_estado).
