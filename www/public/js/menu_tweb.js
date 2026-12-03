function AltoIframe() {
   return Math.max( $( window ).height() - 140, 520 );
}

function SeleccionarGrupo( cGrupo ) {
   $( '.btn-rail' ).removeClass( 'activo' );
   $( '#frm_menu-rail_' + cGrupo ).addClass( 'activo' );

   if ( cGrupo === 'home' ) {
      $( '.grupo-modulo' ).addClass( 'd-none' );
      $( '#frm_menu-sub_dashboard' ).removeClass( 'd-none' );
      MostrarDashboard( $( '#frm_menu-sub_dashboard' )[ 0 ] );
   } else {
      $( '#frm_menu-sub_dashboard' ).addClass( 'd-none' );
      $( '.grupo-modulo' ).removeClass( 'd-none' );
   }
}

function MostrarDashboard( btn ) {
   $( '.btn-sub' ).removeClass( 'activo' );
   if ( btn ) $( btn ).addClass( 'activo' );

   var cHtml = '<div class="bg-white p-4 rounded shadow-sm border w-100">' +
               '<h4>Bienvenido, ' + ( typeof NOMBRE_USUARIO !== 'undefined' ? NOMBRE_USUARIO : 'Usuario' ) + '</h4>' +
               '<p class="text-muted mb-0">Seleccione <b>Módulos</b> a la izquierda para ver las opciones disponibles.</p>' +
               '</div>';

   $( '#frm_menu-zona_contenido' ).html( cHtml );
}

function IrModulo( cRuta, cTitulo, btn ) {
   if ( !cRuta ) return;

   $( '.btn-sub' ).removeClass( 'activo' );
   if ( btn ) $( btn ).addClass( 'activo' );

   var cHtml = '<div class="bg-white p-3 rounded shadow-sm border w-100">' +
               '<div class="font-weight-bold pb-2 border-bottom">' + ( cTitulo || 'Módulo' ) + '</div>' +
               '<div class="pt-2">' +
               '<iframe src="' + cRuta + '" class="w-100 border-0" style="height:' + AltoIframe() + 'px;"></iframe>' +
               '</div></div>';

   $( '#frm_menu-zona_contenido' ).html( cHtml );
}

function CerrarSesion( cUrlLogout ) {
   if ( typeof bootbox !== 'undefined' ) {
      bootbox.confirm({
         title: 'Cerrar Sesión',
         message: '¿Estás seguro de que deseas salir del sistema?',
         buttons: {
            confirm: { label: 'Sí, salir', className: 'btn-danger' },
            cancel:  { label: 'Cancelar',  className: 'btn-secondary' }
         },
         callback: function( ok ) {
            if ( ok ) window.location.href = cUrlLogout;
         }
      });
   } else if ( confirm( '¿Estás seguro de que deseas salir del sistema?' ) ) {
      window.location.href = cUrlLogout;
   }
}

$( window ).on( 'resize', function() {
   $( '#frm_menu-zona_contenido iframe' ).css( 'height', AltoIframe() + 'px' );
});
