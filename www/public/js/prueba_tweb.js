function GuardarDatos() {
   var cNombre = $('#mi_formulario-nombre').val();
   var cEmail  = $('#mi_formulario-email').val();

   if ( cNombre.trim() === '' ) {
      MsgError( 'Por favor ingresa el nombre de usuario.' );
      $('#mi_formulario-nombre').focus();
      return;
   }

   MsgInfo( 'Datos capturados en TWeb:<br><b>Nombre:</b> ' + cNombre + '<br><b>Email:</b> ' + cEmail );
}