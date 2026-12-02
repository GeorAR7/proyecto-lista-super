# Artículo — cómo compilarlo

Artículo en formato IEEE (`IEEEtran`, modo `conference`), en español.

```
articulo/
├── articulo.tex              fuente LaTeX
├── figuras/                  capturas (copias de docs/capturas/ + recortes *_recorte.png que usa el artículo)
├── articulo.pdf              artículo compilado (7 páginas)
├── articulo_overleaf.zip     articulo.tex + figuras/, listo para subir a Overleaf
└── LEEME.md
```

Las figuras `*_recorte.png` son recortes de las capturas originales (mismo contenido, sin
el encabezado ni los márgenes vacíos) para que el texto se lea en el formato de dos columnas.
Las capturas completas también están en `figuras/` por si se prefiere usarlas.

## Opción 1: Overleaf (no requiere instalar nada)

1. Entra a <https://www.overleaf.com> e inicia sesión.
2. **New Project → Upload Project**.
3. Sube `articulo_overleaf.zip`.
4. En **Menu → Compiler** elige **pdfLaTeX** (es el predeterminado).
5. Pulsa **Recompile**. Si aparecen avisos de referencias (`??`), vuelve a compilar una vez.
6. Descarga el PDF con el botón de descarga junto a *Recompile*.

## Opción 2: compilar localmente

Requiere una distribución de LaTeX: MiKTeX (Windows) o TeX Live. MiKTeX instala solo los
paquetes que falten la primera vez (`IEEEtran`, `listings`, `tikz`, `booktabs`…).

```powershell
cd articulo
pdflatex articulo.tex
pdflatex articulo.tex   # segunda pasada para referencias cruzadas
```

Resultado: `articulo/articulo.pdf`.

Compilado con MiKTeX 25.12 (pdfTeX): 7 páginas, sin errores ni referencias indefinidas.

## Pendiente antes de entregar

- Agregar los correos de los autores donde está el comentario `% TODO: correos`
  y volver a compilar.
