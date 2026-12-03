# Resumen de Arquitectura y Avances — Proyecto HIX + TWeb (`C:\HIX_MiApp`)

Este documento resume toda la arquitectura validada, las reglas técnicas descubiertas en nuestra versión de **HIX Server + UT/TWeb + SQL Server (ADODB)**, los archivos completos que ya funcionan y los siguientes pasos recomendados para continuar en una nueva conversación sin perder contexto.

---

## 1. Arquitectura General y Reglas de Oro del Proyecto

* **Ruta base del proyecto:** `C:\HIX_MiApp`
* **Carpeta raíz web:** `C:\HIX_MiApp\www`
* **Plantillas internas TWeb:** `oWeb:cPathTpl := 'C:/HIX_MiApp/www/files/tweb/tpl/'`
* **Caché de vistas compiladas:** `C:\HIX_MiApp\.cached`
  * *Regla:* Cada vez que se modifique un archivo `.html` en `www/views/`, se debe borrar el contenido de `C:\HIX_MiApp\.cached` y recargar el navegador con `Ctrl + F5`.
  * Si solo se edita un `.prg`, `.js` o `.css`, no es necesario limpiar `.cached` (solo `F5` / `Ctrl + F5` o incrementar `?v=X` en la URL del `.js`/`.css`).
* **Rutas del sistema:** Se definen en el archivo JSON de rutas (`routes.json` / `web.json`). Cada ruta apunta a un controlador `.prg` independiente. Si se agrega o modifica una ruta en el JSON, se debe reiniciar HIX Server.

### Reglas críticas de Harbour / HIX / TWeb validadas en este entorno
1. **Orden de `#include` en Controladores (`.prg`):**
   * En HIX, `FUNCTION Main()` **debe ser siempre la primera función del archivo controlador**.
   * Cualquier `#include` de un modelo (`#include "c:/HIX_MiApp/www/models/producto_model.prg"`) que contenga `STATIC FUNCTION` **debe ir al final del controlador** (debajo de `RETURN ...` de `Main()`). Si se pone arriba, HIX ejecuta la primera `STATIC FUNCTION` en lugar de `Main()` y devuelve `** object **`.
2. **Helpers de Enrutamiento y Request disponibles en esta versión de HIX:**
   * `UPath()` -> Devuelve el path actual sin query string (ej. `"/producto/new"`, `"/producto/edit"`). *(Nota: `UPathInfo()`, `URouteName()` y `AP_GetEnv()` NO están registrados en este binario).*
   * `URoute( "nombre.ruta" )` -> Resuelve la URL configurada en el JSON de rutas a partir de su `"name"`.
   * `UGet( "param" )` / `UPost()` -> Lectura de parámetros GET y POST.
   * `UView( "vista.html", ... )` -> Renderiza la vista TWeb y la devuelve al cliente.
   * `USendJson( hData )` -> Devuelve respuesta JSON al cliente.
3. **Reglas de Sintaxis de `tweb.ch` (UT) en este proyecto:**
   * `NAV` **no lleva** `ENDNAV` (se cierra solo). `MENU ... ENDMENU` sí lleva `ENDMENU OF oNav`.
   * `DEFINE FORM` **no admite** la cláusula `CLASS` (la clase va en `INIT FORM oForm CLASS '...'`).
   * `BUTTON` dentro de un `FORM` con `API` intenta hacer un `POST /api` automático si se usa sin `GROUP` o con expresiones complejas en `ACTION`. Para ejecutar JavaScript limpio o navegar, usar siempre `DEFINE BUTTON GROUP ... ENDGROUP` con `BUTTON GROUP ... ACTION 'MiFuncionJS()'`.
   * No existen las macros `CSS '...' OF oWeb` ni `HIDDEN ID ...`. Para CSS externo se usa `HTML oWeb <link rel="stylesheet" href="..."> ENDTEXT`, y para pasar rutas resueltas por `URoute()` a un archivo `.js` externo se usa un control `SAY ... CLASS 'd-none'` con atributos `data-*`.
   * Dentro de `HTML oWeb ... ENDTEXT` **no** se evalúan tags `<$ ... $>`; los valores dinámicos de Harbour se concatenan en controles TWeb (`SAY`, `GET`, `BUTTON GROUP`).
   * **Cero HTML manual innecesario:** Toda la interfaz de formularios y tablas se construye con macros nativas (`DEFINE WEB`, `DEFINE FORM`, `ROW`, `COL`, `GET`, `SAY`, `DEFINE BUTTON GROUP`, `DEFINE BROWSE`).

---

## 2. Estado Actual de los Módulos Implementados

### A. Menú Principal Dual Responsive (Terminado)
Diseño de doble barra lateral: columna izquierda oscura (`#191B40`, `92px`) con iconos principales (**Home**, **Módulos**, **Salir**) + columna secundaria lavanda (`#C6CEFF`, `200px`) con submenús filtrados dinámicamente según el JSON `roles` del usuario en sesión + área derecha con visor `<iframe>` autoajustable. En pantallas menores a `768px` se apila al 100% de ancho.

* **Controlador:** `C:\HIX_MiApp\www\controllers\menu_tweb.prg`
  * Lee `USession():Get( "_auth_user" )`, decodifica `roles` / `role` con `hb_jsonDecode()` y envía `cNombre`, `cSubtitulo` y `hPermisos` a `UView( "sys/menu_tweb.html", ... )`.
* **Vista TWeb:** `C:\HIX_MiApp\www\views\sys\menu_tweb.html`
  * Usa `NAV` para la cabecera superior y `ROW` / `COL` / `BUTTON` / `SAY` para las 3 columnas (`col-rail`, `col-sub`, `col-area`).
  * Filtra cada opción de `aModulos` verificando `hb_HHasKey( hPermisos, cClave ) .AND. !Empty( hPermisos[ cClave ] )`.
  * *Nota:* Para agregar un nuevo módulo al menú en el futuro, basta con añadir una línea al array `aModulos` en esta vista.
* **Estilos fijos (archivo cerrado, no requiere edición):** `C:\HIX_MiApp\www\public\css\menu_tweb.css`
* **JavaScript:** `C:\HIX_MiApp\www\public\js\menu_tweb.js`
  * Funciones: `AltoIframe()`, `SeleccionarGrupo()`, `MostrarDashboard()`, `IrModulo()` y `CerrarSesion()` (con `bootbox.confirm`).

---

### B. Módulo de Productos (CRUD Completo en 2 Vistas HIX MVC — Funcionando)
Se implementó siguiendo el patrón estándar de HIX (lista en una vista + formulario independiente para Nuevo/Editar/Ver), conectado a SQL Server mediante `producto_model.prg` (`sp_Producto_Listar`, `sp_Producto_Guardar`, `sp_Producto_Eliminar`).

* **Rutas en el JSON de rutas:**
  * `producto.index` (`GET /producto`) -> `controllers/producto.prg`
  * `producto.new` (`GET /producto/new`) -> `controllers/producto_form.prg`
  * `producto.edit` (`GET /producto/edit`) -> `controllers/producto_form.prg`
  * `producto.view` (`GET /producto/view`) -> `controllers/producto_form.prg`
  * `producto.api` (`POST /producto/api`) -> `controllers/producto_api.prg`

* **Archivos activos del módulo:**
  1. `C:\HIX_MiApp\www\models\producto_model.prg`: Modelo ADODB con `STATIC FUNCTION Producto_Listar()`, `Producto_Guardar()` y `Producto_Eliminar()` (con conversión UTF-8 <-> ANSI).
  2. `C:\HIX_MiApp\www\controllers\producto.prg`: Renderiza `UView( "producto.html", "Mantenimiento de Productos" )`.
  3. `C:\HIX_MiApp\www\controllers\producto_form.prg`: Lee `UPath()` para determinar si `cModo` es `"new"`, `"edit"` o `"view"`, busca el registro por `?codigo=` usando `Producto_Listar()` y renderiza `UView( "producto_form.html", cTitulo, hReg, cModo )`. Lleva `#include` del modelo al final del archivo.
  4. `C:\HIX_MiApp\www\controllers\producto_api.prg`: Recibe `accion` (`listar`, `guardar`, `eliminar`) vía `UPost()` y responde con `USendJson()`.
  5. `C:\HIX_MiApp\www\views\producto.html`: Grilla Tabulator (`DEFINE BROWSE`) con `layout => 'fitColumns'`, botón `Nuevo Producto` (`BUTTON GROUP`) y `SAY ID 'rutas_nav'` oculto con `data-new` y `data-edit` resueltos por `URoute()`.
  6. `C:\HIX_MiApp\www\views\producto_form.html`: Formulario TWeb con los campos `codigo`, `producto`, `cargo_base` y `proceso`, botones controlados desde Harbour (`Volver al Listado`, `Eliminar` solo en modo `"edit"`, `Guardar Cambios` si no es solo lectura) y `SAY ID 'rutas_nav'` oculto con `data-index`.
  7. `C:\HIX_MiApp\www\public\js\producto.js`: Carga la grilla por AJAX, navega a edición al hacer clic en una fila (`rowClick`), valida campos, guarda, confirma eliminación con `bootbox.confirm` y regresa al listado.

---

## 3. Tareas Pendientes / Próximos Pasos Sugeridos

1. **Integrar Permisos Granulares (`roles` JSON) en Productos:**
   * Leer los permisos del módulo `"producto"` del usuario en sesión (ej. letras `"N"` Nuevo, `"E"` Editar, `"D"` Eliminar, `"V"` Ver).
   * En `producto.prg` / `producto.html`: ocultar el botón `Nuevo Producto` si no tiene `"N"`, y redirigir a `producto.view` en lugar de `producto.edit` si solo tiene `"V"`.
   * En `producto_form.prg`: forzar `cModo := "view"` si entra a `/producto/edit` sin permiso `"E"`, y ocultar `btn_eliminar` si no tiene `"D"`.
   * En `producto_api.prg`: validar permisos en el backend antes de ejecutar `Producto_Guardar()` o `Producto_Eliminar()`.
2. **Estandarizar el Módulo de Clientes (`customer`):**
   * Aplicar el mismo patrón limpio de grilla + formulario separado (`customer_form.prg`) y permisos granulares.
3. **Crear Nuevos Módulos CRUD (ej. Proveedores / Ventas / Reportes):**
   * Reutilizar exactamente la plantilla de `producto` (`modelo + controlador lista + controlador form + controlador api + 2 vistas TWeb + 1 js`) y registrar la opción en `aModulos` de `menu_tweb.html`.
