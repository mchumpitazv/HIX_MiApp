// Muestra un mensaje de alerta simple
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

// Valida antes de enviar el formulario tradicional
function EnviarLogin() {
   var cUsuario  = $( '#frm_login-username' ).val().trim();
   var cPassword = $( '#frm_login-password' ).val();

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

   // Leer el token _csrf generado dentro de #csrf_box
   var cToken = $( '#csrf_box input[name="_csrf"]' ).val();
   console.log( 'Token CSRF leído:', cToken );

   // Desactivar botón para evitar doble clic
   $( '#frm_login-btn_login' ).prop( 'disabled', true );

   // Crear formulario POST limpio hacia /auth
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

// Al cargar la página
$( document ).ready( function() {
   // Ajusta el ancho de la tarjeta del login en celulares sin romper el diseño de PC
   $( '#frm_login .card, #frm_login [class*="col-"]' ).first()
      .removeClass( 'col-3 col-4 col-5' )
      .addClass( 'col-11 col-sm-8 col-md-5 col-lg-4 mx-auto' );
      
   $( '#frm_login-username' ).focus();

   $( '#frm_login-username, #frm_login-password' ).on( 'keypress', function( e ) {
      if ( e.which === 13 ) {
         EnviarLogin();
      }
   });
});
