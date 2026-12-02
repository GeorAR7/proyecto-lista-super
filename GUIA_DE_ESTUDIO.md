# Guía de estudio — Sistema experto de lista del súper (SWI-Prolog + Web)

Esta guía explica **todo el proyecto** desde cero: qué hace, cómo se ejecuta, qué hace cada
archivo y cada predicado importante, cómo razona Prolog paso a paso con datos reales del
sistema y qué preguntas suelen hacer en una revisión o exposición.

> Todas las cifras de esta guía (costos, cantidades, número de pruebas, etc.) salen del
> código real del proyecto con el **estado inicial**. Si cambias la despensa o el menú,
> los números cambian; usa `?- reiniciar.` para volver al inicio.

---

## Índice

0. [Cómo usar esta guía](#0-cómo-usar-esta-guía)
1. [El proyecto en un minuto](#1-el-proyecto-en-un-minuto)
2. [Prolog en 20 minutos (lo mínimo para entender el código)](#2-prolog-en-20-minutos)
3. [Instalar, ejecutar y hacer tus primeras consultas](#3-instalar-ejecutar-y-primeras-consultas)
4. [Mapa del proyecto](#4-mapa-del-proyecto)
5. [Recorrido archivo por archivo](#5-recorrido-archivo-por-archivo)
6. [Trazas paso a paso con datos reales](#6-trazas-paso-a-paso-con-datos-reales)
7. [Cómo viaja una petición en la web](#7-cómo-viaja-una-petición-en-la-web)
8. [Preproyecto vs. proyecto final](#8-preproyecto-vs-proyecto-final)
9. [Elementos del paradigma lógico y dónde están](#9-elementos-del-paradigma-lógico-y-dónde-están)
10. [Preguntas típicas de revisión (con respuesta)](#10-preguntas-típicas-de-revisión)
11. [Ejercicios prácticos (con solución)](#11-ejercicios-prácticos)
12. [Problemas comunes](#12-problemas-comunes)
13. [Glosario](#13-glosario)
14. [Checklist final: "ya lo domino"](#14-checklist-final)

---

## 0. Cómo usar esta guía

**Ruta recomendada** (unas 6–8 horas en total, se puede repartir en 3 sesiones):

| Sesión | Qué hacer | Secciones |
|---|---|---|
| 1 (2 h) | Entender el problema, repasar Prolog, ejecutar el sistema y jugar con la web y la consola | 1, 2, 3 |
| 2 (3 h) | Leer el código en el orden propuesto con el archivo abierto al lado | 4, 5, 6 |
| 3 (2 h) | Web y servidor, comparación con el preproyecto, preguntas y ejercicios | 7–14 |

**Consejo clave:** ten siempre una terminal con `swipl lista_super.pl` abierta. Cada vez
que la guía mencione un predicado, **pruébalo tú mismo**. En Prolog se aprende consultando.

---

## 1. El proyecto en un minuto

**Problema:** planear el menú de la semana y la lista del súper es tedioso y propenso a
errores: hay que sumar ingredientes repetidos entre recetas, restar lo que ya hay en la
despensa, recordar que en el súper se compran *paquetes* (no 250 g sueltos de arroz) y no
pasarse del presupuesto.

**Solución:** un **sistema experto** (sistema basado en conocimiento) escrito en
**SWI-Prolog** que:

1. Sabe qué productos existen, en qué paquetes se venden y qué lleva cada receta (**hechos**).
2. Deduce qué falta, qué se puede cocinar y qué conviene comprar (**reglas**).
3. Elige la combinación de paquetes más barata para cada producto (**recursión + backtracking**).
4. Propone menús que caben en un presupuesto (**búsqueda combinatoria**).
5. Permite modificar la despensa y el menú, y guarda los cambios (**base de conocimiento dinámica**).
6. Se usa desde una **página web**; el navegador solo muestra, **Prolog piensa**.

**Las 4 ampliaciones sobre el preproyecto:**

| # | Ampliación | Archivo principal |
|---|---|---|
| 1 | Despensa dinámica (agregar, consumir, cocinar, modificar menú, persistencia) | `src/acciones.pl`, `src/estado.pl` |
| 2 | Presentaciones comerciales (comprar paquetes al menor costo) | `src/compras.pl` |
| 3 | Planeador de menús con presupuesto | `src/planeador.pl` |
| 6 | Interfaz web servida por SWI-Prolog | `servidor.pl`, `web/` |

(La numeración 1, 2, 3, 6 viene de la especificación del proyecto, que tenía más ampliaciones posibles.)

**Números clave (estado inicial) que conviene memorizar:**

| Dato | Valor |
|---|---|
| Productos / presentaciones / hechos `necesita/3` / recetas | 22 / 34 / 41 / 10 |
| Hechos estáticos en total | 97 |
| Despensa inicial / menú inicial | 8 productos / 3 recetas (tacos, huevos a la mexicana, arroz rojo) |
| Costo de la lista de compras | **$162** (el preproyecto daba $144.5 con precios por unidad) |
| Menús de 3 recetas evaluados | C(10,3) = **120** |
| Mejores 5 menús con presupuesto $150 | $11, $25, $29, $33, $35 |
| Pruebas automatizadas | **40**, todas pasan |
| Rutas de la API web | 14 |

---

## 2. Prolog en 20 minutos

Si ya dominas Prolog, salta a la sección 3. Si no, esto es lo **mínimo** para leer el código.
Todos los ejemplos son del proyecto.

### 2.1 Terminología (la misma que usa el artículo)

| Término | Qué es | Ejemplo |
|---|---|---|
| **Predicado** | Se identifica por *nombre/aridad* (aridad = número de argumentos). Representa una relación entre sus argumentos. | `comprar/2`, `necesita/3` |
| **Hecho** | Cláusula **sin cuerpo**: algo que es verdad sin condiciones. | `necesita(tacos, carne, 500).` |
| **Regla** | Cláusula **con cabeza y cuerpo**: `Cabeza :- Cuerpo.` La cabeza es verdad *si* el cuerpo es verdad. | `usa(P, R) :- necesita(R, P, _).` |
| **Cláusula** | Nombre genérico para hechos y reglas. | — |
| **Consulta / meta** | Una pregunta al sistema. | `?- puede_preparar(R).` |

> `comprar/2` y `comprar/3` serían **predicados distintos** aunque se llamen igual.

### 2.2 Átomos, números, variables y términos

- **Átomos** (empiezan con minúscula): `tacos`, `carne`, `frutas_verduras`, `'paquete 500 g'` (con comillas si tienen espacios).
- **Números**: `500`, `95`, `144.5`.
- **Variables** (empiezan con mayúscula o `_`): `P`, `Cantidad`, `Total`. `_` es la variable anónima ("no me importa").
- **Términos compuestos**: `pres('bolsa 500 g', 500, 18)`, `paquete(D, Co, Pr, N)`, `k(Costo, Sobrante)`.
- **Pares**: `carne-500` es solo el término `-(carne, 500)`; se usa mucho para listas de pares.
- **Listas**: `[a, b, c]`, `[X|Xs]` (cabeza `X`, resto `Xs`), `[]` vacía.

### 2.3 Unificación (`=`)

Prolog **no asigna**, **unifica**: busca valores para las variables que hagan iguales a dos términos.

```prolog
?- necesita(tacos, P, 500).        % ¿qué producto lleva 500 en los tacos?
P = carne.
?- [P] = [jitomate].               % unificar una lista de un elemento
P = jitomate.
?- [P] = [jitomate, platano].      % falla: las listas tienen distinto largo
false.
```

Este último caso es el truco que usa `casi_puede/2` (sección 5.3).

### 2.4 Resolución y backtracking

Para responder una meta, Prolog busca **la primera cláusula** cuya cabeza unifique, la
reemplaza por su cuerpo y resuelve las metas del cuerpo **de izquierda a derecha**
(*resolución SLD*). Si algo falla, **retrocede** a la última elección con alternativas
pendientes (*backtracking*) y prueba la siguiente.

```prolog
?- comprar_en_pasillo(frutas_verduras, P, C).
P = cebolla,  C = 2 ;      % ";" pide la siguiente solución
P = cilantro, C = 1 ;
P = jitomate, C = 3 ;
P = limon,    C = 3.
```

No hay ningún ciclo `for` en el código: el backtracking enumera las soluciones solo.

### 2.5 Aritmética

`=` unifica, **no calcula**. Para calcular se usa `is`:

```prolog
?- X = 3 + 2.     % X = 3+2 (un término, no 5)
?- X is 3 + 2.    % X = 5
```

Comparaciones: `>`, `<`, `>=`, `=<` (ojo: es `=<`, no `<=`), `=:=` (igualdad numérica).

### 2.6 Recursión sobre listas

Patrón clásico: un **caso base** (lista vacía) y un **caso recursivo** (cabeza + resto).

```prolog
consumir_ingredientes([]).                    % caso base: nada que consumir
consumir_ingredientes([P-Q|Resto]) :-         % caso recursivo
    quitar_cantidad(P, Q),                    %   procesa la cabeza
    consumir_ingredientes(Resto).             %   recurre con el resto
```

### 2.7 El corte `!`

`!` significa: "si llegaste aquí, **no pruebes las demás cláusulas** de este predicado ni
otras alternativas anteriores en esta regla".

```prolog
disponible(P, D) :- despensa(P, D), !.   % si está en la despensa, usa ese valor y corta
disponible(_, 0).                         % si no, vale 0
```

Sin el corte, `disponible(tortilla, D)` daría `D = 10` y, al retroceder, **también** `D = 0`,
lo que haría que el sistema creyera a veces que no hay tortillas. (Pregunta de examen típica.)

### 2.8 Negación por falla `\+`

`\+ Meta` es verdadero **si `Meta` no se puede demostrar**. Es "no" en el sentido de
"no está en la base" (**suposición de mundo cerrado**).

```prolog
casi_puede(R, P) :- receta(R), \+ puede_preparar(R), ...
```

### 2.9 Predicados de agregación (todas las soluciones a la vez)

| Predicado | Qué hace | Ejemplo en el proyecto |
|---|---|---|
| `findall(T, Meta, L)` | Lista con `T` para **cada** solución de `Meta` (con repetidos; `[]` si no hay) | `lista_compras_para/2` |
| `setof(T, Meta, L)` | Igual pero **ordenada y sin repetidos**; **falla** si no hay soluciones. `X^` significa "no agrupes por X" | `receta/1`, `requerido/3` |
| `aggregate_all(sum(X), Meta, S)` | Suma de `X` sobre todas las soluciones (`count` cuenta) | `requerido/3`, `costo_compra_para/2` |
| `forall(Cond, Accion)` | Verdadero si **para toda** solución de `Cond`, `Accion` se cumple | `puede_preparar/1` |

### 2.10 Base de conocimiento dinámica

Los hechos declarados `:- dynamic despensa/2.` pueden cambiar en ejecución:

- `assertz(despensa(carne, 500))` agrega un hecho al final.
- `retract(despensa(carne, D))` quita el primer hecho que unifique (y liga `D`).
- `retractall(menu(_))` quita todos los que unifiquen.

### 2.11 Excepciones

- `throw(error_usuario("mensaje"))` lanza un error.
- `catch(Meta, Patron, Manejo)` lo atrapa. El servidor convierte `error_usuario` en HTTP 400.

### 2.12 If-then-else

```prolog
(   Condicion -> Entonces ; SiNo )
```

Ejemplo: `( menu(R) -> true ; assertz(menu(R)) )` = "si ya está en el menú no hagas nada; si no, agrégala".

---

## 3. Instalar, ejecutar y primeras consultas

### 3.1 Instalar

1. Instala **SWI-Prolog 9 o superior** (el proyecto se probó con 10.0.2):
   <https://www.swi-prolog.org/download/stable>. En Windows marca **"Add swipl to the system PATH"**.
2. Comprueba en una terminal nueva: `swipl --version`.

No hay más dependencias: la web es HTML/CSS/JS puro (funciona sin internet).

### 3.2 Las tres formas de ejecutar

Desde la carpeta del proyecto:

```powershell
swipl lista_super.pl                          # 1) consola interactiva
swipl servidor.pl                             # 2) web en http://localhost:8080  (halt. para salir)
swipl -g run_tests -t halt tests/pruebas.pl   # 3) pruebas: debe decir "All 40 tests passed"
```

### 3.3 Primer recorrido en consola (hazlo tú)

```prolog
?- reiniciar.                         % siempre empieza desde el estado inicial
?- despensa(P, C).                    % ¿qué hay en la despensa? (usa ; para ver más)
?- menu(R).                           % ¿qué hay en el menú?
?- necesita(tacos, P, C).             % ingredientes de los tacos
?- usa(jitomate, R).                  % ¿qué recetas usan jitomate?
?- receta(R).                         % las 10 recetas, en orden alfabético
?- disponible(carne, D).              % D = 0 (no hay carne)
?- falta(tacos, P, C).                % qué le falta a los tacos
?- puede_preparar(R).                 % R = pasta_con_queso
?- casi_puede(R, P).                  % recetas a las que les falta solo 1 producto
?- lista_compras(L).                  % [arroz-250, carne-500, cebolla-2, cilantro-1, jitomate-3, limon-3, tortilla-8]
?- costo_total(T).                    % T = 162
?- mejor_compra(carne, 1200, Pk, C).  % 1 paquete de 1 kg + 1 de 500 g, C = 275
?- generar_menus(3, 150, 5, R).       % 5 menús de $11 a $35
?- agregar_despensa(carne, 500), costo_total(T).   % T = 67
?- cocinar(pasta_con_queso), disponible(pasta, D). % D = 300
?- reiniciar.
```

### 3.4 Primer recorrido en la web

1. `swipl servidor.pl` y abre <http://localhost:8080>.
2. Pestañas: **Despensa**, **Recetas y menú**, **Lista de compras**, **Planeador**, **Sugerencias**.
   Cada una muestra en un recuadro negro la **consulta Prolog** que generó los datos.
3. Flujo sugerido: ver la lista (total $162) → Planeador con 3 recetas / $150 / 5 →
   "Usar este menú" en el primero → la lista se recalcula a $11 → en Recetas, "Cocinar" pasta con
   queso → botón "Reiniciar datos".
4. Prueba un error: en Despensa, consume 99999 ml de aceite → mensaje
   "No hay suficiente aceite: hay 1000 y se pidieron 99999" y la despensa no cambia.

---

## 4. Mapa del proyecto

### 4.1 Árbol de archivos

```
proyecto_lista_super/
├── lista_super.pl            Punto de entrada de CONSOLA: carga los módulos de src/ y el estado
├── servidor.pl               Punto de entrada WEB: carga lista_super.pl + servidor HTTP (14 rutas)
├── src/
│   ├── base_conocimiento.pl  HECHOS estáticos: producto/3, presentacion/4, necesita/3
│   ├── estado.pl             Hechos DINÁMICOS despensa/2 y menu/1 + guardar/cargar archivo
│   ├── reglas.pl             Reglas de inferencia (las del preproyecto, parametrizadas por menú)
│   ├── compras.pl            Ampliación 2: presentaciones y mejor compra (cubrir/4, mejor_compra/4)
│   ├── planeador.pl          Ampliación 3: combinacion/3, menu_valido/4, generar_menus/4
│   └── acciones.pl           Ampliación 1: agregar, consumir, cocinar, modificar menú (assert/retract)
├── datos/
│   ├── estado_inicial.pl     Estado de fábrica (NUNCA se modifica)
│   └── estado.pl             Estado actual (se crea/reescribe al hacer cambios; reiniciar lo borra)
├── web/
│   ├── index.html            Estructura de la página (pestañas, formularios)
│   ├── estilos.css           Apariencia
│   └── app.js                Hace fetch a la API y dibuja; NO calcula nada
├── tests/pruebas.pl          40 pruebas plunit
├── docs/                     Preproyecto, notas, salida real de consola, capturas
├── articulo/                 Artículo IEEE (LaTeX + PDF)
├── README.md                 Cómo ejecutar + API
└── ESPECIFICACION.md         Qué se pidió construir
```

### 4.2 Orden de carga

`lista_super.pl` carga, en este orden:

```
base_conocimiento → estado → reglas → compras → planeador → acciones
y al final ejecuta  cargar_estado  (lee datos/estado.pl o, si no existe, datos/estado_inicial.pl)
```

`servidor.pl` hace `ensure_loaded(lista_super)` y luego arranca el servidor HTTP.

### 4.3 Arquitectura (capas)

```
┌──────────────────────────────────────────────┐
│ Navegador (HTML/CSS/JS)                      │  solo presenta y envía formularios
└───────────────┬──────────────────────────────┘
                │ JSON / HTTP  (fetch)
┌───────────────▼──────────────────────────────┐
│ servidor.pl                                  │  traduce JSON ⇄ consultas, valida entradas
└───────────────┬──────────────────────────────┘
                │ consultas Prolog
┌───────────────▼──────────────────────────────┐
│ Motor de inferencia                          │
│ reglas.pl · compras.pl · planeador.pl ·      │
│ acciones.pl                                  │
└───────────────┬──────────────────────────────┘
                │ unificación, assert/retract
┌───────────────▼──────────────────────────────┐
│ Base de conocimiento                         │
│ estáticos: producto/3, presentacion/4,       │
│            necesita/3                        │
│ dinámicos: despensa/2, menu/1                │
└───────────────┬──────────────────────────────┘
                │ guardar / cargar
         datos/estado.pl
```

**Idea central de diseño:** *toda la lógica vive en Prolog*. JavaScript no suma, no filtra,
no ordena. Hasta el texto "2 piezas de jitomate" lo arma Prolog (`cantidad_texto/3`).

### 4.4 Dependencias entre predicados (quién usa a quién)

```
costo_total/1 ──► costo_compra_para/2 ──► lista_compras_para/2 ──► comprar_para/3 ──► requerido/3
                                     │                                          └──► disponible/2
                                     └──► mejor_compra/4 ──► presentaciones/2
                                                        └──► cubrir/4 (recursivo)
                                                        └──► contenido_total/2

generar_menus/4 ──► validar_planeacion/3
               └──► menu_valido/4 ──► receta/1
                                 └──► combinacion/3 (recursivo)
                                 └──► costo_compra_para/2  (¡reutiliza todo lo de arriba!)

cocinar/1 ──► validar_receta/1, puede_preparar/1, falta/3
         └──► consumir_ingredientes/1 (recursivo) ──► quitar_cantidad/2
         └──► guardar_estado/0
```

---

## 5. Recorrido archivo por archivo

Lee los archivos **en este orden**. Para cada uno: qué contiene, los predicados clave y
cómo leerlos en español.

### 5.1 `src/base_conocimiento.pl` — los hechos estáticos

Tres predicados, 97 hechos en total:

```prolog
producto(carne, gramo, carnes).                    % producto(Nombre, Unidad, Pasillo)       — 22 hechos
presentacion(carne, 'paquete 500 g', 500, 95).     % presentacion(Prod, Descr, Contenido, $) — 34 hechos
necesita(tacos, carne, 500).                       % necesita(Receta, Producto, Cantidad)    — 41 hechos
```

- **Unidades:** pieza, gramo, mililitro, manojo, rebanada.
- **Pasillos:** abarrotes, carnes, frutas_verduras, lacteos, panaderia, salchichoneria.
- **Las 10 recetas:** arroz_rojo, enfrijoladas, ensalada, huevos_a_la_mexicana,
  licuado_de_platano, pasta_con_queso, pollo_en_salsa, sandwiches, sopa_de_verduras, tacos.
- El `Contenido` de una presentación está en la unidad del producto (500 = 500 g).
  El precio es **por paquete**.

**No hay un hecho `receta/1`**: las recetas se *deducen* de `necesita/3` (ver `receta/1` abajo).
Para agregar una receta nueva basta con agregar hechos `necesita/3`; ninguna regla cambia.

**Recetas del menú inicial** (las necesitarás para las trazas):

| Receta | Ingredientes |
|---|---|
| tacos | tortilla 12, carne 500, cebolla 1, cilantro 1, limón 3 |
| huevos_a_la_mexicana | huevo 4, jitomate 2, cebolla 1, tortilla 6 |
| arroz_rojo | arroz 250, jitomate 2, cebolla 1, aceite 30 |
| pasta_con_queso *(no está en el menú, pero es la única preparable)* | pasta 200, queso 150, leche 250 |

### 5.2 `src/estado.pl` — estado dinámico y persistencia

```prolog
:- dynamic despensa/2.   % despensa(Producto, Cantidad): a lo más un hecho por producto, Cantidad > 0
:- dynamic menu/1.       % menu(Receta): sin duplicados
:- dynamic archivo_estado/1.
archivo_estado('datos/estado.pl').
```

**Estado inicial** (`datos/estado_inicial.pl`):

```
despensa: tortilla 10, cebolla 1, huevo 6, jitomate 1, pasta 500, queso 200, leche 1000, aceite 1000
menu:     tacos, huevos_a_la_mexicana, arroz_rojo
```

Predicados clave:

| Predicado | Qué hace |
|---|---|
| `cargar_estado/0` | Borra `despensa/2` y `menu/1` de memoria y los lee del archivo actual; si no existe, de `estado_inicial.pl`. |
| `leer_hechos/1` | **Recursivo**: lee un término con `read_term/3`; si es `despensa(_,_)` o `menu(_)` lo agrega con `assertz`; cualquier otra cosa la **ignora** (seguridad); para en `end_of_file`. |
| `guardar_estado/0` | Reescribe el archivo con `portray_clause/2` (escribe cada hecho en sintaxis Prolog válida). |
| `reiniciar_estado/0` | Borra el archivo de estado actual y vuelve a cargar el inicial. |
| `usar_archivo_estado/1` | Cambia el archivo (las pruebas usan `datos/estado_pruebas.pl` para no tocar tus datos). |
| `ruta_proyecto/2` | Calcula rutas relativas a la carpeta del proyecto, no al directorio desde donde lanzaste `swipl`. |

`setup_call_cleanup(open(...), leer/escribir, close(S))` garantiza que el archivo se cierre
aunque ocurra un error.

### 5.3 `src/reglas.pl` — el corazón de la inferencia

**a) Reglas básicas (del preproyecto)**

```prolog
receta(R) :- setof(R0, P^C^necesita(R0, P, C), L), member(R, L).
```
"R es una receta si aparece en algún `necesita/3`". `setof` quita repetidos y ordena; `P^C^`
evita que agrupe por producto y cantidad. `member` devuelve una por una por backtracking.

```prolog
disponible(P, D) :- despensa(P, D), !.
disponible(_, 0).
```
"Lo disponible de P es lo que diga la despensa; si no está, 0." (El corte ya se explicó en 2.7.)

```prolog
falta(R, P, C) :- necesita(R, P, Q), disponible(P, D), Q > D, C is Q - D.
```
"A la receta R le faltan C unidades de P si la receta pide Q, hay D, Q > D y C = Q − D."

```prolog
puede_preparar(R) :- receta(R), forall(necesita(R, P, Q), (disponible(P, D), D >= Q)).
```
"R se puede preparar si **para todo** ingrediente hay suficiente." (Cuantificador universal.)

```prolog
usa(P, R) :- necesita(R, P, _).
```
Vista invertida de `necesita/3`: muestra que los predicados son **reversibles**.

```prolog
casi_puede(R, P) :- receta(R), \+ puede_preparar(R), findall(P0, falta(R, P0, _), [P]).
```
"R **no** se puede preparar, y la lista de faltantes **unifica con `[P]`**, o sea, falta
exactamente un producto." Combina negación por falla y unificación con lista de un elemento.

```prolog
cantidad_texto(P, Cantidad, Texto)   % "250 g de arroz", "1 pieza de cebolla", "2 piezas de jitomate"
```
Usa `unidad_texto/3` con tres casos ordenados por corte: (1) si hay abreviatura (g, ml)
úsala sin plural; (2) si la cantidad es 1, singular; (3) si no, plural agregando "s".

**b) Reglas parametrizadas por menú** (novedad: funcionan con *cualquier* lista de recetas,
no solo con el menú actual; esto permite al planeador evaluar menús hipotéticos)

```prolog
requerido(Menu, P, Total) :-
    setof(P0, R^C^(member(R, Menu), necesita(R, P0, C)), Ps),   % productos que pide el menú, sin repetir
    member(P, Ps),                                              % uno por uno
    aggregate_all(sum(C), (member(R, Menu), necesita(R, P, C)), Total).  % suma entre recetas

comprar_para(Menu, P, Cantidad) :-
    requerido(Menu, P, Total), disponible(P, D), Total > D, Cantidad is Total - D.

lista_compras_para(Menu, Lista) :- findall(P-C, comprar_para(Menu, P, C), Lista).

costo_compra_para(Menu, Costo) :-
    lista_compras_para(Menu, Lista),
    aggregate_all(sum(X), (member(P-C, Lista), mejor_compra(P, C, _, X)), Costo).
```

> Detalle fino: si el menú está vacío, `setof` **falla** dentro de `requerido/3`, así que
> `findall` devuelve `[]` y el costo es 0. No hay que programar ese caso aparte.

**c) Las mismas reglas sobre el menú actual** (compatibilidad con el preproyecto)

```prolog
menu_actual(L) :- findall(R, menu(R), L).
comprar(P, C)  :- menu_actual(M), comprar_para(M, P, C).
lista_compras(L) :- menu_actual(M), lista_compras_para(M, L).
costo(P, Costo) :- comprar(P, C), mejor_compra(P, C, _, Costo).
costo_total(T) :- menu_actual(M), costo_compra_para(M, T).
comprar_en_pasillo(Pa, P, C) :- comprar(P, C), producto(P, _, Pa).
```

### 5.4 `src/compras.pl` — Ampliación 2: mejor compra por paquetes

**Problema:** faltan C unidades; ¿cuántos paquetes de cada presentación comprar para cubrir
**al menos** C con el **menor costo** y, si empatan, con el **menor sobrante**?

```prolog
presentaciones(P, Lista) :-
    findall(pres(D, Co, Pr), presentacion(P, D, Co, Pr), L0),
    sort(2, @>=, L0, Lista).        % ordena por el 2.º argumento (Contenido), de mayor a menor
```

**`cubrir/4` — enumera TODAS las formas de cubrir la cantidad** (tres cláusulas):

```prolog
cubrir(Restante, Ps, Sel, 0) :-                     % (1) ya cubierto: todo lo demás va en 0
    Restante =< 0, !,
    maplist(sin_paquetes, Ps, Sel).
cubrir(Restante, [pres(D, Co, Pr)], [paquete(D, Co, Pr, N)], Costo) :-   % (2) caso base: 1 presentación
    !,
    N is max(0, ceiling(Restante / Co)),            %   compra justo los necesarios
    Costo is N * Pr.
cubrir(Restante, [pres(D, Co, Pr)|Ps], [paquete(D, Co, Pr, N)|Sel], Costo) :-  % (3) caso recursivo
    Max is ceiling(Restante / Co),
    between(0, Max, N),                             %   prueba N = 0, 1, ..., Max  (punto de elección)
    Restante1 is Restante - N * Co,
    cubrir(Restante1, Ps, Sel, Costo1),             %   cubre lo que queda con las demás
    Costo is N * Pr + Costo1.
```

Cómo leerlo:
- **(1)** Si ya no falta nada, todas las presentaciones restantes llevan 0 paquetes y cuestan 0.
- **(2)** Si solo queda una presentación, no hay que decidir: se compran ⌈Restante/Contenido⌉.
- **(3)** Con varias presentaciones, se **prueba** cada número N de paquetes de la primera
  (entre 0 y los que bastarían por sí solos) y se resuelve el resto **recursivamente**.
  Al retroceder, `between/3` da el siguiente N. Así se generan todas las alternativas.
- La cota `Max` es una **poda**: nunca prueba más paquetes de los necesarios.
- `pres/3` en la entrada se convierte en `paquete/4` en la salida **por unificación en la cabeza**.

**`mejor_compra/4` — elige la mejor alternativa:**

```prolog
mejor_compra(P, Cantidad, Paquetes, Costo) :-
    presentaciones(P, Ps), Ps \== [],                       % falla si el producto no se vende
    findall(k(C, S)-Sel,                                    % todas las alternativas con su clave
            ( cubrir(Cantidad, Ps, Sel, C),
              contenido_total(Sel, T), S is T - Cantidad ), % S = sobrante
            Opciones),
    keysort(Opciones, [k(Costo, _)-Mejor|_]),               % ordena por clave y toma la primera
    exclude(paquete_vacio, Mejor, Paquetes).                % quita los paquetes con N = 0
```

**El truco de `k(Costo, Sobrante)`:** el orden estándar de Prolog compara términos
compuestos **argumento por argumento, de izquierda a derecha**. Entonces `k(275, 300)` va antes
que `k(285, 300)` (menor costo), y si el costo empata decide el sobrante. **El desempate sale
gratis**, sin escribir un `if`.

> Además, `keysort/2` es **estable**: si dos alternativas empatan en costo *y* sobrante, gana
> la que se generó primero.

`sobrante/3` y `contenido_total/2` son auxiliares (unidades compradas y exceso).

### 5.5 `src/planeador.pl` — Ampliación 3: menús con presupuesto

**`combinacion/3` — combinaciones de N elementos sin repetir y sin permutaciones:**

```prolog
combinacion(0, _, []).                                                       % 0 elementos: lista vacía
combinacion(N, [X|Xs], [X|Ys]) :- N > 0, N1 is N - 1, combinacion(N1, Xs, Ys). % INCLUYO X
combinacion(N, [_|Xs], Ys)     :- N > 0, combinacion(N, Xs, Ys).              % NO incluyo X
```

Para cada elemento hay dos ramas: lo tomo o no lo tomo. El backtracking explora ambas.
Con 10 recetas y N = 3 salen C(10,3) = 10·9·8 / 3! = **120** combinaciones.

**`menu_valido/4` — esquema *generar y probar*:**

```prolog
menu_valido(N, Presupuesto, Menu, Costo) :-
    findall(R, receta(R), Recetas),
    combinacion(N, Recetas, Menu),       % GENERAR un candidato
    costo_compra_para(Menu, Costo),      % calcular su costo con la despensa actual
    Costo =< Presupuesto.                % PROBAR: si se pasa, falla → backtracking al siguiente
```

**`generar_menus/4` — los Max más baratos:**

```prolog
generar_menus(N, Presupuesto, Max, Resultados) :-
    validar_planeacion(N, Presupuesto, Max),                         % valida o lanza error_usuario
    findall(Costo-Menu, menu_valido(N, Presupuesto, Menu, Costo), Pares),
    msort(Pares, Ordenados),                                          % por costo; empate: orden alfabético del menú
    primeros(Max, Ordenados, Mejores),                                % los primeros Max
    findall(menu(M, C), member(C-M, Mejores), Resultados).
```

- `validar_planeacion/3`: N entero entre 1 y el número de recetas (10); presupuesto número ≥ 0;
  Max entero entre 1 y 200.
- `primeros/3`: recursivo; para cuando llega a 0 o se acaba la lista.
- Se usa `msort` (no `sort`) porque `sort` **elimina duplicados**, y `msort` no.

**Por qué es importante:** el planeador **reutiliza** `costo_compra_para/2`, que a su vez usa
`mejor_compra/4`. El costo de cada menú considera paquetes reales **y** lo que ya hay en la
despensa. Por eso el menú más barato ($11) es el que mejor aprovecha la despensa.

### 5.6 `src/acciones.pl` — Ampliación 1: despensa dinámica

**Regla de oro del archivo:** *cada acción valida TODO antes de modificar nada* y guarda el
estado al terminar con éxito. Si la validación falla, se lanza `error_usuario(Mensaje)` y la
base de conocimiento queda intacta.

| Predicado | Qué hace | Validaciones |
|---|---|---|
| `agregar_despensa(P, C)` | Suma C a P (mantiene **un solo hecho** por producto: retract del viejo + assertz del nuevo) | producto existe, C entero > 0 |
| `consumir(P, C)` | Resta C; si llega a 0 borra el hecho | además, que haya suficiente |
| `eliminar_producto(P)` | Quita P de la despensa | producto existe |
| `agregar_menu(R)` | Agrega R sin duplicar | receta existe |
| `quitar_menu(R)` | Quita R del menú | receta existe |
| `reemplazar_menu(L)` | El menú pasa a ser exactamente L (sin duplicados, `list_to_set`) | es lista, todas existen |
| `cocinar(R)` | Consume los ingredientes y quita R del menú | receta existe **y** se puede preparar |
| `reiniciar` | Vuelve al estado de fábrica | — |

```prolog
quitar_cantidad(P, C) :-
    retract(despensa(P, D)),
    Resto is D - C,
    (   Resto > 0 -> assertz(despensa(P, Resto)) ; true ).   % si queda 0, no se vuelve a agregar
```

`cocinar/1` (si no se puede preparar, el mensaje dice qué falta):

```prolog
cocinar(R) :-
    validar_receta(R),
    (   puede_preparar(R) -> true
    ;   findall(P, falta(R, P, _), Faltan),
        atomic_list_concat(Faltan, ', ', Texto),
        format(string(M), "No se puede preparar ~w; falta: ~w", [R, Texto]),
        throw(error_usuario(M))
    ),
    findall(P-Q, necesita(R, P, Q), Ingredientes),
    consumir_ingredientes(Ingredientes),     % recursión sobre la lista
    retractall(menu(R)),
    guardar_estado.
```

> `assert`/`retract` **solo** aparecen en `acciones.pl` y `estado.pl`. Las reglas de
> inferencia nunca modifican la base: solo la consultan.

### 5.7 `servidor.pl` — Ampliación 6: API HTTP

**Arranque:** escucha **solo en `localhost:8080`** (no es accesible desde otra computadora) y
sirve los archivos de `web/`.

**Las 14 rutas:**

| Método | Ruta | Predicado que ejecuta | Devuelve |
|---|---|---|---|
| GET | `/api/estado` | `despensa/2`, `menu/1` | despensa + menú |
| GET | `/api/catalogo` | `producto/3`, `presentaciones/2` | productos y paquetes |
| GET | `/api/recetas` | `receta/1`, `necesita/3`, `puede_preparar/1`, `falta/3` | tarjetas de recetas |
| GET | `/api/lista` | `comprar_en_pasillo/3`, `mejor_compra/4`, `costo_total/1` | lista por pasillo + total |
| GET | `/api/sugerencias` | `puede_preparar/1`, `casi_puede/2` | sugerencias |
| POST | `/api/despensa/agregar` | `agregar_despensa/2` | estado |
| POST | `/api/despensa/consumir` | `consumir/2` | estado |
| POST | `/api/despensa/eliminar` | `eliminar_producto/1` | estado |
| POST | `/api/menu/agregar` | `agregar_menu/1` | menú |
| POST | `/api/menu/quitar` | `quitar_menu/1` | menú |
| POST | `/api/menu/reemplazar` | `reemplazar_menu/1` | menú |
| POST | `/api/cocinar` | `cocinar/1` | estado |
| POST | `/api/planear` | `generar_menus/4` | menús |
| POST | `/api/reiniciar` | `reiniciar/0` | estado |

**`responder/3` — la pieza central del servidor:**

```prolog
responder(Consulta, Meta, Datos) :-
    catch(( once(Meta) -> R = ok ; R = fallo ), E, R = excepcion(E)),
    enviar(R, Consulta, Datos).
```

- `once/1`: toma **solo la primera** solución (una respuesta HTTP por petición).
- Éxito → `{"ok": true, "consulta": "...", "datos": {...}}`.
- `error_usuario(M)` → **HTTP 400** con el mensaje en español.
- Cualquier otra excepción o fallo → **HTTP 500**.

**Seguridad (pregunta frecuente):**
- El texto recibido **nunca se evalúa como término Prolog** (no se usa `term_to_atom` ni
  `read_term` con datos del usuario). Si se hiciera, alguien podría enviar código.
- `texto_producto/2` y `texto_receta/2` solo convierten un texto en átomo si **coincide con un
  producto o receta existente**. Así no se crean átomos nuevos (la tabla de átomos no se puede
  llenar con basura).
- Las cantidades deben ser enteros positivos.
- `servir_web/2` responde 404 si alguien intenta salir de la carpeta `web/` (p. ej. `../../`).
- En `app.js`, la función `el()` crea nodos con `createElement`, **sin `innerHTML`**, para evitar
  inyección de HTML.

### 5.8 `web/` — interfaz

- `index.html`: 5 pestañas y formularios.
- `app.js`: `api(ruta, cuerpo)` hace GET o POST con `fetch`; funciones `dibujarDespensa`,
  `dibujarRecetas`, `dibujarLista`, `dibujarSugerencias`; `recargar()` vuelve a pedir todo
  tras cada acción. Muestra la consulta Prolog de cada sección con `consulta(id, texto)`.
- **No hay cálculos en JavaScript**: ni `sort`, ni `filter`, ni `reduce`, ni aritmética.
  El botón *Cocinar* se habilita según el campo `puede_preparar` que manda Prolog.

### 5.9 `tests/pruebas.pl` — 40 pruebas con plunit

```prolog
:- usar_archivo_estado('datos/estado_pruebas.pl').   % archivo aparte: no toca tus datos
:- at_halt(borrar_estado_pruebas).                   % lo borra al salir

test(lista_compras, [setup(reiniciar_estado), cleanup(reiniciar_estado)]) :-
    lista_compras(L),
    assertion(L == [arroz-250, carne-500, cebolla-2, cilantro-1, jitomate-3, limon-3, tortilla-8]).

test(cocinar_tacos, [throws(error_usuario(_)), ...]) :- cocinar(tacos).   % debe lanzar error
```

| Grupo | Pruebas | Qué verifica |
|---|---|---|
| `reglas` | 6 | lista de compras, disponible, puede_preparar, casi_puede, 10 recetas |
| `compras` | 7 | costo total 162, carne 1200 → $275, sobrante, orden de presentaciones |
| `planeador` | 6 | combinaciones, 120 menús, presupuesto, N inválido, límite Max |
| `acciones` | 14 | agregar, consumir, cocinar, errores, menú, persistencia, reiniciar |
| `cantidad_texto` | 7 | plurales y abreviaturas |
| **Total** | **40** | todas pasan |

Cada prueba empieza y termina con `reiniciar_estado`: son **independientes** entre sí.

---

## 6. Trazas paso a paso con datos reales

### 6.1 ¿Por qué la lista cuesta $162?

**Paso 1 — `requerido/3`** suma lo que piden tacos + huevos a la mexicana + arroz rojo.
**Paso 2 — `comprar_para/3`** resta lo disponible. **Paso 3 — `mejor_compra/4`** elige paquetes.

| Producto | Requerido (suma) | Disponible | Comprar | Paquete elegido | Costo |
|---|---|---|---|---|---|
| aceite | 30 | 1000 | — | — | — |
| arroz | 250 | 0 | 250 | 1 bolsa 500 g | $18 |
| carne | 500 | 0 | 500 | 1 paquete 500 g | $95 |
| cebolla | 1+1+1 = 3 | 1 | 2 | 2 piezas | $12 |
| cilantro | 1 | 0 | 1 | 1 manojo | $10 |
| huevo | 4 | 6 | — | — | — |
| jitomate | 2+2 = 4 | 1 | 3 | 3 piezas | $15 |
| limón | 3 | 0 | 3 | 3 piezas | $6 |
| tortilla | 12+6 = 18 | 10 | 8 | 1 paquete 10 piezas | $6 |
| **Total** | | | | | **$162** |

### 6.2 Traza de `mejor_compra(tortilla, 8, Pk, C)`

Presentaciones ordenadas de mayor a menor: `[pres('paquete 30 piezas',30,15), pres('paquete 10 piezas',10,6)]`.

```
cubrir(8, [p30, p10], Sel, Costo)          → cláusula (3), Max = ⌈8/30⌉ = 1
├─ N = 0 → Restante1 = 8
│   cubrir(8, [p10], ...)                  → cláusula (2): N = ⌈8/10⌉ = 1, Costo = 6
│   Alternativa A: 0×30 + 1×10 → costo 6, contenido 10, sobrante 2   → k(6, 2)
└─ N = 1 → Restante1 = 8 − 30 = −22
    cubrir(−22, [p10], ...)                → cláusula (1): ya cubierto, 0 paquetes
    Alternativa B: 1×30 + 0×10 → costo 15, contenido 30, sobrante 22 → k(15, 22)

keysort([k(6,2)-A, k(15,22)-B]) → gana A.  Pk = [paquete('paquete 10 piezas',10,6,1)], C = 6
```

### 6.3 Traza de `mejor_compra(carne, 1200, Pk, C)` — el ejemplo del artículo

Presentaciones: 1 kg ($180) y 500 g ($95). `Max = ⌈1200/1000⌉ = 2`.

| N de 1 kg | Restante | 500 g necesarios | Costo | Contenido | Sobrante | Clave |
|---|---|---|---|---|---|---|
| 0 | 1200 | ⌈1200/500⌉ = 3 | 3×95 = $285 | 1500 | 300 | k(285, 300) |
| 1 | 200 | ⌈200/500⌉ = 1 | 180+95 = **$275** | 1500 | 300 | **k(275, 300)** |
| 2 | −800 | 0 (ya cubierto) | 2×180 = $360 | 2000 | 800 | k(360, 800) |

Gana 1 paquete de 1 kg + 1 de 500 g = **$275**. Fíjate en que **no** es la opción "obvia"
(comprar solo del más grande o solo del más chico).

### 6.4 Otro detalle: no siempre gana el paquete grande

Para 3 jitomates: 3 piezas × $5 = **$15** contra 1 bolsa de 6 = $25 → gana comprar piezas.
Para 3 limones: 3 × $2 = **$6** contra bolsa de 12 = $18 → piezas.

### 6.5 Traza de `combinacion(2, [a,b,c], C)`

```
combinacion(2,[a,b,c])
├─ incluyo a → combinacion(1,[b,c])
│   ├─ incluyo b → combinacion(0,[c]) = []      ⇒ [a,b]
│   └─ no b → combinacion(1,[c])
│       ├─ incluyo c → combinacion(0,[]) = []   ⇒ [a,c]
│       └─ no c → combinacion(1,[]) falla
└─ no a → combinacion(2,[b,c])
    ├─ incluyo b → combinacion(1,[c]) ... ⇒ [b,c]
    └─ no b → combinacion(2,[c]) ... falla
Soluciones: [a,b], [a,c], [b,c]   (C(3,2) = 3, sin [b,a] ni repeticiones)
```

Pruébalo: `?- findall(C, combinacion(2, [a,b,c], C), L).`

### 6.6 ¿Por qué el mejor menú de 3 recetas cuesta $11?

`generar_menus(3, 150, 5, R)` evalúa 120 menús. El más barato es
**huevos a la mexicana + licuado de plátano + pasta con queso**:

- Pasta con queso: hay pasta 500, queso 200 y leche 1000 → no falta nada.
- Huevos a la mexicana: piden 2 jitomates y hay 1 → 1 jitomate = $5. (Huevo, cebolla y tortilla alcanzan.)
- Licuado de plátano: 500 ml de leche (junto con los 250 de la pasta son 750 ≤ 1000, alcanza)
  y 2 plátanos, que no hay → $6.
- Total: **$11**. Si en la web pulsas "Usar este menú", la lista de compras muestra exactamente $11.

### 6.7 Traza de `cocinar(pasta_con_queso)`

1. `validar_receta(pasta_con_queso)` ✔
2. `puede_preparar(pasta_con_queso)` ✔ (pasta 500 ≥ 200, queso 200 ≥ 150, leche 1000 ≥ 250)
3. `Ingredientes = [pasta-200, queso-150, leche-250]`
4. `consumir_ingredientes/1` recursivo → pasta 300, queso 50, leche 750
5. `retractall(menu(pasta_con_queso))` (no estaba en el menú, no pasa nada)
6. `guardar_estado` → se reescribe `datos/estado.pl`

En cambio, `cocinar(tacos)` lanza:
`No se puede preparar tacos; falta: tortilla, carne, cilantro, limon` y no modifica nada.
(La cebolla no aparece porque los tacos piden 1 y hay 1.)

### 6.8 Base dinámica: agregar carne

```prolog
?- agregar_despensa(carne, 500), costo_total(T).
T = 67.          % 162 − 95: la carne sale de la lista; las mismas reglas responden con el nuevo estado
```

---

## 7. Cómo viaja una petición en la web

Ejemplo: el usuario pulsa **"Buscar menús"** en el Planeador (N = 3, presupuesto 150, máx. 5).

```
1. app.js     →  fetch('/api/planear', POST, {"n":3, "presupuesto":150, "max":5})
2. servidor   →  http_dispatch encuentra la ruta  → api_planear(Request)
3. servidor   →  leer_cuerpo: ¿es JSON válido y un objeto?          (si no → 400)
                 campo(B, n, N), campo(B, presupuesto, P), campo(B, max, Max)  (si falta → 400)
4. motor      →  generar_menus(3, 150, 5, Menus)
                 validar_planeacion → findall/menu_valido → combinacion → costo_compra_para
                 → mejor_compra → cubrir ... → msort → primeros
5. servidor   →  responder/3 envuelve la respuesta:
                 {"ok":true, "consulta":"generar_menus(3, 150, 5, R)",
                  "datos":{"menus":[{"recetas":[...], "costo":11}, ...]}}
6. app.js     →  dibuja 5 tarjetas con su botón "Usar este menú"
7. clic en "Usar este menú" → POST /api/menu/reemplazar {"recetas":[...]}
                 → reemplazar_menu/1 (assert/retract + guardar_estado) → recargar() → lista de $11
```

---

## 8. Preproyecto vs. proyecto final

El preproyecto está en `docs/preproyecto_lista_super.pl`.

| Aspecto | Preproyecto | Proyecto final |
|---|---|---|
| Estructura | Un solo archivo | 6 módulos en `src/` + servidor + web |
| Datos | Estáticos | Despensa y menú dinámicos (`assert`/`retract`) con persistencia en archivo |
| Precio | Por unidad, en `producto/4` (p. ej. tortilla $0.5 c/u) | Por **paquete**, en `presentacion/4` |
| Costo | `Cantidad × Precio` → **$144.5** | Mejor combinación de paquetes → **$162** (lo que realmente pagas) |
| Decidir | No: solo calculaba | Sí: mejor compra y planeador con presupuesto |
| Reglas de compra | Solo sobre el menú actual | Parametrizadas por menú (`*_para(Menu, ...)`) |
| Catálogo | 12 productos, 4 recetas | 22 productos, 10 recetas |
| Interfaz | Solo intérprete | Consola + web |
| Pruebas | — | 40 pruebas plunit |

Las consultas del preproyecto (`receta/1`, `disponible/2`, `falta/3`, `puede_preparar/1`,
`requerido_menu/2`, `comprar/2`, `lista_compras/1`, `costo/2`, `costo_total/1`,
`comprar_en_pasillo/3`, `usa/2`, `casi_puede/2`) **siguen funcionando** con el mismo significado.

---

## 9. Elementos del paradigma lógico y dónde están

| Elemento | Dónde verlo |
|---|---|
| Hechos | `producto/3`, `presentacion/4`, `necesita/3` (97); `despensa/2`, `menu/1` |
| Reglas | `falta/3`, `puede_preparar/1`, `comprar/2`, `comprar_en_pasillo/3`, ... |
| Unificación | `casi_puede/2` (`[P]`), cabeza de `cubrir/4` (`pres/3` → `paquete/4`), `member(C-M, ...)` |
| Backtracking | `comprar_en_pasillo/3`; `between/3` en `cubrir/4`; `combinacion/3`; `menu_valido/4` |
| Recursión | `cubrir/4`, `combinacion/3`, `consumir_ingredientes/1`, `primeros/3`, `leer_hechos/1` |
| Negación por falla | `casi_puede/2`: `\+ puede_preparar(R)` |
| Cuantificación universal | `puede_preparar/1` con `forall/2` |
| Agregación | `findall/3`, `setof/3` (con `^`), `aggregate_all/3` (`sum`, `count`) |
| Orden estándar de términos | clave `k(Costo, Sobrante)` + `keysort/2`; `msort/2` en el planeador |
| Corte | `disponible/2`, `cubrir/4`, `unidad_texto/3`, `primeros/3` |
| Base dinámica | `assertz`/`retract`/`retractall` en `acciones.pl` y `estado.pl` |
| Excepciones | `throw(error_usuario(M))` en acciones/planeador; `catch/3` en `responder/3` |
| Generar y probar | `menu_valido/4` |
| Separación lógica/control (Kowalski) | Agregar receta = agregar hechos; ninguna regla cambia |

---

## 10. Preguntas típicas de revisión

**¿Por qué usar el paradigma lógico para este problema?**
Porque es un problema de **representación de conocimiento e inferencia**, no de cálculo
numérico pesado. Las preguntas (qué falta, qué puedo cocinar, qué conviene comprar) son
consultas sobre predicados, y el backtracking da la búsqueda de alternativas sin programarla.

**¿Qué diferencia hay entre hecho, regla, predicado y cláusula?**
Ver 2.1. Predicado = nombre/aridad; hecho = cláusula sin cuerpo; regla = cabeza :- cuerpo;
cláusula = cualquiera de las dos.

**¿Qué pasa si quito el corte de `disponible/2`?**
Al retroceder daría también `D = 0` para productos que sí están: `falta/3` encontraría faltantes
falsos y `puede_preparar/1` fallaría con recetas que sí se pueden preparar.

**¿Cómo se desempata en `mejor_compra/4`?**
Con la clave `k(Costo, Sobrante)`: el orden estándar compara primero el costo y luego el
sobrante. Si empatan ambos, `keysort` es estable y gana la primera alternativa generada.

**¿`cubrir/4` siempre encuentra la opción óptima?**
Sí, porque es **exhaustiva**: genera todas las combinaciones dentro de la cota (⌈Restante/Contenido⌉
por presentación) y `mejor_compra/4` elige la mínima.

**¿Por qué se ordenan las presentaciones de mayor a menor?**
Para recorrerlas de forma determinista: la recursión decide primero cuántos paquetes grandes
comprar y deja el resto a los chicos, y la última presentación se resuelve directo (caso base).
El resultado óptimo no depende del orden porque se prueban todas las alternativas.

**¿Cuántos menús evalúa el planeador y por qué no escala?**
C(n, k). Con 10 recetas y 3 por menú son 120. Con 100 recetas serían 161 700, y además cada
menú ejecuta `mejor_compra/4` por producto. Como trabajo futuro se propone poda más fuerte o CLP(FD).

**¿Qué es la suposición de mundo cerrado y cómo afecta?**
Lo que no está en la base se considera falso. Un producto no registrado en la despensa vale 0
(`disponible/2`) aunque físicamente lo tengas.

**¿Dónde está la lógica: en JavaScript o en Prolog?**
Toda en Prolog. JS solo hace `fetch` y dibuja. Cada sección muestra la consulta Prolog que la produjo.

**¿Cómo se evita que el usuario rompa el sistema con datos raros?**
Validación antes de modificar (acciones), conversión segura de texto a átomo solo si existe,
cantidades enteras positivas, nunca se evalúa texto como término, errores 400 con mensaje.

**¿Cómo se guarda el estado?**
Cada acción reescribe `datos/estado.pl` con `portray_clause/2`. Al iniciar se lee término por
término aceptando solo `despensa/2` y `menu/1`. Reiniciar borra el archivo.

**¿Por qué las pruebas no borran mis datos?**
Usan `datos/estado_pruebas.pl` (vía `usar_archivo_estado/1`) y lo borran al salir.

**¿Por qué `msort` y no `sort` en `generar_menus/4`?**
`sort/2` elimina elementos repetidos; `msort/2` ordena conservándolos.

**¿Qué hace `P^C^` en `setof`?**
Indica que esas variables están "existencialmente cuantificadas": `setof` no agrupa resultados
por sus valores. Sin `^`, `receta/1` daría grupos separados por producto y cantidad.

**¿Por qué el servidor usa `once/1`?**
Una petición HTTP debe producir una sola respuesta; `once` toma la primera solución y descarta
puntos de elección.

---

## 11. Ejercicios prácticos

Hazlos en la consola (`swipl lista_super.pl`) y empieza siempre con `?- reiniciar.`

**E1.** ¿Qué recetas usan cebolla?
> `?- findall(R, usa(cebolla, R), L).`

**E2.** ¿Cuánto cuesta comprar 25 tortillas? ¿Qué paquetes elige?
> `?- mejor_compra(tortilla, 25, Pk, C).` → 1 paquete de 30 ($15), más barato que 3 de 10 ($18).

**E3.** ¿Cuál sería la lista de compras si el menú fuera solo `[ensalada]`, *sin cambiar* el menú actual?
> `?- lista_compras_para([ensalada], L), costo_compra_para([ensalada], C).`
> (Esto es exactamente lo que hace el planeador con cada candidato.)

**E4.** ¿Cuántos menús de 2 recetas existen?
> `?- findall(M, (findall(R, receta(R), Rs), combinacion(2, Rs, M)), L), length(L, N).` → N = 45.

**E5.** ¿Qué menús de 2 recetas cuestan ≤ $20?
> `?- generar_menus(2, 20, 200, R).`

**E6.** Verifica que el sistema no deja consumir de más:
> `?- catch(consumir(aceite, 99999), error_usuario(M), true).` → M = "No hay suficiente aceite: hay 1000 y se pidieron 99999".

**E7.** Cocina pasta con queso dos veces. ¿Qué pasa la segunda vez y por qué?
> La primera deja queso = 50; la segunda falla porque la receta pide 150: "No se puede preparar pasta_con_queso; falta: queso".

**E8. (Modificar el conocimiento)** En una copia del proyecto, agrega una presentación
`presentacion(carne, 'paquete 250 g', 250, 50).` ¿Cambia el costo para 1200 g?
> Ahora aparece la alternativa 1 kg + 250 g = $230 (sobrante 50). No cambiaste ninguna regla:
> eso demuestra la separación entre conocimiento y control.

**E9. (Escribir una regla)** Define `receta_sin_compras(R)`: recetas que se pueden preparar sin comprar nada.
> Es exactamente `puede_preparar/1`. Variante: recetas cuyo costo de compra es ≤ $10:
> ```prolog
> barata(R, C) :- receta(R), costo_compra_para([R], C), C =< 10.
> ```

**E10. (Entender el corte)** Copia `disponible/2` sin el corte con otro nombre (`disp2/2`) y
consulta `?- disp2(tortilla, D).` pidiendo más soluciones con `;`. Explica lo que ves.

**E11. (Pruebas)** Corre las pruebas y localiza la que verifica los 120 menús.
> `swipl -g run_tests -t halt tests/pruebas.pl`; está en el grupo `planeador`: `todos_los_menus_de_3`.

**E12. (API)** Con el servidor levantado, consulta la lista desde otra terminal:
> `curl.exe http://localhost:8080/api/lista` y busca `"total":162`.

---

## 12. Problemas comunes

| Síntoma | Causa / solución |
|---|---|
| `swipl` no se reconoce | No se agregó al PATH. Reinstala marcando la opción o usa `& "C:\Program Files\swipl\bin\swipl.exe" ...` |
| Los números no coinciden con la guía | El estado cambió. `?- reiniciar.` o botón "Reiniciar datos" |
| El puerto 8080 está ocupado | Ya hay otro servidor corriendo; ciérralo (`halt.` en su terminal) |
| La consulta en consola "se queda esperando" | Prolog espera `;` (otra solución) o Enter (terminar) |
| Escribes `<=` y da error | En Prolog es `=<` |
| `X = 3 + 2` no da 5 | Usa `X is 3 + 2` |
| Los acentos se ven mal en la terminal | Usa una terminal UTF-8 (Windows Terminal) |
| Las pruebas fallan después de modificar datos | No deberían: usan otro archivo. Si fallan, revisa que no editaste `src/` |

---

## 13. Glosario

- **Aridad:** número de argumentos de un predicado.
- **Átomo:** constante simbólica (`carne`, `tacos`).
- **Backtracking:** volver a la última elección pendiente y probar otra alternativa.
- **Base de conocimiento:** conjunto de hechos y reglas del sistema.
- **Caso base / caso recursivo:** condición de paro y paso que reduce el problema.
- **Corte (`!`):** elimina las alternativas pendientes del predicado actual.
- **Generar y probar:** generar candidatos y descartar los que no cumplen una condición.
- **Mundo cerrado:** lo no demostrable se considera falso.
- **Negación por falla (`\+`):** "no se puede demostrar".
- **Orden estándar de términos:** orden total de Prolog para comparar cualquier par de términos.
- **Presentación comercial:** paquete en que se vende un producto (bolsa de 500 g, paquete de 10 piezas).
- **Resolución SLD:** mecanismo con que Prolog demuestra metas (primera cláusula que unifica, cuerpo de izquierda a derecha).
- **Sistema experto:** programa que razona sobre conocimiento de un dominio para responder o decidir.
- **Sobrante:** unidades compradas por encima de lo necesario.
- **Unificación:** encontrar valores de variables que hagan iguales dos términos.

---

## 14. Checklist final

Marca cada punto cuando puedas explicarlo **sin ver el código**:

- [ ] Qué problema resuelve el sistema y cuáles son las 4 ampliaciones.
- [ ] Diferencia entre predicado, hecho, regla y cláusula, con un ejemplo del proyecto de cada uno.
- [ ] Qué hay en cada archivo de `src/` y en qué orden se cargan.
- [ ] Por qué `disponible/2` necesita el corte.
- [ ] Cómo funciona `casi_puede/2` (negación por falla + `[P]`).
- [ ] Calcular a mano la lista de compras del estado inicial y llegar a $162.
- [ ] Trazar `cubrir/4` para carne 1200 g y explicar por qué gana $275.
- [ ] Explicar el truco de `k(Costo, Sobrante)` con `keysort/2`.
- [ ] Trazar `combinacion/3` con una lista pequeña y justificar C(10,3) = 120.
- [ ] Explicar *generar y probar* en `menu_valido/4` y por qué el mejor menú cuesta $11.
- [ ] Qué validan las acciones y por qué validan **antes** de modificar.
- [ ] Cómo se guarda, se carga y se reinicia el estado.
- [ ] El recorrido completo de una petición web (fetch → handler → responder → JSON → dibujo).
- [ ] Las medidas de seguridad del servidor.
- [ ] Qué verifican las 40 pruebas y por qué no tocan tus datos.
- [ ] Ventajas y limitaciones del paradigma lógico en este proyecto.
- [ ] Diferencias con el preproyecto ($144.5 contra $162 y por qué).
