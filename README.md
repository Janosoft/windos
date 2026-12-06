# windos

Framework for doing Apps in PASCAL, like Bootstrap but in MSDOS! XD

Probado en **DOSBox Staging** con **Turbo Pascal 7.0** (compatible con páginas de códigos **CP850** y **CP437**).

## Cómo compilar y ejecutar

1. Abrí Turbo Pascal 7.0 en **DOSBox Staging**.
2. Cambiá el directorio activo a la carpeta del proyecto:
   - **File → Change dir...** → seleccioná la carpeta `WINDOS`.
3. Agregá la carpeta `UI` a las rutas de unidades:
   - **Options → Directories... → Unit directories** → agregá `;UI` al final (por ejemplo: `C:\TP\UNITS;UI`).
   - Opcional: **Options → Save** para guardar la configuración.
4. Abrí cualquiera de los ejemplos ([WINDOS.PAS](WINDOS.PAS) o [LOGIN.PAS](LOGIN.PAS)) y compilá todo el proyecto con:
   - **Compile → Build** (para forzar la compilación de todas las units en `UI/`)
   - O **Run → Run (`Ctrl+F9`)**

Por línea de comandos (`TPC.EXE`):
```bat
tpc /B /UUI WINDOS.PAS
tpc /B /UUI LOGIN.PAS
```

> **Nota sobre nombres 8.3**: La carpeta de componentes se llama `UI` (y las units como `BTNGROUP.PAS`) para respetar el límite de 8 caracteres de MS-DOS / DOSBox.

## Estructura

- `WINDOS.PAS`: Demo completa con pestañas (`Formulario`, `Listado`, `Progreso`).
- `LOGIN.PAS`: Ejemplo minimalista de pantalla de login usando `TScreen`.
- `UI/`: Unidades reutilizables del framework:
  - `DIALOG.PAS`: `TCartel`, `TCartelBoton`, `TCartelDosBotones` (modales con restauración de fondo).
  - `BUTTON.PAS`: `TButton` (variantes Bootstrap, iconos ASCII, estado deshabilitado).
  - `FIELD.PAS`: `TField` (texto, número, password, fecha `DD/MM/AAAA` con validación).
  - `SELECT.PAS`: `TSelect` (desplegable con scroll y restauración de fondo).
  - `TEXTAREA.PAS`: `TTextArea` (editor multilínea con scroll).
  - `CHECKBOX.PAS`: `TCheckBox` (`[X]`).
  - `RADIO.PAS`: `TRadio` (grupo de opciones exclusivas).
  - `ALERT.PAS`: `TAlert` (notificaciones arriba a la derecha con restauración de fondo).
  - `BTNGROUP.PAS`: `TButtonGroup` (barra de botones contiguos / paginador).
  - `TAB.PAS`: `TTab` (barra de pestañas).
  - `PROGRESS.PAS`: `TProgress` (barra de progreso).
  - `TABLE.PAS`: `TTable` (grilla con scroll y selección de filas).
  - `FORM.PAS`: `TForm` (gestor de foco y validación conjunta).
  - `SCREEN.PAS`: `TScreen` (builder declarativo de pantallas con layout automático).
