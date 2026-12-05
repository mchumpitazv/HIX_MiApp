/* ==========================================================================
   1. HERRAMIENTAS DE APOYO (Alertas y Comunicación con Harbour)
   ========================================================================== */

// Muestra una ventana emergente bonita (usando Bootbox) en lugar del alert feo del navegador.
// cMsg: Texto a mostrar | lError: true = título 'Atención', false = 'Información' | fnOk: función a ejecutar al cerrar
function Alerta( cMsg, lError, fnOk ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.alert({
         title:    lError ? 'Atención' : 'Información',
         message:  cMsg,
         callback: fnOk || null
      });
   } else {
      // Plan B: Si Bootbox no cargó, quita las etiquetas HTML (<br>, <b>) y usa alert() normal
      alert( cMsg.replace( /<[^>]*>?/gm, '' ) );
      if ( fnOk ) fnOk();
   }
}

// Envía datos en segundo plano (AJAX / POST) al controlador 'producto_api.prg' sin recargar la página.
// cAccion: 'listar', 'guardar' o 'eliminar' | oDatos: objeto con los datos | fnOk: qué hacer con la respuesta
function LlamarApi( cAccion, oDatos, fnOk ) {
   // Busca la URL de la API configurada en el formulario (o usa '/producto/api' por defecto)
   var cUrl = $( '#frm_producto' ).data( 'api' ) || $( '#frm_producto_edit' ).data( 'api' ) || '/producto/api';
   
   // Une { accion: cAccion } con los datos enviados y hace el POST esperando un JSON de vuelta
   $.post( cUrl, Object.assign( { accion: cAccion }, oDatos ), fnOk, 'json' )
    .fail( function( xhr ) {
       // Si el servidor se cae o hay error 404/500, avisa al usuario
       Alerta( 'Error de comunicación con el servidor (' + xhr.status + ').', true );
    });
}


/* ==========================================================================
   2. NAVEGACIÓN ENTRE PANTALLAS (Listado <-> Formulario)
   ========================================================================== */

// Se ejecuta al hacer clic en el botón "Nuevo Producto" de la vista de listado
function NuevoProducto() {
   // Lee la ruta '/producto/new' que Harbour dejó escondida en el control SAY 'rutas_nav'
   var cUrl = $( '#frm_producto-rutas_nav span' ).data( 'new' );
   if ( cUrl ) window.location.href = cUrl; // Redirige el navegador a esa ruta
}

// Se ejecuta al hacer clic en "Volver al Listado" o automáticamente tras guardar/eliminar con éxito
function Volver() {
   // Lee la ruta '/producto' que Harbour dejó escondida en el formulario de edición
   var cUrl = $( '#frm_producto_edit-rutas_nav span' ).data( 'index' );
   if ( cUrl ) window.location.href = cUrl; // Regresa a la pantalla principal de la tabla
}


/* ==========================================================================
   3. INICIALIZACIÓN DE LA TABLA (Solo corre en la pantalla de Listado)
   ========================================================================== */

// $( document ).ready(...) espera a que toda la página HTML termine de dibujar antes de ejecutar este bloque
$( document ).ready( function() {
   // Busca la tabla Tabulator creada por TWeb (TWeb le pone el prefijo 'frm_producto-' al ID)
   var oGrid = Tabulator.findTable( '#frm_producto-grid_productos' );
   if ( Array.isArray( oGrid ) ) oGrid = oGrid[ 0 ];
   
   // Si no encuentra la tabla (porque estamos en la pantalla de edición), se detiene aquí y no hace nada
   if ( !oGrid ) return;

   // Pide a Harbour la lista de productos y los carga dentro de la tabla
   LlamarApi( 'listar', {}, function( data ) {
      if ( data && data.error_sql ) return Alerta( data.error_sql, true ); // Muestra error si falló SQL
      oGrid.setData( data ); // Llena la grilla con el JSON recibido
   });

   // Escucha cuando el usuario hace clic sobre cualquier fila de la tabla
   oGrid.on( 'rowClick', function( e, row ) {
      var cUrlEdit = $( '#frm_producto-rutas_nav span' ).data( 'edit' ); // Lee ruta '/producto/edit'
      if ( cUrlEdit ) {
         // Abre el formulario enviando el código del producto seleccionado en la URL (?codigo=XXX)
         window.location.href = cUrlEdit + '?codigo=' + encodeURIComponent( row.getData().CODIGO );
      }
   });
});


/* ==========================================================================
   4. ACCIONES DEL FORMULARIO (Guardar y Eliminar)
   ========================================================================== */

// Se ejecuta al hacer clic en "Guardar Cambios"
function GuardarProducto() {
   // Lee lo que el usuario escribió en cada caja de texto (TWeb nombra los inputs como: idForm + '-' + idControl)
   var oDatos = {
      CODIGO:     $( '#frm_producto_edit-codigo' ).val().trim().toUpperCase(), // Quita espacios y pasa a MAYÚSCULAS
      PRODUCTO:   $( '#frm_producto_edit-producto' ).val().trim(),
      CARGO_BASE: parseFloat( $( '#frm_producto_edit-cargo_base' ).val() ) || 0, // Convierte a número (0 si está vacío)
      PROCESO:    $( '#frm_producto_edit-proceso' ).val().trim()
   };

   // Validaciones básicas antes de enviar nada al servidor
   if ( !oDatos.CODIGO )   return Alerta( 'Ingrese el Código.', true );
   if ( !oDatos.PRODUCTO ) return Alerta( 'Ingrese la descripción del producto.', true );

   // Envía los datos a Harbour. Al terminar, muestra la respuesta y si todo salió bien (res.ok), ejecuta Volver()
   LlamarApi( 'guardar', oDatos, function( res ) {
      Alerta( res.mensaje, !res.ok, res.ok ? Volver : null );
   });
}

// Se ejecuta al hacer clic en "Eliminar"
function EliminarProducto() {
   var cCodigo = $( '#frm_producto_edit-codigo' ).val().trim();
   if ( !cCodigo ) return;

   // Pide confirmación antes de borrar
   bootbox.confirm( '¿Eliminar el producto <b>' + cCodigo + '</b>?', function( ok ) {
      if ( ok ) {
         // Si el usuario pulsó "Aceptar" (ok = true), llama a la API para borrar y luego vuelve al listado
         LlamarApi( 'eliminar', { CODIGO: cCodigo }, function( res ) {
            Alerta( res.mensaje, !res.ok, res.ok ? Volver : null );
         });
      }
   });
}
