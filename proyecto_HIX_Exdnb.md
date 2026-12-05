# Resumen de Migración: mod_harbour v2.1 a HIX + TWeb (Proyecto Cashiar / Informe Comercial DUNS)

## 1. Arquitectura y Reglas Técnicas Validadas en HIX (`C:\HIX_MiApp`)

Estas reglas fueron comprobadas en desarrollo dentro de este entorno HIX + TWeb y **deben respetarse estrictamente** en todos los nuevos módulos:

### Controladores (`.prg`) y Rutas (`web.json`)
1. **Rutas en `web.json`:**
   - Las propiedades obligatorias son: `"name"`, `"url"`, `"action"`, `"method"`, `"middleware": "MyAppAuth"`.
   - **URLs siempre en el nivel raíz (un solo `/`)**: Evitar subrutas como `/duns/secciones` o `/duns/edit` porque TWeb genera rutas relativas para sus assets (`files/tweb/...`) y falla al cargar Tabulator/Notify/Bootbox. Usar `/duns`, `/duns_secciones`, `/duns_edit`, `/duns_api`, `/duns_reporte`.
   - Cada vez que se modifica `web.json`, se debe **reiniciar HIX Server**.
2. **Estructura de Controladores (`www/controllers/*.prg`):**
   - Arrancan directamente con `FUNCTION Main()` (sin clases `CLASS` ni `oController`).
   - Las vistas siempre se retornan con **`RETURN UView( "vista.html", ... )`** (omitir `RETURN` provoca `net::ERR_EMPTY_RESPONSE`).
   - Los `#include` de modelos (`#include "c:/HIX_MiApp/www/models/..."`) van **siempre al final** del controlador, debajo del `RETURN` de `Main()`.
   - Las funciones de petición/respuesta son `UGet()`, `UPost()`, `USendJson()` y `URoute()`.
3. **Modelos (`www/models/*.prg`):**
   - Encapsulados como `STATIC FUNCTION` utilizando `Db_OpenConn()` (`#include "c:/HIX_MiApp/www/models/db_conn.prg"`).
   - No usar la directiva `DEFAULT` (no está incluida en `tweb.ch` / modelos); usar siempre `hb_Default( @var, valor )`.
   - No usar `Ceiling()` (no existe en el núcleo de Harbour usado por HIX); para redondear páginas hacia arriba usar `Int( ( nTotal + nSize - 1 ) / nSize )`.
   - Guardar todos los archivos `.prg` y `.html` en **UTF-8**.
   - **Caché de vistas:** Después de editar cualquier `.html`, borrar el contenido de `C:\HIX_MiApp\.cached` antes de recargar con `Ctrl + F5`.

---

## 2. Reglas Estrictas de Sintaxis TWeb (`c:/HIX_MiApp/include/tweb.ch`)

1. **Encabezado de vistas `.html`:**
   - Usar `@args ...` y bloques `@prg ... @endprg` (no usar `<?prg ... ?>`).
   - Dentro de `@prg ... @endprg` **no se permite** la sintaxis `{{ variable }}`; concatenar variables con `+`.
   - Si la vista usa grillas Tabulator, iniciar con `DEFINE WEB oWeb TITLE cTitulo TABLES`.
   - Establecer siempre `oWeb:cPathTpl := 'C:/HIX_MiApp/www/files/tweb/tpl/'`.
2. **Orden y uso de comandos TWeb:**
   - **`NAVBAR`:** El ítem de navegación se escribe `NAVBAR NAVITEM LABEL ( ... ) CLASS '...' OF oNav` (requiere `NAVBAR` delante de `NAVITEM`).
   - **`BUTTON`:** Orden estricto: `BUTTON ID '...' LABEL '...' GRID 12 ICON '...' CLASS '...' ACTION '...' OF oForm`.
   - **`BUTTON GROUP`:** No acepta cláusula `ID`. Usar `BUTTON GROUP LABEL '...' ICON '...' CLASS '...' ACTION '...' OF oForm`.
   - **`SAY`:** Requiere `GRID 12` (o `ALIGN`). Para pasar datos ocultos al JS usar:
     `SAY ID 'rutas_nav' VALUE ( '<span data-x="' + cVal + '"></span>' ) CLASS 'd-none' GRID 12 OF oForm`.
   - **`GET`:** Crea su propia columna `<div class="col-6 form-group">` cuando lleva `GRID 6`. No envolverlo dentro de `COL oForm`. La cláusula `PROP` recibe un **String** (ej. `'data-campo="XXXX"'`), nunca un Hash.
   - **`SELECT` (Alineación al píxel con `GET`):** El comando nativo `SELECT` de esta versión de TWeb genera márgenes y contenedores distintos a `GET`, desalineando los formularios. **Estándar aprobado para combos en formularios:** generar el HTML idéntico a `GET` mediante `HTML oForm INLINE`:
     ```harbour
     cHtmlSel := '<div class="col-6 form-group">' + ;
                 '<label class="tweb_label" for="frm_id-' + cIdCtrl + '">' + cLabel + '</label>' + ;
                 '<select id="frm_id-' + cIdCtrl + '" class="form-control campo-duns" ' + cProp + '>' + ... + '</select></div>'
     HTML oForm INLINE ( cHtmlSel )
     ```
3. **Tabulator 5+ (Paginación Remota en SQL Server):**
   - Activar paginación remota con `'pagination' => .T., 'paginationMode' => 'remote', 'paginationSize' => 15, 'ajaxURL' => cUrlApi`.
   - En JavaScript, sobrescribir `oGrid.options.ajaxRequestFunc` devolviendo una `Promise` con `$.post(...)` para que `UPost()` reciba correctamente `page`, `size`, `accion`, `tag` y `search` en formato `x-www-form-urlencoded`.

---

## 3. Estado Actual del Proyecto (Qué está terminado y funcionando)

### A. Menú Principal (`www/views/sys/menu_tweb.html` y `www/public/js/menu_tweb.js`)
- Agregado grupo **Informes** (`rail_informes`) en la barra oscura izquierda (`col-rail`).
- Agregadas opciones en la barra lavanda (`col-sub`) bajo `grupo-informes` con control de permisos `hPermisos`:
  - **Edición** (`clave => "duns"`, ruta `URoute( "duns.index" )` -> `/duns`).
  - **Reporte** (`clave => "informes_reporte"`, ruta `URoute( "duns.reporte" )` -> `/duns_reporte`).

### B. Módulo Informes -> Edición (`duns`)
1. **Listado de Empresas (`/duns` -> `controllers/duns.prg` + `views/duns.html`):**
   - Buscador por criterio (`NOMBRE`, `RUC`, `DUNSNUM`) + caja de texto + botón Buscar + tecla `Enter`.
   - Paginación remota en servidor SQL Server sobre ~3 millones de registros usando `sp_GetDunsNumeroDePaginas` y `sp_GetDunsPaginado`.
   - Encabezados estilizados (`#1e293b`), tipografía limpia y navegación al hacer clic en una fila hacia `/duns_secciones`.
2. **Listado de Secciones de la Empresa (`/duns_secciones` -> `controllers/duns_secciones.prg` + `views/duns_secciones.html`):**
   - Muestra cabecera con Nombre, RUC y DUNS de la empresa seleccionada (`sp_DunsGet`).
   - Lista las secciones (`sp_SeccionDuns`) mostrando un **check verde** (`formatter => 'tickCross'`) cuando `EXISTE == 'S'`.
   - Botón **Volver al Listado** y navegación al hacer clic en una sección hacia `/duns_edit`.
3. **Formulario Dinámico de Sección (`/duns_edit` -> `controllers/duns_form.prg` + `views/duns_form.html`):**
   - Muestra título completo en cabecera: `Edición de Sección XX - NombreSeccion — DUNS: XXXXXXXXX`.
   - Construye dinámicamente controles según `sp_StringSeccion` (`TIPO`: `'C'` texto/memo, `'N'` numérico, `'D'` fecha `YYYY-MM-DD`, `'T'` lista desplegable desde `sp_ListaGetAll` mostrando descripción y guardando código).
   - Decodifica cadenas separadas por `æ` (`Chr(230)`) desde `sp_DatSeccion` usando `Len( "æ" )` para evitar cortes por codificación UTF-8 de 2 bytes.
   - Alineación perfecta al píxel entre `GET` y `SELECT`.
   - Botón **Volver a Secciones** (`VolverSecciones()`) regresa correctamente a `/duns_secciones`.

---

## 4. Pendientes para la Siguiente Conversación

1. **Validar Guardado y Recálculo de Balance (`duns_api.prg` / `duns_model.prg`):**
   - Probar en vivo el botón **Guardar Cambios** (`sp_DunsSave`) en una sección.
   - Verificar que al guardar la sección **`06` (Balance)** se recalculen y guarden automáticamente las secciones **`33`** y **`34`** mediante `Duns_RecalcularBalance()`.
2. **Importación desde Excel (`Balance`, `DAOT`, `Cuadro SQR`):**
   - Migrar las pantallas/funciones de importación que existían en `mod_harbour v2.1` (`imporbal.view` y métodos de importación del controlador antiguo) al estándar HIX + TWeb.
3. **Módulo Informes -> Reporte (`/duns_reporte`):**
   - Migrar el controlador y vista de generación de reportes comerciales desde `mod_harbour v2.1` respetando las reglas TWeb y la alineación de `SELECT` documentadas arriba.
