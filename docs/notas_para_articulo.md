# Notas para el artículo — Sistema experto de lista del súper

Material de apoyo para redactar el artículo (formato IEEE/LNCS). Todos los números
provienen del código y de `docs/resultados_consola.txt` (salida real, SWI-Prolog 10.0.2).

## 1. Funcionalidad → predicados → elemento del paradigma lógico

| Ampliación / funcionalidad | Predicados principales | Elemento del paradigma lógico |
|---|---|---|
| Base de conocimiento (catálogo, presentaciones, recetas) | `producto/3`, `presentacion/4`, `necesita/3` | **Hechos** (97 cláusulas unitarias) |
| Inferencias del preproyecto | `falta/3`, `puede_preparar/1`, `casi_puede/2`, `usa/2`, `comprar/2`, `comprar_en_pasillo/3` | **Reglas**, **unificación**, **backtracking** (todas las soluciones de `comprar_en_pasillo/3`) |
| Recetas sin repetir y totales por producto | `receta/1`, `requerido/3` | **`setof/3`** (con `^`), **`aggregate_all/3`** (`sum`) |
| Receta preparable | `puede_preparar/1` | **`forall/2`** (cuantificación universal: ∀ ingrediente, disponible ≥ requerido) |
| Le falta un solo producto | `casi_puede/2` | **Negación por falla** (`\+ puede_preparar(R)`) + **unificación** con la lista `[P]` |
| Cantidad disponible con valor por omisión | `disponible/2` | **Corte** (`!`) para la primera cláusula y caso por defecto `0` |
| Cálculo parametrizado por menú | `requerido/3`, `comprar_para/3`, `lista_compras_para/2`, `costo_compra_para/2` | **Reglas** sobre una lista de recetas; **`findall/3`**, **`aggregate_all/3`** |
| Ampliación 2: presentaciones y mejor compra | `cubrir/4`, `mejor_compra/4`, `presentaciones/2`, `sobrante/3` | **Recursión** explícita sobre la lista de presentaciones + **backtracking** con `between/3`; `findall/3` + `keysort/2` para el mínimo con clave `k(Costo, Sobrante)` |
| Ampliación 3: planeador con presupuesto | `combinacion/3`, `menu_valido/4`, `generar_menus/4` | **Recursión** (`combinacion/3`) + **backtracking** como búsqueda combinatoria (generar y probar); `findall/3` + `msort/2` |
| Ampliación 1: despensa dinámica | `agregar_despensa/2`, `consumir/2`, `eliminar_producto/1`, `agregar_menu/1`, `quitar_menu/1`, `reemplazar_menu/1`, `cocinar/1`, `reiniciar/0` | **Base de conocimiento dinámica** (`assert`/`retract` sobre `despensa/2` y `menu/1`) |
| Cocinar una receta | `cocinar/1`, `consumir_ingredientes/1` | **Recursión** sobre la lista `[P-Q|Resto]` + `retract`/`assertz` |
| Persistencia del estado | `cargar_estado/0`, `guardar_estado/0`, `reiniciar_estado/0` | Lectura recursiva con `read_term/2` (`leer_hechos/1`); escritura con `portray_clause/2` |
| Validación y errores | `validar_producto/1`, `validar_cantidad/1`, `generar_menus/4` | Excepciones `throw/1` / `catch/3` con `error_usuario(Mensaje)` |
| Texto legible de cantidades | `cantidad_texto/3`, `unidad_texto/3` | **Reglas** con **corte** (abreviatura → singular → plural) |
| Ampliación 6: interfaz web | `servidor.pl` (14 endpoints) | Prolog como **motor de inferencia**: cada endpoint ejecuta una consulta y responde JSON |

Recursión explícita exigida por la especificación: `cubrir/4`, `combinacion/3`,
`consumir_ingredientes/1` (además `leer_hechos/1` y `primeros/3`).

`assert`/`retract` aparecen únicamente en `src/acciones.pl` y `src/estado.pl`.

## 2. Conteo de hechos, reglas y líneas

Conteo hecho leyendo cada archivo con `read_term/2` (se excluyen directivas `:- ...`).

| Archivo | Hechos | Reglas | Predicados | Líneas (`wc -l`) |
|---|---:|---:|---:|---:|
| `src/base_conocimiento.pl` | 97 | 0 | 3 | 120 |
| `src/estado.pl` | 1 | 8 | 9 | 71 |
| `src/reglas.pl` | 3 | 21 | 20 | 106 |
| `src/compras.pl` | 2 | 7 | 7 | 56 |
| `src/planeador.pl` | 1 | 8 | 5 | 47 |
| `src/acciones.pl` | 1 | 13 | 13 | 112 |
| **Subtotal lógica (`src/`)** | **105** | **57** | **57** | **512** |
| `datos/estado_inicial.pl` | 11 | 0 | 2 | 15 |
| `servidor.pl` | 0 | 37 | 34 | 223 |
| `lista_super.pl` | 0 | 0 | 0 | 15 |
| `tests/pruebas.pl` (40 pruebas plunit) | — | — | — | 182 |
| `docs/demo_consola.pl` | 0 | 7 | 6 | 83 |
| `web/index.html` / `estilos.css` / `app.js` | — | — | — | 106 / 133 / 228 |

Detalle de los 97 hechos estáticos: 22 `producto/3`, 34 `presentacion/4`, 41 `necesita/3`
(10 recetas). Estado inicial: 8 `despensa/2` y 3 `menu/1`.

## 3. Decisiones de diseño

**Toda la lógica vive en Prolog.** El servidor HTTP solo traduce JSON a consultas y el
JavaScript solo dibuja lo que recibe y envía formularios: no suma costos, no filtra, no
ordena ni decide qué receta se puede preparar (se verificó que `app.js` no contiene
`sort`, `filter`, `reduce` ni aritmética). Así, cada dato visible en la interfaz es el
resultado de una inferencia, y la web muestra junto a cada sección la consulta que la
produjo (`?- lista_compras(L).`), lo que permite atribuir el comportamiento del sistema al
paradigma lógico y no a código imperativo del cliente. Por la misma razón, el texto
"2 piezas de jitomate" lo arma Prolog (`cantidad_texto/3`) y no el navegador.

**`cubrir/4` es recursivo y usa backtracking.** Elegir cuántos paquetes de cada
presentación comprar es un problema de cobertura con costo mínimo. En lugar de una
biblioteca de optimización, `cubrir/4` recorre la lista de presentaciones (de mayor a
menor contenido): para la primera prueba con `between/3` cada número posible de paquetes,
resta lo cubierto y recurre con el resto; el caso base (una sola presentación) calcula el
número exacto con `ceiling/1`. `findall/3` recolecta todas las combinaciones y `keysort/2`
elige la mínima con la clave `k(Costo, Sobrante)`, que resuelve los empates por menor
sobrante. Es la búsqueda exhaustiva declarativa típica de Prolog, y es manejable porque el
número de presentaciones por producto es pequeño (≤ 2).

**El cálculo se parametrizó por menú.** El preproyecto calculaba la lista de compras solo
para el menú almacenado (`menu/1`). El planeador necesita evaluar menús *hipotéticos* sin
modificar la base, así que se introdujeron `requerido/3`, `comprar_para/3`,
`lista_compras_para/2` y `costo_compra_para/2`, que reciben la lista de recetas como
argumento. Los predicados originales (`requerido_menu/2`, `comprar/2`, `lista_compras/1`,
`costo_total/1`) se redefinieron como casos particulares sobre `menu_actual/1`, de modo que
las consultas del preproyecto siguen respondiendo igual. El planeador (`menu_valido/4`)
genera combinaciones con `combinacion/3` y las prueba contra el presupuesto: un esquema
*generar y probar* que el backtracking resuelve sin estructuras de control explícitas.
Para N = 3 se evalúan C(10,3) = 120 menús.

## 4. Diferencias respecto al preproyecto

| Aspecto | Preproyecto | Proyecto final |
|---|---|---|
| Archivo | un solo `lista_super.pl` (copia en `docs/preproyecto_lista_super.pl`) | módulos en `src/` + `servidor.pl` + `web/` |
| Productos / recetas | 12 / 4 | 22 / 10 |
| Precio | `producto/4` con precio por unidad (p. ej. carne 0.18 $/g) | `presentacion/4`: precio por paquete comercial; `producto/3` sin precio |
| Unidades | leche y aceite en litros (`necesita(..., leche, 1)`) | leche, aceite y crema en mililitros (`necesita(pasta_con_queso, leche, 250)`) |
| Costo total del menú inicial | **144.5** (cantidad exacta × precio unitario) | **162** (se compran paquetes completos: p. ej. 8 tortillas → paquete de 10 = $6, 250 g de arroz → bolsa de 500 g = $18) |
| Despensa y menú | hechos estáticos | base dinámica (`assert`/`retract`) con persistencia en `datos/estado.pl` |
| Cálculo de compras | solo sobre `menu/1` | parametrizado por lista de recetas (`*_para/2,3`) |
| Interfaz | consola | consola + web (SWI-Prolog HTTP en `localhost:8080`) |
| Pruebas | — | 40 pruebas plunit |

Desglose del costo 162 (estado inicial, menú tacos + huevos a la mexicana + arroz rojo):
arroz $18 + carne $95 + cebolla $12 + cilantro $10 + jitomate $15 + limón $6 + tortilla $6.

## 5. Evidencia disponible

- `docs/resultados_consola.txt`: salida real de las 8 consultas de demostración (`docs/demo_consola.pl`).
- `docs/capturas/01..07_*.png` (1600 px de ancho; 02 y 03 a altura completa): las 5 pestañas,
  un error de validación y la lista tras aplicar un menú del planeador. Se regeneran con
  `node docs/capturas_docs.mjs` (servidor corriendo).
- `README.md`: ejemplos de `curl.exe` con respuestas reales de cada endpoint.
