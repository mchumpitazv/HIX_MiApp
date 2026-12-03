# Arquitectura Base: HIX Server + TWeb + Middlewares + SQL Server

Guía técnica consolidada y comentada del flujo completo de autenticación bajo el patrón **PRG (Post / Redirect / Get)** utilizando **HIX Server**, vistas **TWeb (UT)**, sistema nativo de **Middlewares** y **SQL Server (ADODB)**.

---

## 1. Diagrama del Flujo de Autenticación (Patrón PRG)

El patrón **Post / Redirect / Get** evita el reenvío accidental de credenciales al recargar la página (`F5`) y centraliza las validaciones y alertas en el servidor:

```text
  [Navegador]                   [HIX Server]                         [SQL Server]
       |                              |                                   |
       |--- 1. GET /login ----------->|                                   |
       |    (MyAppSession)            |-> Inicia sesión + lee UFlash      |
       |<-- HTML + token @csrf -------|                                   |
       |                              |                                   |
       |--- 2. POST /auth ----------->|                                   |
       |    (MyAppLogin)              |-> Valida RateLimit + _csrf        |
       |    (_csrf, username, pass)   |-> UValidatePost()                 |
       |                              |--- sp_Usuario_ValidarLogin ------>|
       |                              |<-- Recordset (ID, NOMBRE, ROL) ---|
       |                              |                                   |
       |<-- 3A. Redirect /producto ---| (Si es válido: guarda USession)   |
       |<-- 3B. Redirect /login ------| (Si falla: guarda error en UFlash)|
```

---

## 2. Arquitectura de Middlewares (`load`)

Los middlewares actúan como filtros de seguridad que se ejecutan **antes** de abrir cada controlador. En `middlewares/config.json` se cargan tres grupos especializados según la etapa del usuario:

### Comparativa de Middlewares Configurados

| Middleware | Middlewares Internos | Rutas donde se aplica | Función Principal |
| :--- | :--- | :--- | :--- |
| **`myappsession.prg`** | `HIX_MwSession` | Rutas públicas con formulario (`GET /login`, registro). | **Abre o lee la cookie de sesión** sin exigir autenticación previa. Permite guardar el token `@csrf` y leer mensajes `UFlash`. |
| **`myapplogin.prg`** | `HIX_MwSession`<br>`HIX_MwRateLimit`<br>`HIX_MwCsrfCheck` | Envío de credenciales (`POST /auth`). | Abre sesión, protege contra ataques de fuerza bruta (`RateLimit`) y verifica que el token `_csrf` coincida con el de la sesión (`CsrfCheck`). |
| **`myappauth.prg`** | `HIX_MwSession`<br>`HIX_MwIsAuth` | Rutas privadas (`/producto`, `/main`, APIs internas). | Verifica si existe la clave `_auth_user` en sesión. Si el usuario no está logueado, bloquea el acceso y redirige a `/login`. |

### ¿Por qué fue necesario crear `myappsession.prg`?

* **Evita bucles infinitos:** Si se aplicara `myappauth.prg` en `GET /login`, `HIX_MwIsAuth` detectaría que el usuario aún no inicia sesión y lo redirigiría infinitamente a `/login`.
* **Sincroniza el token `@csrf`:** Si `GET /login` no llevara ningún middleware, HIX procesaría la plantilla sin inicializar `HIX_MwSession`, dejando el token `@csrf` huérfano cuando `POST /auth` intente validarlo mediante `HIX_MwCsrfCheck`.
* **Equilibrio exacto:** `myappsession.prg` ejecuta únicamente `HIX_MwSession` sin `HIX_MwIsAuth`, habilitando cookies, `@csrf` y `UFlash` en la pantalla pública de acceso.

---

## 3. Base de Datos SQL Server (`HIX`)

Ejecutar en SQL Server Management Studio para crear la tabla de usuarios, el registro administrador inicial y el Stored Procedure de validación:

```sql
USE HIX;
GO

-- 1. Tabla de usuarios del sistema
IF OBJECT_ID('dbo.USUARIOS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.USUARIOS (
        ID        INT IDENTITY(1,1) PRIMARY KEY,
        USUARIO   VARCHAR(30)  NOT NULL UNIQUE,
        PASSWORD  VARCHAR(60)  NOT NULL,
        NOMBRE    VARCHAR(100) NOT NULL,
        ROL       VARCHAR(20)  NOT NULL DEFAULT 'USER',
        ACTIVO    BIT          NOT NULL DEFAULT 1
    );

    -- Usuario inicial de prueba
    INSERT INTO dbo.USUARIOS (USUARIO, PASSWORD, NOMBRE, ROL, ACTIVO)
    VALUES ('admin', '1234', 'Administrador del Sistema', 'ADMIN', 1);
END
GO

-- 2. Stored Procedure para validar credenciales
CREATE OR ALTER PROCEDURE dbo.sp_Usuario_ValidarLogin
    @USUARIO  VARCHAR(30),
    @PASSWORD VARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON; -- Evita mensajes de conteo que interfieran con el Recordset ADODB

    SELECT TOP 1
        ID,
        USUARIO,
        NOMBRE,
        ROL
    FROM dbo.USUARIOS
    WHERE USUARIO  = @USUARIO
      AND PASSWORD = @PASSWORD
      AND ACTIVO   = 1;
END
GO
```

---

## 4. Configuración de Middlewares y Rutas

### `C:\HIX_MiApp\www\middlewares\myappsession.prg`

```harbour
// Middleware ligero para rutas públicas que requieren sesión (CSRF y UFlash)
FUNCTION MyAppSession( oCtx )

   LOCAL o := UBaseMiddleware():New( oCtx )

   o:Add( UMiddleware():New( "HIX_MwSession" ) )

RETURN o:Run()
```

### `C:\HIX_MiApp\www\middlewares\config.json`

```json
{
  "load": [
    "myappauth.prg",
    "myapplogin.prg",
    "myappsession.prg"
  ],
  "setup": {
    "auth": {
      "session_user_key": "_auth_user",
      "roles_key":        "roles",
      "redirect_login":   "/login",
      "redirect_accept":  "/producto"
    },
    "session": {
      "cookie":   "HIXNEW3SID",
      "ttl":      3600,
      "max":      100,
      "storage":  "memory"
    },
    "csrf": {
      "redirect": "/login",
      "ttl":      3600
    },
    "ratelimit": {
      "ip_per_min": 300,
      "window_s":   60
    }
  }
}
```

### `C:\HIX_MiApp\www\routes\web.json`

> **Nota:** Cada vez que modifiques `web.json`, debes **reiniciar `app.exe`** para recargar las rutas en memoria.

```json
  {
    "name": "sys.login",
    "url": "/login",
    "action": "controllers/login_tweb.prg",
    "method": "GET",
    "middleware": "MyAppSession"
  },
  {
    "name": "sys.auth",
    "url": "/auth",
    "action": "controllers/auth_tweb.prg",
    "method": "POST",
    "middleware": "MyAppLogin"
  },
```

---

## 5. Controladores Harbour

### `C:\HIX_MiApp\www\controllers\login_tweb.prg`

```harbour
FUNCTION Main()
   LOCAL oFlash
   LOCAL cError
   LOCAL cUser
   LOCAL cHtml

   // 1. Leer errores de validación o credenciales incorrectas guardados en Flash
   oFlash := UFlash( "login" )
   cError := oFlash:Get( "error" )
   cUser  := oFlash:Get( "user"  )
   oFlash:Save()

   // 2. Si no hubo error de login, revisar si el middleware CSRF rechazó la petición
   IF Empty( cError )
      oFlash := UFlash( "csrf" )
      cError := oFlash:Get( "error" )
      oFlash:Save()
   ENDIF

   // 3. Renderizar vista TWeb (evalúa @csrf) y persistir la sesión activa
   cHtml := UView( "sys/login_tweb.html", cUser, cError )
   USession():Save()

RETURN cHtml
```

### `C:\HIX_MiApp\www\controllers\auth_tweb.prg`

```harbour
FUNCTION Main()
   LOCAL oVal
   LOCAL oSess, hUser

   // 1. Validar campos recibidos por POST (coinciden con los atributos 'name' del formulario)
   oVal := UValidatePost( { ;
      "username" => { "required|min:3|max:30", "Usuario",    "" }, ;
      "password" => { "required|min:4",        "Contraseña", "" }  ;
   } )

   IF ! oVal:Make()
      UFlash( "login" ):Set( { "error" => oVal:GetFirstError(), "user" => oVal:Get( "username" ) } )
      URedirect( URoute( "sys.login" ) )
      RETURN NIL
   ENDIF

   // 2. Consultar credenciales en SQL Server
   hUser := ModelUser( oVal:Get( "username" ), oVal:Get( "password" ) )

   // 3. Guardar sesión y redirigir según resultado (Patrón PRG)
   IF ValType( hUser ) == "H"
      oSess := USession()
      oSess:Set( UMwConfig( "auth", "session_user_key" ), hUser )
      oSess:Save()

      URedirect( UMwConfig( "auth", "redirect_accept" ) )
   ELSE
      UFlash( "login" ):Set( { "error" => "Usuario o contraseña incorrectos.", "user" => oVal:Get( "username" ) } )
      URedirect( UMwConfig( "auth", "redirect_login" ) )
   ENDIF

RETURN NIL

// Regla de oro en HIX: incluir modelos al final del controlador
#include "c:/HIX_MiApp/www/models/modeluser.prg"
```

---

## 6. Modelo de Datos ADODB

### `C:\HIX_MiApp\www\models\modeluser.prg`

```harbour
#include "c:/HIX_MiApp/www/models/db_conn.prg"

#define adCmdStoredProc  4
#define adParamInput     1
#define adVarChar      200

STATIC FUNCTION ModelUser( cUsuario, cPassword )
   LOCAL oConn, oCmd, oRs, oErr
   LOCAL hUser := NIL

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Usuario_ValidarLogin"

      // Convertir textos UTF-8 (Web) a ANSI (SQL Server)
      oCmd:Parameters:Append( oCmd:CreateParameter( "@USUARIO",  adVarChar, adParamInput, 30, Left( hb_UTF8ToStr( cUsuario ), 30 ) ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@PASSWORD", adVarChar, adParamInput, 60, Left( hb_UTF8ToStr( cPassword ), 60 ) ) )

      oRs := oCmd:Execute()
      IF ! oRs:Eof()
         hUser := { => }
         hUser[ "id" ]       := oRs:Fields( "ID" ):Value
         hUser[ "username" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "USUARIO" ):Value ) ) )
         hUser[ "name" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) ) )
         hUser[ "role" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "ROL" ):Value ) ) )
      ENDIF
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
      hUser := NIL
   END SEQUENCE

RETURN hUser
```

---

## 7. Vista TWeb y JavaScript Cliente

### `C:\HIX_MiApp\www\views\sys\login_tweb.html`

```html
@args cUser = '', msg_error = ''
<!-- La directiva @csrf debe ir fuera de @prg para que HIX genere el input oculto _csrf -->
<div id="csrf_box" style="display:none;">
@csrf
</div>
@prg
#include "c:/HIX_MiApp/include/tweb.ch"

   LOCAL oWeb, oForm

   DEFINE WEB oWeb TITLE 'Cashiar - Login'

      oWeb:cPathTpl := 'C:/HIX_MiApp/www/tweb/tpl/'

      // TWeb requiere la cláusula API para evitar advertencias en la consola del navegador
      DEFINE FORM oForm ID 'frm_login' API '/login' OF oWeb

         INIT FORM oForm CLASS 'container mt-5'

            ROW oForm CLASS 'justify-content-center'
               COL oForm GRID 5 CLASS 'card shadow-sm p-4'

                  SAY VALUE '<h4><i class="fa fa-wallet text-primary mr-2"></i> Cashiar</h4>' ;
                      ALIGN 'center' GRID 12 OF oForm

                  // Mostrar alerta roja solo si UFlash devolvió un mensaje de error
                  IF !Empty( msg_error )
                     SAY VALUE msg_error CLASS 'alert alert-danger' GRID 12 OF oForm
                  ENDIF

                  // PROP 'name="..."' fija el atributo exacto en el HTML generado
                  GET ID 'username' VALUE cUser LABEL 'Usuario' ;
                      PLACEHOLDER 'Ingresa tu usuario...' GRID 12 PROP 'name="username"' OF oForm

                  GET ID 'password' VALUE '' LABEL 'Contraseña' TYPE 'password' ;
                      PLACEHOLDER '••••••••' GRID 12 PROP 'name="password"' OF oForm

                  // DEFINE BUTTON GROUP asegura que el botón ocupe el 100% sin recortarse
                  DEFINE BUTTON GROUP OF oForm
                     BUTTON GROUP ID 'btn_login' LABEL ' Log in' ;
                            ICON '<i class="fa fa-sign-in-alt"></i>' ;
                            CLASS 'btn btn-primary btn-block mt-2' ;
                            ACTION 'EnviarLogin()' OF oForm
                  ENDGROUP OF oForm

                  SAY VALUE '<a href="/forgot-password" class="text-muted float-left">Forgot Password?</a>' + ;
                            '<a href="/register" class="font-weight-bold float-right">Register</a>' ;
                      CLASS 'small mt-3' GRID 12 OF oForm

               ENDCOL oForm
            ENDROW oForm

         ENDFORM oForm

         HTML oWeb
            <!-- Incrementar ?v=X al editar el JS para evitar caché del navegador -->
            <script src="/public/js/login_tweb.js?v=5"></script>
         ENDTEXT

   INIT WEB oWeb RETURN
@endprg
```

### `C:\HIX_MiApp\www\public\js\login_tweb.js`

```javascript
// Muestra un mensaje de alerta simple usando Bootbox o alert estándar
function MostrarError( cMensaje ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.alert({
         title: 'Atención',
         message: cMensaje
      });
   } else {
      alert( cMensaje );
   }
}

// Valida los campos y ejecuta un envío POST nativo hacia /auth
function EnviarLogin() {
   var cUsuario  = $( '#frm_login-username' ).val().trim();
   var cPassword = $( '#frm_login-password' ).val();

   // 1. Verificar campos obligatorios
   if ( cUsuario === '' ) {
      MostrarError( 'Por favor ingresa tu usuario.' );
      $( '#frm_login-username' ).focus();
      return;
   }

   if ( cPassword === '' ) {
      MostrarError( 'Por favor ingresa tu contraseña.' );
      $( '#frm_login-password' ).focus();
      return;
   }

   // 2. Leer el token _csrf generado dentro de #csrf_box
   var cToken = $( '#csrf_box input[name="_csrf"]' ).val();

   // 3. Desactivar botón para evitar envíos duplicados
   $( '#frm_login-btn_login' ).prop( 'disabled', true );

   // 4. Crear formulario HTML puro (evita que TWeb intercepte el evento submit)
   var form = document.createElement( 'form' );
   form.method = 'POST';
   form.action = '/auth';

   if ( cToken ) {
      var inputToken = document.createElement( 'input' );
      inputToken.type  = 'hidden';
      inputToken.name  = '_csrf';
      inputToken.value = cToken;
      form.appendChild( inputToken );
   }

   var inputUser = document.createElement( 'input' );
   inputUser.type  = 'hidden';
   inputUser.name  = 'username';
   inputUser.value = cUsuario;
   form.appendChild( inputUser );

   var inputPass = document.createElement( 'input' );
   inputPass.type  = 'hidden';
   inputPass.name  = 'password';
   inputPass.value = cPassword;
   form.appendChild( inputPass );

   document.body.appendChild( form );
   form.submit();
}

// Eventos al terminar de cargar la página
$( document ).ready( function() {
   $( '#frm_login-username' ).focus();

   // Permitir iniciar sesión con la tecla Enter
   $( '#frm_login-username, #frm_login-password' ).on( 'keypress', function( e ) {
      if ( e.which === 13 ) {
         EnviarLogin();
      }
   });
});
```

---

## 8. Reglas Clave y Solución de Problemas Frecuentes

| Problema / Síntoma | Causa Raíz | Solución Validada |
| :--- | :--- | :--- |
| **`Directive '@CSRF' not allowed inside @PRG`** | HIX procesa `@csrf` solo en HTML plano fuera de bloques Harbour. | Colocar `<div id="csrf_box" style="display:none;">@csrf</div>` antes de `@prg`. |
| **`Invalid request` al hacer `POST /auth`** | La ruta `GET /login` no tenía sesión abierta o no se guardó `USession()`. | Usar `"middleware": "MyAppSession"` en `GET /login` y llamar a `USession():Save()` tras `UView()`. |
| **El formulario no se envía (`submit` bloqueado)** | `tweb.js` intercepta el evento `submit` de los formularios `DEFINE FORM`. | Construir un `<form>` dinámico con `document.createElement('form')` y llamar a `form.submit()`. |
| **El botón `Log in` se ve recortado** | El comando `BUTTON` individual aplica un ancho estrecho por defecto. | Envolver el botón en `DEFINE BUTTON GROUP` con clase `btn btn-primary btn-block`. |
| **Cambios en `.js` no se reflejan** | El navegador conserva el archivo estático en caché de disco. | Incrementar el parámetro de versión en la vista (`login_tweb.js?v=5`, `?v=6`, etc.). |
