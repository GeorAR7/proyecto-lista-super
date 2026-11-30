# Especificación del proyecto final — Sistema experto de lista del súper (Prolog + Web)

> Documento de instrucciones para Claude Code. Léelo completo antes de escribir código.
> Trabaja **por fases**, en orden, y no avances a la siguiente fase hasta que las pruebas de la actual pasen.

---

## 0. Contexto

- Materia: Lenguajes de Programación (BUAP, FCC). Actividad final: "implementar una solución con al menos dos elementos del paradigma lógico, generar un artículo (IEEE/LNCS) y demostrar su funcionamiento".
- Base: el preproyecto `lista_super.pl` (ya entregado). El proyecto final **amplía** ese preproyecto; no lo reemplaza.
- Paradigma: **lógico**. Lenguaje: **SWI-Prolog ≥ 9** (verifica con `swipl --version`; si no está instalado, instálalo con el gestor de paquetes del sistema o indica al usuario cómo hacerlo).

### Alcance: exactamente 4 ampliaciones

| # | Ampliación | Elemento lógico que demuestra |
|---|---|---|
| 1 | **Despensa dinámica**: agregar/consumir productos, cocinar recetas, modificar el menú | Base de conocimiento dinámica (`assert`/`retract`) |
| 2 | **Presentaciones comerciales**: comprar por paquete (1 kg, docena…) con el menor costo | Recursión + backtracking (`between/3`) |
| 3 | **Planeador de menús con presupuesto**: "menús de N recetas que cuesten ≤ $X" | Backtracking / búsqueda combinatoria recursiva |
| 6 | **Interfaz web** servida por SWI-Prolog | Prolog como motor de inferencia detrás de una interfaz |

**Fuera de alcance (NO implementar):** caducidad/fechas, restricciones alimentarias o alergias, explicación de compras, usuarios/login, base de datos externa.

### Regla de oro de la arquitectura
**Toda la lógica vive en Prolog.** El servidor HTTP solo traduce JSON ⇄ consultas a predicados. El JavaScript del navegador solo muestra datos y envía formularios: **no calcula nada** (ni sumas, ni costos, ni filtros, ni ordenamientos). Esto es requisito para justificar el paradigma en el artículo.

### Convenciones
- Archivos `.pl` con `:- encoding(utf8).` en la primera línea.
- Comentarios y nombres de predicados en **español**, sin acentos en los identificadores (`cebolla`, `limon`, `jitomate`).
- Cada predicado público lleva un comentario de cabecera estilo PlDoc: `%! nombre(+Entrada, -Salida) is det/nondet/semidet.` y una línea de qué hace.
- `assert`/`retract` solo en `src/acciones.pl` y `src/estado.pl`.
- **Conservar los nombres y significado** de todos los predicados del preproyecto (`receta/1`, `disponible/2`, `falta/3`, `puede_preparar/1`, `requerido_menu/2`, `comprar/2`, `lista_compras/1`, `costo/2`, `costo_total/1`, `comprar_en_pasillo/3`, `usa/2`, `casi_puede/2`). Su implementación interna puede cambiar, pero deben seguir respondiendo las mismas consultas.

---

## 1. Estructura del proyecto

```
proyecto_lista_super/
├── ESPECIFICACION.md
├── README.md                  # cómo instalar, correr y probar
├── lista_super.pl             # punto de entrada consola: carga todo
├── servidor.pl                # punto de entrada web: carga lista_super.pl y levanta HTTP
├── src/
│   ├── base_conocimiento.pl   # hechos ESTÁTICOS: producto/3, presentacion/4, necesita/3
│   ├── estado.pl              # declaraciones dynamic + carga/guardado del estado
│   ├── reglas.pl              # reglas de inferencia del preproyecto (parametrizadas por menú)
│   ├── compras.pl             # presentaciones y mejor compra (ampliación 2)
│   ├── planeador.pl           # menús con presupuesto (ampliación 3)
│   └── acciones.pl            # modificación del estado (ampliación 1)
├── datos/
│   ├── estado_inicial.pl      # estado de fábrica (despensa y menú)
│   └── estado.pl              # estado actual (se genera/sobrescribe automáticamente)
├── web/
│   ├── index.html
│   ├── estilos.css
│   └── app.js
├── tests/
│   └── pruebas.pl             # pruebas plunit
└── docs/
    ├── resultados_consola.txt # salidas reales de las consultas de demostración
    └── notas_para_articulo.md # mapeo funcionalidad → elemento del paradigma lógico
```

- `swipl lista_super.pl` → carga todo y deja el intérprete listo para consultas.
- `swipl servidor.pl` → levanta la web en `http://localhost:8080`.
- `swipl -g run_tests -t halt tests/pruebas.pl` → corre todas las pruebas.

---

## 2. Base de conocimiento estática (`src/base_conocimiento.pl`)

### 2.1 Productos — `producto(Nombre, Unidad, Pasillo)`

> Cambios respecto al preproyecto: el precio se mueve a `presentacion/4`; aceite y leche pasan a mililitros; se agregan 10 productos.

| Nombre | Unidad | Pasillo |
|---|---|---|
| tortilla | pieza | panaderia |
| carne | gramo | carnes |
| cebolla | pieza | frutas_verduras |
| cilantro | manojo | frutas_verduras |
| limon | pieza | frutas_verduras |
| jitomate | pieza | frutas_verduras |
| huevo | pieza | lacteos |
| leche | mililitro | lacteos |
| queso | gramo | lacteos |
| pasta | gramo | abarrotes |
| arroz | gramo | abarrotes |
| aceite | mililitro | abarrotes |
| frijol | gramo | abarrotes |
| pollo | gramo | carnes |
| papa | pieza | frutas_verduras |
| zanahoria | pieza | frutas_verduras |
| lechuga | pieza | frutas_verduras |
| crema | mililitro | lacteos |
| chile | pieza | frutas_verduras |
| pan | rebanada | panaderia |
| jamon | gramo | salchichoneria |
| platano | pieza | frutas_verduras |

### 2.2 Presentaciones comerciales — `presentacion(Producto, Descripcion, Contenido, Precio)`

`Contenido` en la unidad del producto; `Precio` en pesos por paquete. `Descripcion` es un átomo entre comillas simples.

| Producto | Descripcion | Contenido | Precio |
|---|---|---|---|
| tortilla | 'paquete 10 piezas' | 10 | 6 |
| tortilla | 'paquete 30 piezas' | 30 | 15 |
| carne | 'paquete 500 g' | 500 | 95 |
| carne | 'paquete 1 kg' | 1000 | 180 |
| cebolla | 'pieza' | 1 | 6 |
| cilantro | 'manojo' | 1 | 10 |
| limon | 'pieza' | 1 | 2 |
| limon | 'bolsa 12 piezas' | 12 | 18 |
| jitomate | 'pieza' | 1 | 5 |
| jitomate | 'bolsa 6 piezas' | 6 | 25 |
| huevo | 'docena' | 12 | 40 |
| huevo | 'tapa 30 piezas' | 30 | 90 |
| leche | 'litro' | 1000 | 28 |
| queso | 'paquete 200 g' | 200 | 35 |
| queso | 'paquete 400 g' | 400 | 60 |
| pasta | 'paquete 200 g' | 200 | 12 |
| pasta | 'paquete 500 g' | 500 | 22 |
| arroz | 'bolsa 500 g' | 500 | 18 |
| arroz | 'bolsa 1 kg' | 1000 | 30 |
| aceite | 'botella 500 ml' | 500 | 30 |
| aceite | 'botella 1 L' | 1000 | 45 |
| frijol | 'bolsa 500 g' | 500 | 22 |
| frijol | 'bolsa 1 kg' | 1000 | 40 |
| pollo | 'paquete 500 g' | 500 | 60 |
| pollo | 'paquete 1 kg' | 1000 | 110 |
| papa | 'pieza' | 1 | 4 |
| zanahoria | 'pieza' | 1 | 3 |
| lechuga | 'pieza' | 1 | 15 |
| crema | 'vaso 200 ml' | 200 | 20 |
| crema | 'vaso 450 ml' | 450 | 38 |
| chile | 'pieza' | 1 | 1 |
| pan | 'bolsa 20 rebanadas' | 20 | 45 |
| jamon | 'paquete 250 g' | 250 | 45 |
| platano | 'pieza' | 1 | 3 |

### 2.3 Recetas — `necesita(Receta, Producto, Cantidad)`

Las 4 del preproyecto (con aceite y leche corregidos a ml) + 6 nuevas = **10 recetas** (necesarias para que el planeador tenga opciones).

```prolog
necesita(tacos, tortilla, 12).
necesita(tacos, carne, 500).
necesita(tacos, cebolla, 1).
necesita(tacos, cilantro, 1).
necesita(tacos, limon, 3).

necesita(huevos_a_la_mexicana, huevo, 4).
necesita(huevos_a_la_mexicana, jitomate, 2).
necesita(huevos_a_la_mexicana, cebolla, 1).
necesita(huevos_a_la_mexicana, tortilla, 6).

necesita(pasta_con_queso, pasta, 200).
necesita(pasta_con_queso, queso, 150).
necesita(pasta_con_queso, leche, 250).

necesita(arroz_rojo, arroz, 250).
necesita(arroz_rojo, jitomate, 2).
necesita(arroz_rojo, cebolla, 1).
necesita(arroz_rojo, aceite, 30).

necesita(enfrijoladas, tortilla, 8).
necesita(enfrijoladas, frijol, 300).
necesita(enfrijoladas, queso, 100).
necesita(enfrijoladas, crema, 100).
necesita(enfrijoladas, cebolla, 1).

necesita(sopa_de_verduras, papa, 2).
necesita(sopa_de_verduras, zanahoria, 2).
necesita(sopa_de_verduras, jitomate, 2).
necesita(sopa_de_verduras, cebolla, 1).
necesita(sopa_de_verduras, aceite, 15).

necesita(pollo_en_salsa, pollo, 600).
necesita(pollo_en_salsa, jitomate, 3).
necesita(pollo_en_salsa, chile, 2).
necesita(pollo_en_salsa, cebolla, 1).
necesita(pollo_en_salsa, aceite, 30).

necesita(ensalada, lechuga, 1).
necesita(ensalada, jitomate, 2).
necesita(ensalada, zanahoria, 1).
necesita(ensalada, limon, 2).

necesita(sandwiches, pan, 8).
necesita(sandwiches, jamon, 200).
necesita(sandwiches, queso, 100).
necesita(sandwiches, jitomate, 1).

necesita(licuado_de_platano, leche, 500).
necesita(licuado_de_platano, platano, 2).
```

---

## 3. Estado dinámico (`src/estado.pl`, `datos/estado_inicial.pl`)

### 3.1 Predicados dinámicos

```prolog
:- dynamic despensa/2.   % despensa(Producto, Cantidad)  — a lo más un hecho por producto, Cantidad > 0
:- dynamic menu/1.       % menu(Receta)                  — sin duplicados
```

### 3.2 Estado inicial (`datos/estado_inicial.pl`) — EXACTO

```prolog
despensa(tortilla, 10).
despensa(cebolla,  1).
despensa(huevo,    6).
despensa(jitomate, 1).
despensa(pasta,    500).
despensa(queso,    200).
despensa(leche,    1000).
despensa(aceite,   1000).

menu(tacos).
menu(huevos_a_la_mexicana).
menu(arroz_rojo).
```

### 3.3 Persistencia

- `cargar_estado/0`: si existe `datos/estado.pl`, lo carga; si no, carga `datos/estado_inicial.pl`. Antes de cargar, `retractall(despensa(_,_))` y `retractall(menu(_))`. Leer los archivos con `read_term/2` cláusula por cláusula y hacer `assertz` solo de términos `despensa/2` y `menu/1` (ignorar cualquier otra cosa).
- `guardar_estado/0`: escribe los hechos dinámicos en `datos/estado.pl` con `portray_clause/2` (UTF-8, con `:- encoding(utf8).` al inicio).
- `reiniciar_estado/0`: borra `datos/estado.pl` si existe y carga el inicial.
- Toda acción de `acciones.pl` que modifique el estado llama a `guardar_estado/0` al final si tuvo éxito.
- `lista_super.pl` llama a `cargar_estado/0` con `:- initialization(cargar_estado).`

---

## 4. Reglas de inferencia (`src/reglas.pl`)

### 4.1 Reglas del preproyecto

```prolog
receta(R)            % recetas sin repetir (setof sobre necesita/3)
disponible(P, D)     % cantidad en despensa; 0 si no está (igual que el preproyecto)
falta(R, P, C)       % igual que antes
puede_preparar(R)    % igual que antes (forall)
usa(P, R)            % igual que antes
casi_puede(R, P)     % igual que antes
```

### 4.2 Reglas parametrizadas por menú (necesarias para el planeador)

El planeador evalúa menús hipotéticos, así que el cálculo de compras debe aceptar una **lista de recetas**:

```prolog
%! requerido(+Menu:list, ?P, -Total) is nondet.     % total de P que piden las recetas de Menu (cada P una vez)
%! comprar_para(+Menu, ?P, -Cantidad) is nondet.    % Total - disponible, si Total > disponible
%! lista_compras_para(+Menu, -Lista) is det.        % [P-C, ...] en orden alfabético; [] si no falta nada
%! costo_compra_para(+Menu, -Costo) is det.         % suma de mejor_compra/4 de cada producto de la lista; 0 si vacía
```

Las reglas del preproyecto se definen **sobre el menú actual**:

```prolog
menu_actual(L) :- findall(R, menu(R), L).
requerido_menu(P, T)   :- menu_actual(M), requerido(M, P, T).
comprar(P, C)          :- menu_actual(M), comprar_para(M, P, C).
lista_compras(L)       :- menu_actual(M), lista_compras_para(M, L).
costo(P, Costo)        :- comprar(P, C), mejor_compra(P, C, _, Costo).
costo_total(T)         :- menu_actual(M), costo_compra_para(M, T).
comprar_en_pasillo(Pa, P, C) :- comprar(P, C), producto(P, _, Pa).
```

---

## 5. Ampliación 2 — Presentaciones y mejor compra (`src/compras.pl`)

Dado que hay que comprar `C` unidades de `P`, elegir **cuántos paquetes de cada presentación** comprar para cubrir al menos `C` con el **menor costo**; en empate, el **menor sobrante**.

```prolog
%! presentaciones(+P, -Lista) is det.
%  Lista = [pres(Descripcion, Contenido, Precio), ...] ordenada por Contenido descendente.
%! mejor_compra(+P, +Cantidad, -Paquetes, -Costo) is det.
%  Paquetes = [paquete(Descripcion, Contenido, Precio, N), ...]  (solo N > 0)
%! sobrante(+P, +Cantidad, -Sobrante) is det.   % contenido total comprado - Cantidad
```

Implementación **obligatoria** con recursión explícita sobre la lista de presentaciones (no usar clpfd ni bibliotecas de optimización):

```prolog
% cubrir(+Restante, +Presentaciones, -Seleccion, -Costo)
% Caso base: una sola presentación → N is max(0, ceiling(Restante/Contenido)).
% Caso recursivo: para la primera presentación prueba N en 0..ceiling(Restante/Contenido)
%                 con between/3 (backtracking), resta N*Contenido y recurre con el resto.
% Si Restante =< 0, todo lo que sigue es 0.
```

`mejor_compra/4` junta todas las soluciones de `cubrir/4` con `findall`, con clave `k(Costo, Sobrante)`, y toma la mínima (`msort`/`keysort`).

Ejemplos que DEBEN cumplirse:

| Consulta | Resultado |
|---|---|
| `mejor_compra(carne, 500, Pk, C)` | `C = 95`, `Pk = [paquete('paquete 500 g', 500, 95, 1)]` |
| `mejor_compra(carne, 1200, Pk, C)` | `C = 275` (1 de 1 kg + 1 de 500 g; sobrante 300) |
| `mejor_compra(tortilla, 8, _, C)` | `C = 6` |
| `mejor_compra(jitomate, 3, _, C)` | `C = 15` (3 piezas, no la bolsa) |
| `mejor_compra(arroz, 250, _, C)` | `C = 18` |

---

## 6. Ampliación 3 — Planeador de menús con presupuesto (`src/planeador.pl`)

```prolog
%! combinacion(+N, +Lista, -Comb) is nondet.
%  Combinaciones de N elementos sin repetir y sin permutaciones. Recursiva:
%    combinacion(0, _, []).
%    combinacion(N, [X|Xs], [X|Ys]) :- N > 0, N1 is N-1, combinacion(N1, Xs, Ys).
%    combinacion(N, [_|Xs], Ys)     :- N > 0, combinacion(N, Xs, Ys).

%! menu_valido(+N, +Presupuesto, -Menu, -Costo) is nondet.
%  Menu = N recetas distintas (combinacion sobre la lista ordenada de receta/1);
%  Costo = costo_compra_para(Menu); Costo =< Presupuesto.

%! generar_menus(+N, +Presupuesto, +Max, -Resultados) is det.
%  Resultados = lista de menu(Recetas, Costo) ordenada por Costo ascendente
%  (desempate: orden alfabético de Recetas), con a lo más Max elementos.
```

- Validaciones: `N` entero entre 1 y el número de recetas; `Presupuesto >= 0`; `Max` entero entre 1 y 200. Si no se cumplen → `throw(error_usuario(Mensaje))`.
- Si ningún menú cabe en el presupuesto, `Resultados = []` (no falla).
- El costo de cada menú se calcula con la **despensa actual** (lo que ya hay no se compra).

---

## 7. Ampliación 1 — Despensa dinámica (`src/acciones.pl`)

Todas validan sus argumentos y, si algo es inválido, lanzan `throw(error_usuario(Mensaje))` con `Mensaje` un string en español. Si tienen éxito, llaman a `guardar_estado/0`.

```prolog
agregar_despensa(+P, +Cantidad)   % P existe en producto/3; Cantidad entero > 0. Si ya hay, suma (retract + assert).
consumir(+P, +Cantidad)           % Error si disponible(P) < Cantidad. Si queda 0, retracta el hecho.
eliminar_producto(+P)             % quita P de la despensa (si no está, no hace nada)
agregar_menu(+R)                  % R debe ser receta; no duplicar
quitar_menu(+R)                   % si no estaba, no hace nada
reemplazar_menu(+ListaRecetas)    % borra el menú y agrega las recetas dadas (todas deben existir)
cocinar(+R)                       % error si \+ puede_preparar(R); consume cada ingrediente
                                  % (recursión sobre la lista de ingredientes: consumir_ingredientes/1)
                                  % y quita R del menú si estaba
reiniciar                         % reiniciar_estado/0
```

---

## 8. Ampliación 6 — Servidor web (`servidor.pl`)

### 8.1 Tecnología
- `library(http/thread_httpd)`, `library(http/http_dispatch)`, `library(http/http_json)`, `library(http/http_files)`, `library(http/http_parameters)`.
- Escuchar **solo en localhost**: `http_server(http_dispatch, [port(localhost:8080)])`.
- Archivos estáticos de `web/` con `http_reply_from_files`; `/` sirve `web/index.html`.
- Al iniciar imprimir: `Servidor listo en http://localhost:8080  (escribe halt. para salir)`.

### 8.2 Seguridad y conversión
- **Nunca** usar `term_to_atom`, `atom_to_term` ni `read_term` con datos del usuario.
- Convertir strings de JSON a átomos **solo** si corresponden a un producto o receta existente (`atom_string/2` + verificación con `producto/3` o `receta/1`). Si no existe → HTTP 400 con mensaje claro.
- Cantidades: validar que sean enteros positivos.
- Envolver cada handler en `catch/3`: `error_usuario(M)` → HTTP 400 `{"ok":false,"error":M}`; cualquier otra excepción → HTTP 500 con el mensaje.

### 8.3 Formato de respuesta
```json
{ "ok": true, "consulta": "lista_compras(L)", "datos": { ... } }
```
`consulta` es el texto del predicado principal que se ejecutó; la web lo muestra para evidenciar que la respuesta la dio Prolog.

### 8.4 Endpoints

| Método | Ruta | Cuerpo | Predicados usados | `datos` |
|---|---|---|---|---|
| GET | `/api/estado` | — | `despensa/2`, `producto/3`, `menu/1` | despensa (producto, cantidad, unidad, pasillo), menú |
| GET | `/api/catalogo` | — | `producto/3`, `presentaciones/2` | productos con unidad, pasillo y presentaciones |
| GET | `/api/recetas` | — | `receta/1`, `necesita/3`, `puede_preparar/1`, `falta/3`, `menu/1` | por receta: ingredientes (con unidad), puede_preparar, faltantes, en_menu |
| GET | `/api/lista` | — | `comprar_en_pasillo/3`, `mejor_compra/4`, `costo_total/1` | por pasillo: [producto, cantidad, unidad, paquetes, costo]; total |
| GET | `/api/sugerencias` | — | `puede_preparar/1`, `casi_puede/2` | dos listas |
| POST | `/api/despensa/agregar` | `{producto, cantidad}` | `agregar_despensa/2` | estado |
| POST | `/api/despensa/consumir` | `{producto, cantidad}` | `consumir/2` | estado |
| POST | `/api/despensa/eliminar` | `{producto}` | `eliminar_producto/1` | estado |
| POST | `/api/menu/agregar` | `{receta}` | `agregar_menu/1` | menú |
| POST | `/api/menu/quitar` | `{receta}` | `quitar_menu/1` | menú |
| POST | `/api/menu/reemplazar` | `{recetas:[...]}` | `reemplazar_menu/1` | menú |
| POST | `/api/cocinar` | `{receta}` | `cocinar/1` | estado |
| POST | `/api/planear` | `{n, presupuesto, max}` | `generar_menus/4` | lista de menús (recetas, costo) |
| POST | `/api/reiniciar` | — | `reiniciar/0` | estado |

---

## 9. Interfaz web (`web/`)

- HTML + CSS + JavaScript **vanilla** (`fetch`). Sin librerías externas ni CDN (debe funcionar sin internet). Todo en español.
- Diseño limpio y responsivo, apto para proyectar (letra legible, buen contraste).
- Encabezado: título del sistema, indicador "Motor: SWI-Prolog" y botón **"Reiniciar datos"** (confirmación dentro de la página, **no** `alert/confirm/prompt` nativos).
- **Pestañas:**
  1. **Despensa**: tabla (producto, cantidad, unidad, pasillo) con botón eliminar por fila; formulario para agregar (producto desde `<select>` del catálogo, cantidad); formulario para consumir.
  2. **Recetas y menú**: tarjetas por receta con ingredientes e insignias "Se puede preparar" / "Le falta: …" / "En el menú"; botones Agregar al menú / Quitar / Cocinar (Cocinar deshabilitado si no se puede preparar).
  3. **Lista de compras**: agrupada por pasillo; por producto: cantidad que falta, paquetes sugeridos (ej. "1 × paquete 500 g") y costo; **total** al final. Mensaje "No hace falta comprar nada" si está vacía.
  4. **Planeador**: inputs número de recetas, presupuesto y máximo de resultados; resultados en tarjetas (recetas, costo) con botón **"Usar este menú"** (`/api/menu/reemplazar`) que después lleva a la pestaña Lista de compras.
  5. **Sugerencias**: "Puedes preparar ya" y "Te falta solo un producto".
- Cada sección muestra en pequeño la consulta Prolog que la generó (campo `consulta`), p. ej. `?- lista_compras(L).`
- Errores del servidor se muestran en un aviso dentro de la página.
- Después de cada acción se recargan los datos afectados.

---

## 10. Pruebas (`tests/pruebas.pl`, plunit)

Cada prueba arranca con `reiniciar_estado` (setup) y vuelve a llamarlo en cleanup, para no dejar modificado `datos/estado.pl`.

Valores esperados con el estado inicial:

```prolog
lista_compras(L)        → L == [arroz-250, carne-500, cebolla-2, cilantro-1, jitomate-3, limon-3, tortilla-8]
costo_total(T)          → T =:= 162
disponible(cebolla, D)  → D == 1
disponible(carne, D)    → D == 0
findall(R, puede_preparar(R), L), sort → [pasta_con_queso]
findall(R-P, casi_puede(R, P), L), sort → [huevos_a_la_mexicana-jitomate, licuado_de_platano-platano]
mejor_compra(carne, 1200, _, C)       → C =:= 275
mejor_compra(carne, 500, Pk, 95)      → Pk == [paquete('paquete 500 g', 500, 95, 1)]
mejor_compra(tortilla, 8, _, 6), mejor_compra(jitomate, 3, _, 15), mejor_compra(arroz, 250, _, 18)
```

Más pruebas obligatorias:
- `findall(C, combinacion(2, [a,b,c], C), L)` → `[[a,b],[a,c],[b,c]]`.
- `generar_menus(3, 100000, 200, R)` → `length(R, 120)` (C(10,3)); costos en orden ascendente.
- `generar_menus(3, 150, 200, R)`: todo menú tiene 3 recetas distintas y costo ≤ 150.
- `generar_menus(1, 0, 10, R)` → `R == [menu([pasta_con_queso], 0)]` (la única receta que no requiere comprar nada).
- `generar_menus(0, 100, 10, _)` lanza `error_usuario(_)`.
- `agregar_despensa(carne, 500)` → `disponible(carne, 500)` y `carne` ya no está en `lista_compras/1`.
- `agregar_despensa(tortilla, 5)` → `disponible(tortilla, 15)` (suma, un solo hecho).
- `consumir(tortilla, 4)` → `disponible(tortilla, 6)`; `consumir(tortilla, 10)` → no queda hecho `despensa(tortilla, _)`.
- `consumir(carne, 1)` lanza `error_usuario(_)`.
- `cocinar(pasta_con_queso)` → `disponible(pasta, 300)`, `disponible(queso, 50)`, `disponible(leche, 750)`.
- `cocinar(tacos)` lanza `error_usuario(_)`.
- `agregar_despensa(unicornio, 1)` lanza `error_usuario(_)`.
- `reemplazar_menu([ensalada])` → `menu_actual([ensalada])`.
- Persistencia: tras `agregar_despensa(arroz, 100)`, `cargar_estado` → `disponible(arroz, 100)`.

Si algún valor esperado no coincide, **primero revisa la implementación contra esta especificación**; solo si la especificación tiene un error aritmético evidente, corrige la prueba y anótalo en el README en "Notas de implementación".

---

## 11. Documentación para el artículo (`docs/`)

### 11.1 `docs/resultados_consola.txt`
Crea un predicado `demo/0` (en `lista_super.pl` o `docs/demo_consola.pl`) que, partiendo del estado inicial, imprima cada consulta y su resultado:

1. `lista_compras(L).`
2. `costo_total(T).`
3. `comprar_en_pasillo(frutas_verduras, P, C).` (todas las soluciones)
4. `mejor_compra(carne, 1200, Pk, C).`
5. `puede_preparar(R).` y `casi_puede(R, P).`
6. `generar_menus(3, 150, 5, R).`
7. `agregar_despensa(carne, 500)` y luego `lista_compras(L)` y `costo_total(T)`.
8. `cocinar(pasta_con_queso)` y luego `disponible/2` de pasta, queso y leche.

Guarda la salida real en `docs/resultados_consola.txt` y al terminar restaura el estado inicial.

### 11.2 `docs/notas_para_articulo.md`
- Tabla: ampliación/funcionalidad → predicados → elemento del paradigma lógico (hechos, reglas, unificación, backtracking, recursión, negación por falla, `forall`, `findall`/`setof`/`aggregate_all`, base dinámica con `assert`/`retract`, corte).
- Conteo de hechos y reglas, y líneas por archivo (`wc -l`).
- Un párrafo de decisiones de diseño: por qué la lógica no está en JS, por qué `cubrir/4` es recursivo, por qué se parametrizó el cálculo por menú.
- Diferencias respecto al preproyecto (unidades en ml, precio por presentación, costo total ahora 162 en vez de 144.5 porque se compran paquetes completos).

---

## 12. Fases de trabajo

1. **Fase 1 — Reestructurar**: carpetas, `base_conocimiento.pl`, `estado.pl`, `estado_inicial.pl`, `reglas.pl` (con `mejor_compra` provisional de costo 0). Pruebas de lista_compras, disponible, puede_preparar, casi_puede.
2. **Fase 2 — Presentaciones** (ampliación 2): `compras.pl`; conectar `costo/2` y `costo_total/1`. Pruebas de costos.
3. **Fase 3 — Planeador** (ampliación 3): `planeador.pl`. Pruebas.
4. **Fase 4 — Despensa dinámica** (ampliación 1): `acciones.pl` + persistencia. Pruebas.
5. **Fase 5 — Servidor** (ampliación 6): `servidor.pl` con todos los endpoints. Probar cada uno con `curl` y anotar ejemplos en el README.
6. **Fase 6 — Web** (ampliación 6): `web/index.html`, `estilos.css`, `app.js`. Verificar todas las pestañas.
7. **Fase 7 — Documentación**: README, `resultados_consola.txt`, `notas_para_articulo.md`.

Al final de cada fase: correr `swipl -g run_tests -t halt tests/pruebas.pl` y reportar el resultado. Al terminar, mostrar un resumen con archivos creados, número de pruebas que pasan y cómo arrancar la demo.

---

## 13. Criterios de aceptación

- [ ] `swipl lista_super.pl` carga sin warnings y las consultas del preproyecto siguen funcionando.
- [ ] `swipl servidor.pl` levanta la web en `http://localhost:8080`.
- [ ] Todas las pruebas plunit pasan.
- [ ] El JavaScript no contiene cálculos de negocio (solo `fetch` y renderizado).
- [ ] `cubrir/4`, `combinacion/3` y `consumir_ingredientes/1` son recursivos.
- [ ] `assert`/`retract` aparecen solo en `acciones.pl` y `estado.pl`.
- [ ] El estado persiste entre reinicios del servidor y "Reiniciar datos" vuelve al estado inicial exacto.
- [ ] Ninguna entrada del usuario se evalúa como término Prolog.
- [ ] No se implementó nada fuera de alcance (caducidad, restricciones, explicaciones).
- [ ] Existen `README.md`, `docs/resultados_consola.txt` y `docs/notas_para_articulo.md`.
