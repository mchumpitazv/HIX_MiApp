function MostrarAlerta( cMensaje, lError ) {
   if ( typeof bootbox !== 'undefined' ) {
      var cTitulo = lError
         ? '<span class="text-danger"><i class="fa fa-exclamation-triangle mr-1"></i> Atención</span>'
         : '<span class="text-primary"><i class="fa fa-info-circle mr-1"></i> Información</span>';

      bootbox.alert({
         title:    cTitulo,
         message:  cMensaje,
         backdrop: true
      });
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
            if ( result && typeof fnAceptar === 'function' ) {
               fnAceptar();
            }
         }
      });
   } else if ( confirm( cMensaje.replace( /<[^>]*>?/gm, '' ) ) ) {
      if ( typeof fnAceptar === 'function' ) {
         fnAceptar();
      }
   }
}

function GetGridProductos() {
   var oTable = Tabulator.findTable( '#frm_producto-grid_productos' );
   if ( Array.isArray( oTable ) ) {
      return oTable.length > 0 ? oTable[ 0 ] : null;
   }
   return oTable || null;
}

function ProductoApi( cAccion, oDatos, fnOk ) {
   var cUrlApi  = $( '#frm_producto' ).data( 'api' ) || '/producto/api';
   var oPayload = Object.assign( { accion: cAccion }, oDatos || {} );

   $.post( cUrlApi, oPayload, function( res ) {
      if ( typeof fnOk === 'function' ) {
         fnOk( res );
      }
   }, 'json' ).fail( function( xhr ) {
      console.error( 'Error API [' + cAccion + ']:', xhr.responseText );
      MostrarAlerta( 'Error en el servidor al ejecutar: <b>' + cAccion + '</b>', true );
   });
}

$( document ).ready( function() {
   CargarProductos();

   var oGrid = GetGridProductos();
   if ( oGrid ) {
      oGrid.on( 'rowClick', function( e, row ) {
         SeleccionarFila( e, row );
      });
   }
});

function CargarProductos() {
   ProductoApi( 'listar', {}, function( data ) {
      if ( data && data.error_sql ) {
         MostrarAlerta( 'Error SQL Server: ' + data.error_sql, true );
         return;
      }

      var oGrid = GetGridProductos();
      if ( oGrid ) {
         oGrid.setData( data );
      }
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
   if ( oGrid ) {
      oGrid.deselectRow();
   }
}

function GuardarProducto() {
   var cCodigo    = $( '#frm_producto-codigo' ).val().trim().toUpperCase();
   var cProducto  = $( '#frm_producto-producto' ).val().trim();
   var nCargoBase = parseFloat( $( '#frm_producto-cargo_base' ).val() ) || 0;
   var cProceso   = $( '#frm_producto-proceso' ).val().trim();

   if ( cCodigo === '' ) {
      MostrarAlerta( 'Debes ingresar el <b>Código</b> del producto (1 carácter).', true );
      $( '#frm_producto-codigo' ).focus();
      return;
   }

   if ( cProducto === '' ) {
      MostrarAlerta( 'Debes ingresar la <b>descripción</b> del producto.', true );
      $( '#frm_producto-producto' ).focus();
      return;
   }

   var oDatos = {
      CODIGO:     cCodigo,
      PRODUCTO:   cProducto,
      CARGO_BASE: nCargoBase,
      PROCESO:    cProceso
   };

   ProductoApi( 'guardar', oDatos, function( res ) {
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

   ConfirmarAccion(
      '¿Estás seguro de eliminar el producto <b>' + cCodigo + ' - ' + cProducto + '</b>?',
      function() {
         ProductoApi( 'eliminar', { CODIGO: cCodigo }, function( res ) {
            if ( res.ok ) {
               MostrarAlerta( res.mensaje, false );
               NuevoProducto();
               CargarProductos();
            } else {
               MostrarAlerta( res.mensaje, true );
            }
         });
      }
   );
}
