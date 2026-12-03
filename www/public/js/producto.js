function Alerta( cMsg, lError, fnOk ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.alert({
         title:    lError ? 'Atención' : 'Información',
         message:  cMsg,
         callback: fnOk || null
      });
   } else {
      alert( cMsg.replace( /<[^>]*>?/gm, '' ) );
      if ( fnOk ) fnOk();
   }
}

function LlamarApi( cAccion, oDatos, fnOk ) {
   var cUrl = $( '#frm_producto' ).data( 'api' ) || $( '#frm_producto_edit' ).data( 'api' ) || '/producto/api';
   $.post( cUrl, Object.assign( { accion: cAccion }, oDatos ), fnOk, 'json' )
    .fail( function( xhr ) {
       Alerta( 'Error de comunicación con el servidor (' + xhr.status + ').', true );
    });
}

function NuevoProducto() {
   var cUrl = $( '#frm_producto-rutas_nav span' ).data( 'new' );
   console.log('ruta js=>',cUrl)
   if ( cUrl ) window.location.href = cUrl;
}

function Volver() {
   var cUrl = $( '#frm_producto_edit-rutas_nav span' ).data( 'index' );
   if ( cUrl ) window.location.href = cUrl;
}

$( document ).ready( function() {
   var oGrid = Tabulator.findTable( '#frm_producto-grid_productos' );
   if ( Array.isArray( oGrid ) ) oGrid = oGrid[ 0 ];
   if ( !oGrid ) return;

   LlamarApi( 'listar', {}, function( data ) {
      if ( data && data.error_sql ) return Alerta( data.error_sql, true );
      oGrid.setData( data );
   });

   oGrid.on( 'rowClick', function( e, row ) {
      var cUrlEdit = $( '#frm_producto-rutas_nav span' ).data( 'edit' );
      if ( cUrlEdit ) {
         window.location.href = cUrlEdit + '?codigo=' + encodeURIComponent( row.getData().CODIGO );
      }
   });

});

function GuardarProducto() {
   var oDatos = {
      CODIGO:     $( '#frm_producto_edit-codigo' ).val().trim().toUpperCase(),
      PRODUCTO:   $( '#frm_producto_edit-producto' ).val().trim(),
      CARGO_BASE: parseFloat( $( '#frm_producto_edit-cargo_base' ).val() ) || 0,
      PROCESO:    $( '#frm_producto_edit-proceso' ).val().trim()
   };

   if ( !oDatos.CODIGO )   return Alerta( 'Ingrese el Código.', true );
   if ( !oDatos.PRODUCTO ) return Alerta( 'Ingrese la descripción del producto.', true );

   LlamarApi( 'guardar', oDatos, function( res ) {
      Alerta( res.mensaje, !res.ok, res.ok ? Volver : null );
   });
}

function EliminarProducto() {
   var cCodigo = $( '#frm_producto_edit-codigo' ).val().trim();
   if ( !cCodigo ) return;

   bootbox.confirm( '¿Eliminar el producto <b>' + cCodigo + '</b>?', function( ok ) {
      if ( ok ) {
         LlamarApi( 'eliminar', { CODIGO: cCodigo }, function( res ) {
            Alerta( res.mensaje, !res.ok, res.ok ? Volver : null );
         });
      }
   });
}
