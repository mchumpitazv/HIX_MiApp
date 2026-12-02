#define adUseClient 3

STATIC FUNCTION Db_OpenConn()
   LOCAL oConn
   LOCAL cStrConn

   // Usar exactamente la misma cadena en toda la app para aprovechar el Pool de Windows.
   // OLE DB Services=-1 activa el pooling y alistamiento automático de recursos.
   cStrConn := "Provider=MSOLEDBSQL;" + ;
               "Server=PERU-MCHUMPITAZ\MSQLSERVER2008;" + ;
               "Database=HIX;" + ;
               "UID=exdnb;" + ;
               "PWD=P3rusql$;" + ;
               "Encrypt=no;" + ;
               "OLE DB Services=-1;" + ;
               "Connect Timeout=5;"

   oConn := win_oleCreateObject( "ADODB.Connection" )
   oConn:CursorLocation := adUseClient // adUseClient (libera recursos del servidor SQL más rápido)
   oConn:Open( cStrConn )

RETURN oConn

STATIC FUNCTION Sql_Log( cTexto )
   LOCAL cLine := DToC( Date() ) + " " + Time() + " | " + cTexto + hb_eol()   
   hb_MemoWrit( ".logs\sql_error.log", cLine, .T. )
RETURN NIL

