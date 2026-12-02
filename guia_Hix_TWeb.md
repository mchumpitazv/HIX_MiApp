# Arquitectura Base: HIX Server + TWeb (UT) + SQL Server (ADODB)

**Entorno de desarrollo:**
* **Harbour:** `C:\HIX_harbour\msvc64`
* **HIX Server:** `C:\HIX`
* **TWeb (UT):** `C:\HIX_UT`
* **Proyecto Aplicación:** `C:\HIX_MiApp`
* **Compilador / Editor:** MSVC64 (Visual Studio 2022) + Visual Studio Code

---

## 1. Compilación de Librerías Base (MSVC64)

1. **HIX Server (`C:\HIX`):**
   * En `go_lib_msvc64.bat`, ajustar `set hbdir=c:\HIX_harbour\msvc64` y ejecutarlo.
   * Genera `C:\HIX\lib\msvc64\hix_server.lib` y `C:\HIX\hix_server.hbx`.

2. **TWeb (`C:\HIX_UT`):**
   * En `go_tweb_msvc64.bat`, ajustar `set hbdir=c:\HIX_harbour\msvc64` y añadir `-hbx=tweb.hbx -rebuild` a la línea `hbmk2`.
   * Genera `C:\HIX_UT\lib\tweb\msvc64\tweb.lib` y `C:\HIX_UT\tweb.hbx`.

---

## 2. Estructura de Carpetas del Proyecto (`C:\HIX_MiApp`)

* `C:\HIX_MiApp\include\` -> Copiar aquí `C:\HIX_UT\include\tweb.ch`.
* `C:\HIX_MiApp\src\` -> Código compilado del servidor (`app.prg`, `tweb_bridge.prg`).
* `C:\HIX_MiApp\www\tweb\` -> Copiar desde `C:\HIX_UT\files\tweb`.
* `C:\HIX_MiApp\www\files\` -> Copiar desde `C:\HIX_UT\files` (contiene `uhttpd2/` e `images/`).
* `C:\HIX_MiApp\www\public\js\` -> Archivos JavaScript propios de cada pantalla.
* `C:\HIX_MiApp\www\routes\` -> Definición JSON de rutas URL.
* `C:\HIX_MiApp\www\controllers\` -> Controladores `.prg` (entrada/salida HTTP, sin código visual).
* `C:\HIX_MiApp\www\views\` -> Vistas `.html` usando `@args` y `@prg` ... `@endprg` con TWeb.
* `C:\HIX_MiApp\www\models\` -> Modelos `.prg` puros (ADODB / SQL Server, sin funciones `U*` o `AP_*`).

---

## 3. Configuración de Compilación (`app.hbp` y `go_msvc64.bat`)

### `C:\HIX_MiApp\app.hbp`
```hbp
-n
-w1
-es2
-inc
-head=full
-mt
-workdir=.hbmk/\${hb_compiler}/app

-hbexe
-oapp

# Main y puente TWeb
src/app.prg
src/tweb_bridge.prg

# Recursos
{msvc64}app.res
{mingw64}app.rc

# Archivos HBX obligatorios
{win}\${hix}\hix_server.hbx
{win}\${ut}\tweb.hbx
{win}c:\HIX_harbour\msvc64\include\harbour.hbx
{win}c:\HIX_harbour\msvc64\contrib\hbcurl\hbcurl.hbx
{win}c:\HIX_harbour\msvc64\contrib\hbhpdf\hbhpdf.hbx
{win}c:\HIX_harbour\msvc64\contrib\hbwin\hbwin.hbx

# Librerias
\${hix}/hix_server.hbc
-L\${ut}/lib/tweb/msvc64
-ltweb
-lhbwin
```

### `C:\HIX_MiApp\src\tweb_bridge.prg`
```harbour
#include "common.ch"

FUNCTION UDo_ErrorMsg( cDescription, cSubsystem )
   LOCAL oError := ErrorNew()
   hb_default( @cSubsystem, "TWeb" )
   oError:Subsystem   := cSubsystem
   oError:SubCode     := 666
   oError:Severity    := 2
   oError:Description := cDescription
   Eval( ErrorBlock(), oError )
RETURN NIL

FUNCTION ULoadHtml( cFileHtml, ... )
RETURN UView( cFileHtml, ... )

FUNCTION UReplaceBlocks( cCode, cStartBlock, cEndBlock, cParams, ... )
   LOCAL nStart, nEnd, cBlock
   LOCAL lReplaced := .F.
   LOCAL uValue, oError

   hb_default( @cEndBlock, "}}" )
   hb_default( @cParams, "" )

   BEGIN SEQUENCE WITH {| oErr | oError := oErr, Break( oErr ) }
      WHILE ( nStart := At( cStartBlock, cCode ) ) != 0 .AND. ;
            ( nEnd := At( cEndBlock, cCode ) ) != 0

         cBlock := SubStr( cCode, nStart + Len( cStartBlock ), nEnd - nStart - Len( cEndBlock ) )
         uValue := Eval( &( "{ |" + cParams + "| " + cBlock + " }" ), ... )

         cCode := SubStr( cCode, 1, nStart - 1 ) + ;
                  hb_ValToStr( uValue ) + ;
                  SubStr( cCode, nEnd + Len( cEndBlock ) )
         lReplaced := .T.
      END
   RECOVER USING oError
      cCode := "Error en bloque TWeb: " + oError:description
   END SEQUENCE

RETURN If( hb_PIsByRef( 1 ), lReplaced, cCode )

FUNCTION UInlinePrg( cHtml )
RETURN cHtml
```

### Permisos de carpetas estáticas en `C:\HIX_MiApp\src\app.prg`
```harbour
oServer:AllowDir( "tweb",   .T. )
oServer:AllowDir( "files",  .T. )
oServer:AllowDir( "public", .T. )
```

---

## 4. Patrón MVC Completo (Ruta -> Controlador -> Vista TWeb -> JS)

### Ruta (`www/routes/routes.json`)
```json
  {
    "name": "prueba.tweb",
    "url": "/prueba_tweb",
    "action": "controllers/prueba_tweb.prg",
    "method": "GET"
  }
```

### Controlador (`www/controllers/prueba_tweb.prg`)
```harbour
FUNCTION Main()
   LOCAL cTitulo  := "Mi Primera Pantalla con HIX + TWeb"
   LOCAL cUsuario := "Carlos"
RETURN UView( "prueba_tweb.html", cTitulo, cUsuario )
```

### Vista TWeb (`www/views/prueba_tweb.html`)
*Reglas clave:*
1. `#include "c:/HIX_MiApp/include/tweb.ch"` debe ir en la **columna 1 (sin espacios)**.
2. Definir siempre `oWeb:cPathTpl := 'C:/HIX_MiApp/www/tweb/tpl/'`.
3. Usar `DEFINE FORM oForm ID 'mi_formulario' API '' OF oWeb`.
4. Los IDs generados en HTML llevan guion medio: `#<id_formulario>-<id_control>` (ej. `#mi_formulario-nombre`).

```html
@args cTitulo = '', cUsuario = ''
@prg
#include "c:/HIX_MiApp/include/tweb.ch"

   LOCAL oWeb, oForm

   DEFINE WEB oWeb TITLE cTitulo

      oWeb:cPathTpl := 'C:/HIX_MiApp/www/tweb/tpl/'

      DEFINE FORM oForm ID 'mi_formulario' API '' OF oWeb

         HTML oForm
            <div class="container mt-4">
               <h3><i class="fa fa-rocket"></i> < cTitulo ></h3>
               <hr>
            </div>
         ENDTEXT

         INIT FORM oForm

            ROW oForm
               COL oForm GRID 6
                  GET ID 'nombre' VALUE cUsuario LABEL 'Nombre de Usuario' PLACEHOLDER 'Escribe tu nombre...' OF oForm
               ENDCOL oForm

               COL oForm GRID 6
                  GET ID 'email' VALUE '' LABEL 'Correo Electrónico' PLACEHOLDER 'usuario@dominio.com' OF oForm
               ENDCOL oForm
            ENDROW oForm

            ROW oForm
               COL oForm GRID 12
                  BUTTON ID 'btn_guardar' LABEL ' Guardar Datos' ICON '<i class="fa fa-save"></i>' ;
                         CLASS 'btn btn-primary mt-3' ACTION 'GuardarDatos()' OF oForm
               ENDCOL oForm
            ENDROW oForm

         ENDFORM oForm

         HTML oWeb
            <script src="/public/js/prueba_tweb.js"></script>
         ENDTEXT

   INIT WEB oWeb RETURN
@endprg
```

### JavaScript Externo (`www/public/js/prueba_tweb.js`)
```javascript
function GuardarDatos() {
   var cNombre = \$('#mi_formulario-nombre').val();
   var cEmail  = \$('#mi_formulario-email').val();

   if ( cNombre.trim() === '' ) {
      MsgError( 'Por favor ingresa el nombre de usuario.' );
      \$('#mi_formulario-nombre').focus();
      return;
   }

   MsgInfo( 'Datos capturados en TWeb:<br><b>Nombre:</b> ' + cNombre + '<br><b>Email:</b> ' + cEmail );
}
```

---

## 5. Capa de Datos: SQL Server + Stored Procedures (ADODB)

### Modelo desacoplado (`www/models/usuarios_model.prg`)
*(100% compatible con HIX y `mod_harbour.v2` al no depender de funciones web).*

```harbour
#define adCmdStoredProc  4
#define adParamInput     1
#define adParamOutput    2
#define adInteger        3
#define adVarChar      200

CLASS UsuariosModel

   DATA cConnStr INIT "Provider=MSOLEDBSQL;Server=TU_SERVIDOR_SQL;Database=TU_BASE_DATOS;Uid=TU_USUARIO;Pwd=TU_CLAVE;"

   METHOD GuardarUsuario( cNombre, cEmail )

ENDCLASS

METHOD GuardarUsuario( cNombre, cEmail ) CLASS UsuariosModel
   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "id" => 0, "mensaje" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := CreateObject( "ADODB.Connection" )
      oConn:Open( ::cConnStr )

      oCmd := CreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_UsuarioGuardar"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@Nombre",  adVarChar, adParamInput,  100, cNombre ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@Email",   adVarChar, adParamInput,  150, cEmail  ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@NuevoId", adInteger, adParamOutput,   4, 0       ) )

      oCmd:Execute()

      hResult[ "ok" ]      := .T.
      hResult[ "id" ]      := oCmd:Parameters( "@NuevoId" ):Value
      hResult[ "mensaje" ] := "Registro guardado correctamente en SQL Server."

      oConn:Close()
   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE

RETURN hResult
```
