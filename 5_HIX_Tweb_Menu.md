# Documentación Técnica del Proyecto: Cashiar (HIX Server + UT/TWeb + SQL Server)

> **Propósito de este documento:** Servir como contexto técnico completo y exacto de la arquitectura, macros reales de `tweb.ch` (basadas en UT de Carles Aubia), reglas de código y archivos funcionales para retomar el desarrollo sin errores.

---

## 1. Arquitectura y Stack Tecnológico
* **Servidor Web / Backend:** HIX Server (Harbour) bajo el patrón **PRG** (`controllers/*.prg` + `views/*.html`).
* **Frontend / UI:** **UT / TWeb** (Carles Aubia) con Bootstrap 4, FontAwesome, Bootbox y Tabulator.
* **Base de Datos:** SQL Server vía **ADODB**.
* **Carpeta Raíz del Proyecto:** `C:\HIX_MiApp\`
* **Carpeta Web Pública:** `C:\HIX_MiApp\www\`
* **Plantillas TWeb (`cPathTpl`):** `'C:/HIX_MiApp/www/files/tweb/tpl/'`
* **Scripts JS Públicos:** Ubicados físicamente en `C:\HIX_MiApp\www\public\js\*.js` y referenciados en HTML como `/public/js/*.js`.

---

## 2. Reglas Estrictas del Entorno HIX + UT/TWeb

### A. Separación Controlador / Vista
* Los archivos `.prg` en `controllers/` **no** llevan comandos TWeb (`DEFINE WEB`, `NAV`, `ROW`, etc.); solo gestionan sesión (`USession()`), permisos, lógica y llaman a `UView( "ruta/vista.html", ... )`.
* Las vistas `.html` en `views/` contienen el bloque `@args ... @prg #include "c:/HIX_MiApp/include/tweb.ch" ... @endprg`.

### B. Macros Nativas de Navegación en `tweb.ch` (Basado en UT)
En nuestra versión de `tweb.ch`, la navegación y el menú lateral nativo responsive se construyen con **`NAV`** (clase `TWebNav`):
* **Definición del contenedor NAV + Sidebar:**
  ```harbour
  NAV oNav ID 'nav_main' TITLE 'Cashiar' [ LOGO cLogo WIDTH nW HEIGHT nH ] [ BURGUERLEFT ] SIDEBAR [ SIDE cSide ] [ CLASS cClass ] OF oWeb
  ```
* **Ítems del Sidebar (`SIDEBAR`):**
  * `MENU GROUP <cItem> OF <oNav>` ... `ENDMENU GROUP OF <oNav>`
  * `MENU <cItem> [ ICON <cIcon> ] OF <oNav>` ... `ENDMENU OF <oNav>`
  * `MENUITEM <cItem> [ ICON <cIcon> ] [ ROUTE <cRoute> ] [ ACTION <cAction> ] [ ACTIVE ] [ CONFIRM <cConfirm> ] OF <oNav>`
  * `MENUITEM HEADER <cItem> OF <oNav>`
  * `MENUITEM SEPARATOR OF <oNav>`
  * `HTML SIDEBAR OF <oNav> ... ENDTEXT` (para insertar cabecera de perfil/usuario dentro del sidebar)
* **Ítems de la Barra Superior (`NAVBAR`):**
  * `NAVBAR NAVITEM [ ID <cId> ] [ PROMPT|LABEL <cLabel> ] [ ACTION|LINK <cAction> ] [ CLASS <cClass> ] [ ACTIVE ] [ DISABLED ] [ CONFIRM <cConfirm> ] [ ICON <cIcon> ] [ MENU ] OF <oNav>`
  * `NAVBAR MENUITEM ... OF <oNav>` / `NAVBAR MENU CLOSE OF <oNav>` / `NAVBAR SUBMENU CLOSE OF <oNav>`
  * `NAVBAR MENUITEM SEPARATOR OF <oNav>`

### C. Otras Reglas Probadas en `tweb.ch`
* Los botones dentro de formularios usan: `DEFINE BUTTON GROUP OF oForm` -> `BUTTON GROUP ID '...' LABEL '...' ICON '...' CLASS '...' ACTION 'FuncionJS()' OF oForm` -> `ENDGROUP OF oForm` (no existe cláusula `EXTRA` en `BUTTON GROUP`).
* Convención de archivos por módulo: `<modulo>_tweb.prg`, `<modulo>_tweb.html`, `<modulo>_tweb.js`.
* Carga de JS externo al final de la vista: `HTML oForm <script src="/public/js/<modulo>_tweb.js"></script> ENDTEXT`.

### D. Sesión y Permisos (`THixSessionProxy`)
* La clave de usuario en sesión es `"_auth_user"`.
* Para cerrar sesión, `THixSessionProxy` no tiene `:Delete()` ni `:End()`; se usa `oSess:Set( "_auth_user", NIL )` + `URedirect( URoute( "sys.login" ) )`.
* El campo `roles` en SQL Server es un **JSON string** con permisos por módulo:
  ```json
  {"sales":"","purchases":"","customers":"search;show;edit;delete;recall;create","producto":"show;edit"}
  ```
* Se decodifica en Harbour con `hb_jsonDecode( cRolesRaw, @hPermisos )`. Si el valor de una clave está vacío (`""`), el usuario no tiene acceso a ese módulo.

---

## 3. Archivos Funcionales Implementados

### A. Controlador del Menú: `C:\HIX_MiApp\www\controllers\menu_tweb.prg`
```harbour
FUNCTION Main()
   LOCAL oSess      := USession()
   LOCAL hUser      := oSess:Get( "_auth_user" )
   LOCAL cNombre    := "Usuario"
   LOCAL cRolesRaw  := ""
   LOCAL hPermisos  := { => }
   LOCAL cSubtitulo := "Usuario"

   IF ValType( hUser ) == "H"
      cNombre := If( ValType( hUser[ "name" ] ) == "C" .AND. !Empty( hUser[ "name" ] ), hUser[ "name" ], "Usuario" )

      IF hb_HHasKey( hUser, "roles" )
         IF ValType( hUser[ "roles" ] ) == "C" .AND. !Empty( hUser[ "roles" ] )
            cRolesRaw := hUser[ "roles" ]
            hb_jsonDecode( cRolesRaw, @hPermisos )
         ELSEIF ValType( hUser[ "roles" ] ) == "H"
            hPermisos := hUser[ "roles" ]
         ENDIF
      ENDIF
   ENDIF

   IF ValType( hPermisos ) != "H"
      hPermisos := { => }
   ENDIF

   cSubtitulo := If( Len( hPermisos ) > 0, hb_ntos( Len( hPermisos ) ) + " Módulos", "Acceso Básico" )

RETURN UView( "sys/menu_tweb.html", cNombre, cSubtitulo, hPermisos )
```

---

### B. Controlador de Cierre de Sesión: `C:\HIX_MiApp\www\controllers\logout_tweb.prg`
```harbour
FUNCTION Main()
   LOCAL oSess := USession()

   IF ValType( oSess ) == "O"
      oSess:Set( "_auth_user", NIL )
   ENDIF

   URedirect( URoute( "sys.login" ) )

RETURN NIL
```

---

### C. Módulos Base Existentes
* **Login (`sys.login` / `sys.auth`):** `controllers/login_tweb.prg` + `views/sys/login_tweb.html` + `public/js/login_tweb.js`. Maneja sesión `_ready`, flash `UFlash("login")`, token CSRF `#csrf_box`, campos `#frm_login-username` y `#frm_login-password`, y envío POST a `/auth`.
* **CRUD Productos (`producto.index`):** `controllers/producto.prg` + `views/producto.html` + `producto.js`. Usa Tabulator (`#frm_producto-grid_productos`), API `/producto/api` (`listar`, `guardar`, `eliminar`) y alertas Bootbox (`MostrarAlerta`, `ConfirmarAccion`).
* **Menú Principal (`sys.menu`):** `controllers/menu_tweb.prg` + `views/sys/menu_tweb.html` + `public/js/menu_tweb.js`. Filtra módulos según el JSON `roles` y carga vistas dentro de un `<iframe>` dinámico en el área principal.

---

## 4. Pendientes / Próximos Pasos Sugeridos
1. **Refactorizar `views/sys/menu_tweb.html` usando las macros nativas `NAV oNav ... SIDEBAR OF oWeb` y `MENUITEM ... ACTION ... OF oNav`** de `tweb.ch` (aprovechando su menú lateral plegable nativo en móvil y desktop, y `CONFIRM` nativo en el logout).
2. **Aplicar los permisos granulares del JSON (`create`, `edit`, `delete`, `show`)** dentro de las vistas y APIs de `producto` y `customers`.
3. **Ajustar responsividad móvil en `views/sys/login_tweb.html` y `views/producto.html`**.
4. **Completar los módulos restantes** registrados en `routes/web.json` (`/customer/search`, `/module_a`, `/module_b`, `/module_c`).
