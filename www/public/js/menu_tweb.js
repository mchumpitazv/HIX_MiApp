function CalcularAltoIframe() {
   return Math.max( $( window ).height() - 140, 520 );
}

function CerrarSidebar() {
   if ( $( '.sidebar.left' ).css( 'left' ) === '0px' ) {
      $( '.btnsidebar' ).trigger( 'click' );
   }
}

function MarcarActivo( cRuta ) {
   $( '.sidebar-nav-menu' ).removeClass( 'sidebar-item-active' );
   if ( !cRuta ) {
      $( '.sidebar-nav-menu' ).first().addClass( 'sidebar-item-active' );
      return;
   }
   $( '.sidebar-nav-menu' ).filter( function() {
      return ( $( this ).attr( 'onclick' ) || '' ).indexOf( "'" + cRuta + "'" ) !== -1;
   }).addClass( 'sidebar-item-active' );
}

function MostrarDashboard() {
   CerrarSidebar();
   MarcarActivo( null );
   $( '#zona_modulo' ).addClass( 'd-none' );
   $( '#frm_menu-contenedor_iframe' ).empty();
   $( '#zona_dashboard' ).removeClass( 'd-none' );
}

function IrModulo( cRuta, cTitulo ) {
   if ( !cRuta ) return;

   CerrarSidebar();
   MarcarActivo( cRuta );

   $( '#frm_menu-lbl_titulo_modulo' )
      .empty()
      .append( $( '<i>', { 'class': 'fa fa-folder-open mr-2' } ) )
      .append( document.createTextNode( cTitulo || 'Módulo' ) );

   var $iframe = $( '<iframe>', {
      src: cRuta,
      'class': 'w-100 border-0 rounded',
      css: { height: CalcularAltoIframe() + 'px' }
   });

   $( '#zona_dashboard' ).addClass( 'd-none' );
   $( '#zona_modulo' ).removeClass( 'd-none' );
   $( '#frm_menu-contenedor_iframe' ).empty().append( $iframe );
}

$( window ).on( 'resize', function() {
   $( '#frm_menu-contenedor_iframe iframe' ).css( 'height', CalcularAltoIframe() + 'px' );
});
