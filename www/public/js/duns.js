function Alerta( cMsg, lError, fnOk ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.alert({ title: lError ? 'Atención' : 'Información', message: cMsg, callback: fnOk || null });
   } else {
      alert( cMsg );
      if ( fnOk ) fnOk();
   }
}

function LlamarApiDuns( cAccion, oDatos, fnOk ) {
   var cUrl = $( '#frm_duns' ).data( 'api' ) || $( '#frm_duns_sec' ).data( 'api' ) || $( '#frm_duns_edit' ).data( 'api' ) || '/duns/api';
   $.post( cUrl, Object.assign( { accion: cAccion }, oDatos ), fnOk, 'json' )
    .fail( function( xhr ) { Alerta( 'Error de servidor (' + xhr.status + ').', true ); });
}

function VolverDuns() {
   var cUrl = $( '#frm_duns_sec-rutas_nav span' ).data( 'index' );
   if ( cUrl ) window.location.href = cUrl;
}

function VolverSecciones() {
   var $nav = $( '#frm_duns_edit-rutas_nav span' );
   var cUrl = $nav.data( 'secciones' );
   if ( cUrl ) {
      window.location.href = cUrl + '?duns=' + encodeURIComponent( $nav.data( 'duns' ) ) +
                                    '&ruc=' + encodeURIComponent( $nav.data( 'ruc' ) );
   }
}


var oGridDuns = null;

function BuscarDuns() {
   if ( !oGridDuns ) return;
   oGridDuns.setPage( 1 );
}

$( document ).ready( function() {
   $( '#frm_duns-buscar' ).on( 'keypress', function( e ) {
      if ( e.which === 13 ) {
         e.preventDefault();
         BuscarDuns();
      }
   });

   // Pantalla 1: Empresas DUNS (Paginación Remota con $.post)
   oGridDuns = Tabulator.findTable( '#frm_duns-grid_duns' );
   if ( Array.isArray( oGridDuns ) ) oGridDuns = oGridDuns[ 0 ];

   if ( oGridDuns ) {
      var cUrlApi = $( '#frm_duns' ).data( 'api' ) || '/duns/api';

      // Tabulator llama a esta función en cada cambio de página y al llamar setPage(1)
      oGridDuns.options.ajaxRequestFunc = function( url, config, params ) {
         return new Promise( function( resolve, reject ) {
            $.post( cUrlApi, {
               accion: 'listar',
               page:   params.page || 1,
               size:   params.size || 15,
               tag:    $( '#frm_duns-tipo_busqueda' ).val() || 'NOMBRE',
               search: ( $( '#frm_duns-buscar' ).val() || '' ).trim()
            }, function( res ) {
               if ( res && res.error_sql ) Alerta( res.error_sql, true );
               resolve( res );
            }, 'json' ).fail( function( err ) {
               reject( err );
            });
         });
      };

      oGridDuns.setPage( 1 );

      oGridDuns.on( 'rowClick', function( e, row ) {
         var cUrl = $( '#frm_duns-rutas_nav span' ).data( 'secciones' );
         var d = row.getData();
         window.location.href = cUrl + '?duns=' + encodeURIComponent( d.DUNSNUM ) + '&ruc=' + encodeURIComponent( d.RUC );
      });
   }

   // Pantalla 2: Secciones del DUNS
   var oGridSec = Tabulator.findTable( '#frm_duns_sec-grid_secciones' );
   if ( Array.isArray( oGridSec ) ) oGridSec = oGridSec[ 0 ];

   if ( oGridSec ) {
      var $nav = $( '#frm_duns_sec-rutas_nav span' );
      LlamarApiDuns( 'secciones', { duns: $nav.data( 'duns' ) }, function( data ) {
         if ( data && data.error_sql ) return Alerta( data.error_sql, true );
         oGridSec.setData( data );
      });

      oGridSec.on( 'rowClick', function( e, row ) {
         var s = row.getData();
         window.location.href = $nav.data( 'edit' ) + '?duns=' + encodeURIComponent( $nav.data( 'duns' ) ) +
                                       '&ruc=' + encodeURIComponent( $nav.data( 'ruc' ) ) +
                                       '&seccion=' + encodeURIComponent( s.SECCION );
      });
   }
});

function GuardarSeccion() {
   var $nav    = $( '#frm_duns_edit-rutas_nav span' );
   var cCadena = '';

   $( '.campo-duns' ).each( function() {
      var cId    = $( this ).attr( 'id' ) || '';
      var nPos   = cId.indexOf( 'campo_' );
      if ( nPos === -1 ) return;

      var cCampo = cId.substring( nPos + 6 );
      var cValor = ( $( this ).val() || '' ).trim();

      if ( $( this ).attr( 'type' ) === 'date' && cValor.length === 10 ) {
         var aF = cValor.split( '-' );
         cValor = aF[ 2 ] + '/' + aF[ 1 ] + '/' + aF[ 0 ];
      }

      if ( cValor !== '' && cValor !== '0' ) {
         cCadena += 'æ' + cCampo + cValor;
      }
   });

   LlamarApiDuns( 'guardar', {
      duns:       $nav.data( 'duns' ),
      seccion:    $nav.data( 'seccion' ),
      datacadena: cCadena
   }, function( res ) {
      Alerta( res.mensaje, !res.ok, res.ok ? VolverSecciones : null );
   });
}


