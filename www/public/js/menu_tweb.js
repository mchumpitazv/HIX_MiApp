function AltoIframe() {
   return Math.max( $( window ).height() - 140, 520 );
}

function SeleccionarGrupo( cGrupo ) {
   // 1. Marcar botón activo en la barra oscura izquierda
   $( '.btn-rail' ).removeClass( 'activo' );
   $( '#frm_menu-rail_' + cGrupo ).addClass( 'activo' );

   // 2. Ocultar todos los submenús de la barra lavanda
   $( '#frm_menu-sub_dashboard, .grupo-modulo, .grupo-informes' ).addClass( 'd-none' );

   // 3. Mostrar únicamente el grupo elegido
   if ( cGrupo === 'home' ) {
      $( '#frm_menu-sub_dashboard' ).removeClass( 'd-none' );
      MostrarDashboard( $( '#frm_menu-sub_dashboard' )[ 0 ] );
   } else if ( cGrupo === 'modulos' ) {
      $( '.grupo-modulo' ).removeClass( 'd-none' );
   } else if ( cGrupo === 'informes' ) {
      $( '.grupo-informes' ).removeClass( 'd-none' );
   }
}

function MostrarDashboard( btn ) {
   $( '.btn-sub' ).removeClass( 'activo' );
   if ( btn ) $( btn ).addClass( 'activo' );

   var cHtml = '<div class="bg-white p-4 rounded shadow-sm border w-100">' +
               '<h4>Bienvenido, ' + ( typeof NOMBRE_USUARIO !== 'undefined' ? NOMBRE_USUARIO : 'Usuario' ) + '</h4>' +
               '<p class="text-muted mb-0">Seleccione <b>Módulos</b> o <b>Informes</b> a la izquierda para ver las opciones disponibles.</p>' +
               '</div>';

   $( '#frm_menu-zona_contenido' ).html( cHtml );
}

function IrModulo( cRuta, cTitulo, btn ) {
   if ( !cRuta ) return;
   console.log('ruta menu=>',cRuta);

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
