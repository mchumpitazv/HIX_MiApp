# Guía Validada: CRUD Completo con HIX Server + TWeb (UT) + SQL Server (ADODB)

Esta guía resume la arquitectura, reglas críticas y código funcional validado para desarrollar módulos CRUD en `C:\HIX_MiApp` (MSVC64).

---

## 1. Reglas de Oro y Lecciones Aprendidas

* **Enlazado de símbolos en `app.exe` (`src\tweb_bridge.prg`):** Los controladores dinámicos (`.hrb`) solo invocan funciones enlazadas previamente en `app.exe`. Mantén siempre estas directivas al inicio de `src\tweb_bridge.prg`:
  ```harbour
  REQUEST WIN_OLECREATEOBJECT, WIN_OLEAUTO
  REQUEST HB_HGETDEF, HB_VALTOSTR, HB_JSONENCODE, HB_JSONDECODE, HB_STRTOUTF8, HB_UTF8TOSTR
  ```
* **Modelos en HIX Style (`www\models\`):** No uses `CLASS` ni variables `PUBLIC` en archivos incluidos dinámicamente, porque causan errores de símbolos no registrados y riesgos de concurrencia. Usa siempre `STATIC FUNCTION` con variables `LOCAL`.
* **Rutas y Caché (`www\routes\routes.json` y `tmp\`):** HIX Style carga automáticamente las rutas desde `www\routes\routes.json`. Cada cambio en `routes.json` requiere reiniciar `app.exe`. Si modificas un archivo incluido con `#include`, borra el contenido de `C:\HIX_MiApp\tmp\` para limpiar la caché compilada.
* **Codificación UTF-8 con SQL Server:** SQL Server devuelve texto en ANSI/CP1252. Usa `hb_StrToUTF8()` al leer datos hacia JSON y `hb_UTF8ToStr()` al enviar parámetros a los Stored Procedures.
* **Reglas de Vistas TWeb (`www\views\*.html`):**
  * Coloca `#include "c:/HIX_MiApp/include/tweb.ch"` en la columna 1, sin espacios.
  * Activa Tabulator con `DEFINE WEB oWeb TITLE cTitulo TABLES`.
  * Define siempre `oWeb:cPathTpl := 'C:/HIX_MiApp/www/tweb/tpl/'`.
  * Pasa una ruta válida en `DEFINE FORM oForm ID 'frm_...' API '/modulo/api' OF oWeb`.
  * Usa `GRID 12` dentro de cada `GET` para aprovechar todo el ancho de su columna y `DEFINE BUTTON GROUP` para alinear botones en línea.
* **Grilla `BROWSE` y JavaScript (`www\public\js\*.js`):** Deja `aEvents := {}` en `DEFINE BROWSE` para que TWeb no intente hacer llamadas remotas al hacer clic en una fila. Engancha el evento `rowClick` en JavaScript con `oGrid.on( 'rowClick', ... )` y usa Bootbox (`bootbox.alert` y `bootbox.confirm`) para las notificaciones.

---

## 2. Patrón Estándar por Módulo

### A. Conexión Centralizada (`C:\HIX_MiApp\www\models\db_conn.prg`)

```harbour
#define adUseClient 3

STATIC FUNCTION Db_OpenConn()

   LOCAL oConn
   LOCAL cStr := "Provider=SQLOLEDB;" + ;
                 "Data Source=PERU-MCHUMPITAZ\MSQLSERVER2008;" + ;
                 "Initial Catalog=HIX;" + ;
                 "User ID=exdnb;" + ;
                 "Password=P3rusql$;"

   oConn := win_oleCreateObject( "ADODB.Connection" )
   oConn:ConnectionString := cStr
   oConn:CursorLocation   := adUseClient
   oConn:Open()

RETURN oConn
```

### B. Modelo ADODB con Stored Procedures (`C:\HIX_MiApp\www\models\producto_model.prg`)

```harbour
#include "c:/HIX_MiApp/www/models/db_conn.prg"

#define adCmdStoredProc  4
#define adParamInput     1
#define adDouble         5
#define adVarChar      200

STATIC FUNCTION Producto_Listar()
   LOCAL oConn, oCmd, oRs, oErr
   LOCAL aRows := {}, hRow

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Listar"

      oRs := oCmd:Execute()
      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "CODIGO" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "CODIGO" ):Value ) ) )
         hRow[ "PRODUCTO" ]   := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "PRODUCTO" ):Value ) ) )
         hRow[ "CARGO_BASE" ] := oRs:Fields( "CARGO_BASE" ):Value
         hRow[ "PROCESO" ]    := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "PROCESO" ):Value ) ) )
         AAdd( aRows, hRow )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
      RETURN { "error_sql" => oErr:Description }
   END SEQUENCE
RETURN aRows

STATIC FUNCTION Producto_Guardar( cCodigo, cProducto, nCargoBase, cProceso )
   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "mensaje" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Guardar"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@CODIGO",     adVarChar, adParamInput,  1, Left( hb_UTF8ToStr( cCodigo ), 1 ) ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@PRODUCTO",   adVarChar, adParamInput, 30, Left( hb_UTF8ToStr( cProducto ), 30 ) ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@CARGO_BASE", adDouble,  adParamInput,  8, nCargoBase ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@PROCESO",    adVarChar, adParamInput,  8, Left( hb_UTF8ToStr( cProceso ), 8 ) ) )

      oCmd:Execute()
      hResult[ "ok" ]      := .T.
      hResult[ "mensaje" ] := "Producto guardado correctamente."
      oConn:Close()
   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE
RETURN hResult

STATIC FUNCTION Producto_Eliminar( cCodigo )
   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "mensaje" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Eliminar"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@CODIGO", adVarChar, adParamInput, 1, Left( hb_UTF8ToStr( cCodigo ), 1 ) ) )

      oCmd:Execute()
      hResult[ "ok" ]      := .T.
      hResult[ "mensaje" ] := "Producto eliminado correctamente."
      oConn:Close()
   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE
RETURN hResult
```

### C. Rutas (`C:\HIX_MiApp\www\routes\routes.json`)

```json
[
  {
    "name": "producto.index",
    "url": "/producto",
    "action": "controllers/producto.prg",
    "method": "GET"
  },
  {
    "name": "producto.api",
    "url": "/producto/api",
    "action": "controllers/producto_api.prg",
    "method": "POST"
  }
]
```

### D. Controladores (`www\controllers\producto.prg` y `producto_api.prg`)

**Vista (`producto.prg`):**
```harbour
FUNCTION Main()
RETURN UView( "producto.html", "Mantenimiento de Productos" )
```

**API Unificada (`producto_api.prg`):**
```harbour
FUNCTION Main()
   LOCAL hParams := UPost()
   LOCAL cAccion := Lower( AllTrim( hb_HGetDef( hParams, "accion", "" ) ) )
   LOCAL uRes

   DO CASE
      CASE cAccion == "listar"
         uRes := Producto_Listar()
      CASE cAccion == "guardar"
         uRes := Producto_Guardar( ;
            AllTrim( hb_HGetDef( hParams, "CODIGO", "" ) ), ;
            AllTrim( hb_HGetDef( hParams, "PRODUCTO", "" ) ), ;
            Val( hb_ValToStr( hb_HGetDef( hParams, "CARGO_BASE", "0" ) ) ), ;
            AllTrim( hb_HGetDef( hParams, "PROCESO", "" ) ) )
      CASE cAccion == "eliminar"
         uRes := Producto_Eliminar( AllTrim( hb_HGetDef( hParams, "CODIGO", "" ) ) )
      OTHERWISE
         uRes := { "ok" => .F., "mensaje" => "Acción API no reconocida." }
   ENDCASE

RETURN USendJson( uRes )

#include "c:/HIX_MiApp/www/models/producto_model.prg"
```

### E. Vista TWeb (`C:\HIX_MiApp\www\views\producto.html`)

```html
@args cTitulo = ''
@prg
#include "c:/HIX_MiApp/include/tweb.ch"

   LOCAL oWeb, oForm, oBrw, oCol
   LOCAL hOptions, aEvents

   DEFINE WEB oWeb TITLE cTitulo TABLES

      oWeb:cPathTpl := 'C:/HIX_MiApp/www/tweb/tpl/'

      DEFINE FORM oForm ID 'frm_producto' API '/producto/api' OF oWeb

         HTML oForm
            <div class="container mt-4">
               <div class="card shadow-sm">
                  <div class="card-header bg-primary text-white d-flex justify-content-between align-items-center">
                     <h5 class="mb-0"><i class="fa fa-box mr-2"></i> <$ cTitulo $></h5>
                     <span class="badge badge-light text-primary">Catálogo SQL Server</span>
                  </div>
                  <div class="card-body">
         ENDTEXT

         INIT FORM oForm

            ROW oForm
               COL oForm GRID 2
                  GET ID 'codigo' VALUE '' LABEL 'Código' PLACEHOLDER 'Ej: A' ;
                      GRID 12 CLASS 'text-uppercase font-weight-bold text-center' ;
                      PROP 'maxlength="1"' OF oForm
               ENDCOL oForm

               COL oForm GRID 5
                  GET ID 'producto' VALUE '' LABEL 'Descripción del Producto' PLACEHOLDER 'Nombre del producto...' ;
                      GRID 12 PROP 'maxlength="30"' OF oForm
               ENDCOL oForm

               COL oForm GRID 2
                  GET ID 'cargo_base' VALUE '0.00' LABEL 'Cargo Base' TYPE 'number' ALIGN 'right' ;
                      GRID 12 PROP 'step="0.01"' OF oForm
               ENDCOL oForm

               COL oForm GRID 3
                  GET ID 'proceso' VALUE '' LABEL 'Proceso' PLACEHOLDER 'Ej: PROC01' ;
                      GRID 12 PROP 'maxlength="8"' OF oForm
               ENDCOL oForm
            ENDROW oForm

            ROW oForm CLASS 'mt-2 mb-3'
               COL oForm GRID 12
                  DEFINE BUTTON GROUP OF oForm
                     BUTTON GROUP ID 'btn_nuevo' LABEL ' Nuevo' ICON '<i class="fa fa-file"></i>' ;
                            CLASS 'btn btn-outline-secondary mr-2' ACTION 'NuevoProducto()' OF oForm

                     BUTTON GROUP ID 'btn_guardar' LABEL ' Guardar' ICON '<i class="fa fa-save"></i>' ;
                            CLASS 'btn btn-primary mr-2' ACTION 'GuardarProducto()' OF oForm

                     BUTTON GROUP ID 'btn_eliminar' LABEL ' Eliminar' ICON '<i class="fa fa-trash"></i>' ;
                            CLASS 'btn btn-danger' ACTION 'EliminarProducto()' OF oForm
                  ENDGROUP OF oForm
               ENDCOL oForm
            ENDROW oForm

            ROW oForm
               COL oForm GRID 12
                  hOptions := { ;
                     'height'      => '360px', ;
                     'layout'      => 'fitColumns', ;
                     'selectable'  => 1, ;
                     'placeholder' => 'No hay productos registrados' ;
                  }
                  aEvents := {}

                  DEFINE BROWSE oBrw ID 'grid_productos' OPTIONS hOptions EVENTS aEvents OF oForm
                     COL oCol TO oBrw CONFIG { 'title' => 'Código',     'field' => 'CODIGO',     'width' => 110, 'hozAlign' => 'center' }
                     COL oCol TO oBrw CONFIG { 'title' => 'Producto',   'field' => 'PRODUCTO',   'minWidth' => 260 }
                     COL oCol TO oBrw CONFIG { 'title' => 'Cargo Base', 'field' => 'CARGO_BASE', 'width' => 150, 'hozAlign' => 'right', 'formatter' => 'money', 'formatterParams' => { 'precision' => 2 } }
                     COL oCol TO oBrw CONFIG { 'title' => 'Proceso',    'field' => 'PROCESO',    'width' => 150, 'hozAlign' => 'center' }
                  INIT BROWSE oBrw
               ENDCOL oForm
            ENDROW oForm

         ENDFORM oForm

         HTML oForm
                  </div>
               </div>
            </div>
            <script src="/public/js/producto.js"></script>
         ENDTEXT

   INIT WEB oWeb RETURN
@endprg
```

### F. JavaScript Externo con Bootbox (`C:\HIX_MiApp\www\public\js\producto.js`)

```javascript
function MostrarAlerta( cMensaje, lError ) {
   if ( typeof bootbox !== 'undefined' ) {
      var cTitulo = lError
         ? '<span class="text-danger"><i class="fa fa-exclamation-triangle mr-1"></i> Atención</span>'
         : '<span class="text-primary"><i class="fa fa-info-circle mr-1"></i> Información</span>';
      bootbox.alert({ title: cTitulo, message: cMensaje, backdrop: true });
   } else {
      alert( cMensaje.replace( /<[^>]*>?/gm, '' ) );
   }
}

function ConfirmarAccion( cMensaje, fnAceptar ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.confirm({
         title:   '<span class="text-danger"><i class="fa fa-trash mr-1"></i> Confirmar eliminación</span>',
         message: cMensaje,
         buttons: {
            confirm: { label: '<i class="fa fa-check"></i> Sí, eliminar', className: 'btn-danger' },
            cancel:  { label: '<i class="fa fa-times"></i> Cancelar',    className: 'btn-secondary' }
         },
         callback: function( result ) {
            if ( result && typeof fnAceptar === 'function' ) fnAceptar();
         }
      });
   } else if ( confirm( cMensaje.replace( /<[^>]*>?/gm, '' ) ) ) {
      if ( typeof fnAceptar === 'function' ) fnAceptar();
   }
}

function GetGridProductos() {
   var oTable = Tabulator.findTable( '#frm_producto-grid_productos' );
   return Array.isArray( oTable ) ? ( oTable.length > 0 ? oTable : null ) : ( oTable || null );
}

function ProductoApi( cAccion, oDatos, fnOk ) {
   var cUrlApi  = $( '#frm_producto' ).data( 'api' ) || '/producto/api';
   var oPayload = Object.assign( { accion: cAccion }, oDatos || {} );

   $.post( cUrlApi, oPayload, function( res ) {
      if ( typeof fnOk === 'function' ) fnOk( res );
   }, 'json' ).fail( function( xhr ) {
      console.error( 'Error API [' + cAccion + ']:', xhr.responseText );
      MostrarAlerta( 'Error en el servidor al ejecutar: <b>' + cAccion + '</b>', true );
   });
}

$( document ).ready( function() {
   CargarProductos();
   var oGrid = GetGridProductos();
   if ( oGrid ) {
      oGrid.on( 'rowClick', function( e, row ) { SeleccionarFila( e, row ); } );
   }
});

function CargarProductos() {
   ProductoApi( 'listar', {}, function( data ) {
      if ( data && data.error_sql ) {
         MostrarAlerta( 'Error SQL Server: ' + data.error_sql, true );
         return;
      }
      var oGrid = GetGridProductos();
      if ( oGrid ) oGrid.setData( data );
   });
}

function SeleccionarFila( e, row ) {
   var data = row.getData();
   $( '#frm_producto-codigo' ).val( data.CODIGO ).prop( 'readonly', true );
   $( '#frm_producto-producto' ).val( data.PRODUCTO );
   $( '#frm_producto-cargo_base' ).val( data.CARGO_BASE );
   $( '#frm_producto-proceso' ).val( data.PROCESO );
}

function NuevoProducto() {
   $( '#frm_producto-codigo' ).val( '' ).prop( 'readonly', false ).focus();
   $( '#frm_producto-producto' ).val( '' );
   $( '#frm_producto-cargo_base' ).val( '0.00' );
   $( '#frm_producto-proceso' ).val( '' );
   var oGrid = GetGridProductos();
   if ( oGrid ) oGrid.deselectRow();
}

function GuardarProducto() {
   var cCodigo    = $( '#frm_producto-codigo' ).val().trim().toUpperCase();
   var cProducto  = $( '#frm_producto-producto' ).val().trim();
   var nCargoBase = parseFloat( $( '#frm_producto-cargo_base' ).val() ) || 0;
   var cProceso   = $( '#frm_producto-proceso' ).val().trim();

   if ( cCodigo === '' ) {
      MostrarAlerta( 'Debes ingresar el <b>Código</b> del producto.', true );
      $( '#frm_producto-codigo' ).focus();
      return;
   }
   if ( cProducto === '' ) {
      MostrarAlerta( 'Debes ingresar la <b>descripción</b> del producto.', true );
      $( '#frm_producto-producto' ).focus();
      return;
   }

   ProductoApi( 'guardar', { CODIGO: cCodigo, PRODUCTO: cProducto, CARGO_BASE: nCargoBase, PROCESO: cProceso }, function( res ) {
      if ( res.ok ) {
         MostrarAlerta( res.mensaje, false );
         NuevoProducto();
         CargarProductos();
      } else {
         MostrarAlerta( res.mensaje, true );
      }
   });
}

function EliminarProducto() {
   var cCodigo   = $( '#frm_producto-codigo' ).val().trim();
   var cProducto = $( '#frm_producto-producto' ).val().trim();

   if ( cCodigo === '' ) {
      MostrarAlerta( 'Selecciona un producto de la grilla para eliminar.', true );
      return;
   }

   ConfirmarAccion( '¿Estás seguro de eliminar el producto <b>' + cCodigo + ' - ' + cProducto + '</b>?', function() {
      ProductoApi( 'eliminar', { CODIGO: cCodigo }, function( res ) {
         if ( res.ok ) {
            MostrarAlerta( res.mensaje, false );
            NuevoProducto();
            CargarProductos();
         } else {
            MostrarAlerta( res.mensaje, true );
         }
      });
   });
}
```
