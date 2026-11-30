# Sistema experto de lista del súper (SWI-Prolog + Web)

## Inicio rápido para el equipo

1. **Instala SWI-Prolog 9 o superior** desde <https://www.swi-prolog.org/download/stable>
   (en Windows, el instalador `swipl-...-x64.exe`). Durante la instalación marca
   **"Add swipl to the system PATH"**. Comprueba en una terminal nueva:
   ```powershell
   swipl --version
   ```
2. **Clona el repositorio:**
   ```powershell
   git clone https://github.com/GeorAR7/proyecto-lista-super.git
   cd proyecto-lista-super
   ```
   (o abre PowerShell directamente en la carpeta del proyecto: en el Explorador,
   clic derecho en la carpeta → "Abrir en Terminal").
3. **Levanta el servidor:**
   ```powershell
   swipl servidor.pl
   ```
   Debe aparecer `Servidor listo en http://localhost:8080  (escribe halt. para salir)`.
4. **Abre <http://localhost:8080>** en el navegador.
5. **Corre las pruebas** (en otra terminal, en la misma carpeta):
   ```powershell
   swipl -g run_tests -t halt tests/pruebas.pl
   ```
   Debe terminar con `All 40 tests passed`.

Si `swipl` no se reconoce, no se marcó "Add to PATH": reinstala marcándolo, o usa la ruta
completa `& "C:\Program Files\swipl\bin\swipl.exe" servidor.pl`.
Para volver al estado inicial: botón **"Reiniciar datos"** en la web.

---

Proyecto final de Lenguajes de Programación (BUAP, FCC) — paradigma lógico.
Amplía el preproyecto `lista_super.pl` con cuatro ampliaciones:

1. **Despensa dinámica**: agregar/consumir productos, cocinar recetas, modificar el menú (`assert`/`retract`).
2. **Presentaciones comerciales**: comprar por paquete con el menor costo (recursión + backtracking).
3. **Planeador de menús con presupuesto**: menús de N recetas que cuesten ≤ $X (búsqueda combinatoria).
4. **Interfaz web** servida por SWI-Prolog; toda la lógica sigue en Prolog.

## Instalación

- Instala **SWI-Prolog ≥ 9** (probado con 10.0.2) desde <https://www.swi-prolog.org/download/stable>.
  Comprueba con `swipl --version`.
- En Windows, si `swipl` no está en el PATH, usa la ruta completa
  `& "C:\Program Files\swipl\bin\swipl.exe" ...` (PowerShell) o agrega
  `C:\Program Files\swipl\bin` al PATH.
- No hay más dependencias: la web es HTML/CSS/JS sin librerías ni CDN (funciona sin internet).

## Cómo correr

Todos los comandos se ejecutan desde la carpeta del proyecto.

```
swipl lista_super.pl                          # consola: carga todo y deja el intérprete listo
swipl servidor.pl                             # web en http://localhost:8080  (halt. para salir)
swipl -g run_tests -t halt tests/pruebas.pl   # 40 pruebas plunit
swipl -g demo -t halt docs/demo_consola.pl > docs/resultados_consola.txt   # regenera la demo
```

### Consultas de ejemplo en consola

```prolog
?- lista_compras(L).
L = [arroz-250,carne-500,cebolla-2,cilantro-1,jitomate-3,limon-3,tortilla-8].
?- costo_total(T).
T = 162.
?- mejor_compra(carne, 1200, Pk, C).
Pk = [paquete('paquete 1 kg',1000,180,1),paquete('paquete 500 g',500,95,1)], C = 275.
?- generar_menus(3, 150, 5, R).
?- agregar_despensa(carne, 500), lista_compras(L).
?- cocinar(pasta_con_queso), disponible(pasta, D).
?- reiniciar.                                  % vuelve al estado inicial
```

Las consultas del preproyecto (`receta/1`, `disponible/2`, `falta/3`, `puede_preparar/1`,
`requerido_menu/2`, `comprar/2`, `lista_compras/1`, `costo/2`, `costo_total/1`,
`comprar_en_pasillo/3`, `usa/2`, `casi_puede/2`) siguen funcionando con el mismo significado.

### Demo en la web

1. `swipl servidor.pl` y abre <http://localhost:8080>.
2. Pestañas: **Despensa**, **Recetas y menú**, **Lista de compras**, **Planeador**, **Sugerencias**.
   Cada sección muestra la consulta Prolog que la generó.
3. Flujo sugerido: ver la lista (total $162) → Planeador con 3 recetas / $150 / 5 →
   "Usar este menú" → la lista se recalcula → cocinar *pasta con queso* → "Reiniciar datos".

Capturas de referencia en `docs/capturas/`.

### Regenerar las capturas

`docs/capturas_docs.mjs` abre la web en Microsoft Edge sin ventana (headless), recorre las
pestañas y guarda los PNG en `docs/capturas/`:
01–07 a 1600×1000, salvo `02_recetas.png` y `03_lista_compras.png`, que salen a
altura completa (las 10 recetas y el total de la lista).

Requisitos: Node.js ≥ 22 (usa el `WebSocket` integrado) y Microsoft Edge. No necesita
`npm install`.

```powershell
# Terminal 1: levantar el servidor
swipl servidor.pl
# Terminal 2: desde la raíz del proyecto
node docs/capturas_docs.mjs                  # salida en docs/capturas/
node docs/capturas_docs.mjs otra\carpeta     # (opcional) otra carpeta de salida
```

- **Reinicia el estado**: llama a `POST /api/reiniciar` al empezar y al terminar, así que
  se pierden los cambios que tuvieras en la despensa o el menú.
- Si Edge está en otra ruta, o quieres usar Chrome:
  `$env:NAVEGADOR = "C:\Program Files\Google\Chrome\Application\chrome.exe"` antes de correrlo.
- Usa el puerto de depuración 9334 y un perfil temporal que borra al terminar.

## Estructura

```
lista_super.pl          punto de entrada de consola (carga src/ y el estado)
servidor.pl             punto de entrada web (HTTP en localhost:8080)
src/base_conocimiento.pl  hechos estáticos: producto/3, presentacion/4, necesita/3
src/estado.pl           despensa/2 y menu/1 dinámicos + carga/guardado
src/reglas.pl           reglas del preproyecto, parametrizadas por menú; cantidad_texto/3
src/compras.pl          presentaciones y mejor compra (ampliación 2)
src/planeador.pl        menús con presupuesto (ampliación 3)
src/acciones.pl         modificación del estado (ampliación 1)
datos/estado_inicial.pl estado de fábrica; datos/estado.pl se genera al modificar
web/                    index.html, estilos.css, app.js
tests/pruebas.pl        pruebas plunit
docs/                   resultados_consola.txt, notas_para_articulo.md, demo_consola.pl,
                        capturas/ + capturas_docs.mjs (script que las genera),
                        preproyecto_lista_super.pl (copia del preproyecto)
```

## Persistencia

- Cada acción que cambia la despensa o el menú reescribe `datos/estado.pl`; al reiniciar
  `swipl` se carga ese archivo (si no existe, `datos/estado_inicial.pl`).
- "Reiniciar datos" (web), `POST /api/reiniciar` o `?- reiniciar.` borran `datos/estado.pl`
  y vuelven exactamente al estado inicial.
- Las pruebas usan `datos/estado_pruebas.pl` y la demo `datos/estado_demo.pl`; ambos se
  borran al terminar, así que **no** tocan tu `datos/estado.pl`.

## API HTTP — ejemplos con `curl.exe`

Todas las respuestas tienen la forma
`{"ok": true, "consulta": "<predicado ejecutado>", "datos": {...}}`.
Los errores de usuario devuelven HTTP 400 `{"ok": false, "error": "<mensaje>"}`;
cualquier otra excepción, HTTP 500.

Los ejemplos están escritos para **Windows PowerShell 5.1** (las comillas del JSON van
escapadas como `\"`). En **Git Bash** o **PowerShell 7.3+** quita las barras invertidas:
`-d '{"producto":"carne","cantidad":500}'`.

### Consultas (GET)

```powershell
curl.exe http://localhost:8080/api/estado        # despensa (producto, cantidad, unidad, pasillo) y menú
curl.exe http://localhost:8080/api/catalogo      # productos con unidad, pasillo y presentaciones
curl.exe http://localhost:8080/api/recetas       # por receta: ingredientes, puede_preparar, faltantes, en_menu
curl.exe http://localhost:8080/api/lista         # lista de compras por pasillo con paquetes y costo; total
curl.exe http://localhost:8080/api/sugerencias   # puede_preparar y casi_puede
```

Ejemplo de respuesta de `/api/lista` con el estado inicial (recortada):

```json
{
  "consulta": "comprar_en_pasillo(Pa, P, C), mejor_compra(P, C, Pk, Costo), costo_total(T)",
  "datos": {
    "pasillos": [
      {"pasillo": "carnes", "productos": [
        {"producto": "carne", "cantidad": 500, "unidad": "gramo", "texto": "500 g de carne", "costo": 95,
         "paquetes": [{"descripcion": "paquete 500 g", "contenido": 500, "precio": 95, "n": 1}]}
      ]}
    ],
    "total": 162
  },
  "ok": true
}
```

### Acciones (POST)

```powershell
# Despensa
curl.exe -X POST http://localhost:8080/api/despensa/agregar  -H "Content-Type: application/json" -d '{\"producto\":\"carne\",\"cantidad\":500}'
curl.exe -X POST http://localhost:8080/api/despensa/consumir -H "Content-Type: application/json" -d '{\"producto\":\"tortilla\",\"cantidad\":4}'
curl.exe -X POST http://localhost:8080/api/despensa/eliminar -H "Content-Type: application/json" -d '{\"producto\":\"huevo\"}'

# Menú
curl.exe -X POST http://localhost:8080/api/menu/agregar    -H "Content-Type: application/json" -d '{\"receta\":\"ensalada\"}'
curl.exe -X POST http://localhost:8080/api/menu/quitar     -H "Content-Type: application/json" -d '{\"receta\":\"tacos\"}'
curl.exe -X POST http://localhost:8080/api/menu/reemplazar -H "Content-Type: application/json" -d '{\"recetas\":[\"ensalada\",\"tacos\"]}'

# Cocinar (consume ingredientes y quita la receta del menú)
curl.exe -X POST http://localhost:8080/api/cocinar -H "Content-Type: application/json" -d '{\"receta\":\"pasta_con_queso\"}'

# Planeador: menús de n recetas con costo <= presupuesto, a lo más max resultados
curl.exe -X POST http://localhost:8080/api/planear -H "Content-Type: application/json" -d '{\"n\":2,\"presupuesto\":50,\"max\":3}'

# Volver al estado inicial (sin cuerpo)
curl.exe -X POST http://localhost:8080/api/reiniciar
```

Respuestas reales obtenidas:

```
POST /api/menu/reemplazar  → {"consulta":"reemplazar_menu([ensalada,tacos])","datos":{"menu":["ensalada","tacos"]},"ok":true}

# /api/planear con el ESTADO INICIAL (justo después de /api/reiniciar):
POST /api/planear          → {"consulta":"generar_menus(2, 50, 3, R)","datos":{"menus":[
                               {"costo":5, "recetas":["huevos_a_la_mexicana","pasta_con_queso"]},
                               {"costo":6, "recetas":["licuado_de_platano","pasta_con_queso"]},
                               {"costo":11,"recetas":["huevos_a_la_mexicana","licuado_de_platano"]}]},"ok":true}
```

El resultado depende de la despensa actual: lo que ya hay no se compra
(huevos + pasta solo requiere 1 jitomate = $5; licuado + pasta, 2 plátanos = $6).

### Errores (HTTP 400)

```powershell
curl.exe -X POST http://localhost:8080/api/despensa/agregar  -H "Content-Type: application/json" -d '{\"producto\":\"unicornio\",\"cantidad\":1}'
#  {"error":"Producto desconocido: unicornio","ok":false}
curl.exe -X POST http://localhost:8080/api/despensa/agregar  -H "Content-Type: application/json" -d '{\"producto\":\"arroz\",\"cantidad\":-3}'
#  {"error":"\"cantidad\" debe ser un entero mayor que 0","ok":false}
curl.exe -X POST http://localhost:8080/api/despensa/consumir -H "Content-Type: application/json" -d '{\"producto\":\"jamon\",\"cantidad\":1}'
#  {"error":"No hay suficiente jamon: hay 0 y se pidieron 1","ok":false}
curl.exe -X POST http://localhost:8080/api/cocinar           -H "Content-Type: application/json" -d '{\"receta\":\"tacos\"}'
#  {"error":"No se puede preparar tacos; falta: tortilla, cilantro, limon","ok":false}
curl.exe -X POST http://localhost:8080/api/planear           -H "Content-Type: application/json" -d '{\"n\":0,\"presupuesto\":50,\"max\":3}'
#  {"error":"El número de recetas debe ser un entero entre 1 y 10","ok":false}
```

Un método incorrecto (p. ej. `POST /api/estado`) responde HTTP 405.

Rutas inexistentes (p. ej. `/noexiste.html`, `/api/noexiste`) y rutas que intentan salir de
`web/` (`/..%2fservidor.pl`) responden HTTP 404.

## Pruebas

`swipl -g run_tests -t halt tests/pruebas.pl` → **40 pruebas, todas pasan**:

| Unidad | Pruebas | Qué cubre |
|---|---:|---|
| `reglas` | 6 | `lista_compras/1`, `disponible/2`, `puede_preparar/1`, `casi_puede/2`, 10 recetas |
| `compras` | 7 | `costo_total` = 162, `mejor_compra/4` (carne 500/1200, tortilla, jitomate, arroz), `sobrante/3`, orden de presentaciones |
| `planeador` | 6 | `combinacion/3`, 120 menús de 3, presupuesto 150, presupuesto 0, `n` inválido, límite `max` |
| `acciones` | 14 | agregar/sumar, consumir, cocinar, errores de validación, reemplazar menú, persistencia, reinicio |
| `cantidad_texto` | 7 | plurales y abreviaturas (`"2 piezas de jitomate"`, `"250 g de arroz"`, …) |

## Notas de implementación

Decisiones o agregados respecto a `ESPECIFICACION.md`:

- **Valores de la especificación:** todos los valores esperados de la sección 10 coincidieron
  con la implementación; no fue necesario corregir ninguna prueba.
- **`archivo_estado/1`** (dinámico, por defecto `'datos/estado.pl'`) y `usar_archivo_estado/1`:
  permiten que pruebas y demo usen su propio archivo y no borren el estado real.
  El cambio se hace con un predicado en `estado.pl` para respetar que `assert`/`retract`
  solo aparezcan en `estado.pl` y `acciones.pl`.
- **`cantidad_texto/3`** (en `src/reglas.pl`): texto con plural y abreviatura
  (`gramo → g`, `mililitro → ml`). Las respuestas JSON incluyen un campo `texto` en
  despensa, ingredientes, faltantes y lista de compras; la web lo muestra en recetas y en la
  lista. La tabla de Despensa conserva las columnas cantidad/unidad de la especificación (§9).
- **404 para estáticos:** `http_reply_from_files/3` *falla* cuando el archivo no existe (y el
  despachador respondía 500); `servir_web/2` lo convierte en 404, igual que los intentos de
  salir de `web/`.
- **Campo `consulta`:** en los POST incluye los argumentos reales, p. ej.
  `agregar_despensa(carne, 500)`. Las respuestas de error no llevan `consulta`.
- **Conversión segura:** los textos del JSON se convierten a átomo solo enumerando
  `producto/3`/`receta/1` y comparando con `atom_string/2`; no se crean átomos nuevos ni se
  evalúa texto del usuario como término.
- **`reemplazar_menu/1`** elimina recetas repetidas de la lista recibida.
- **Pruebas adicionales** a las obligatorias: orden de presentaciones, `sobrante/3`,
  `costo/2`, límite `max` del planeador, cocinar quita la receta del menú, cantidad inválida,
  agregar al menú sin duplicar, reinicio, y la unidad `cantidad_texto`.
- `library(http/http_parameters)` se carga como pide la especificación, pero no se usa
  (todos los POST reciben JSON).
- Las capturas se generan con `docs/capturas_docs.mjs` (ver "Regenerar las capturas");
  Recetas y Lista de compras se capturan a altura completa (1600×1972 y 1600×1354).
- `docs/preproyecto_lista_super.pl` es la copia sin cambios del preproyecto entregado.
