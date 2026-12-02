/*
 * Harbour 3.2.1dev (r2607071005)
 * Microsoft Visual C 19.34.31937 (64-bit)
 * Generated C source from "src\app.prg"
 */

#include "hbvmpub.h"
#include "hbinit.h"


HB_FUNC( MAIN );
HB_FUNC_EXTERN( THIXSERVER );


HB_INIT_SYMBOLS_BEGIN( hb_vm_SymbolInit_APP )
{ "MAIN", {HB_FS_PUBLIC | HB_FS_FIRST | HB_FS_LOCAL}, {HB_FUNCNAME( MAIN )}, NULL },
{ "NEW", {HB_FS_PUBLIC | HB_FS_MESSAGE}, {NULL}, NULL },
{ "THIXSERVER", {HB_FS_PUBLIC}, {HB_FUNCNAME( THIXSERVER )}, NULL },
{ "ALLOWDIR", {HB_FS_PUBLIC | HB_FS_MESSAGE}, {NULL}, NULL },
{ "START", {HB_FS_PUBLIC | HB_FS_MESSAGE}, {NULL}, NULL }
HB_INIT_SYMBOLS_EX_END( hb_vm_SymbolInit_APP, "src\\app.prg", 0x0, 0x0003 )

#if defined( HB_PRAGMA_STARTUP )
   #pragma startup hb_vm_SymbolInit_APP
#elif defined( HB_DATASEG_STARTUP )
   #define HB_DATASEG_BODY    HB_DATASEG_FUNC( hb_vm_SymbolInit_APP )
   #include "hbiniseg.h"
#endif

HB_FUNC( MAIN )
{
	static const HB_BYTE pcode[] =
	{
		13,1,0,36,18,0,48,1,0,176,2,0,12,0,
		112,0,80,1,36,25,0,48,3,0,95,1,106,5,
		116,119,101,98,0,120,112,2,73,36,26,0,48,3,
		0,95,1,106,7,112,117,98,108,105,99,0,120,112,
		2,73,36,27,0,48,3,0,95,1,106,6,102,105,
		108,101,115,0,120,112,2,73,36,32,0,48,4,0,
		95,1,112,0,73,36,34,0,100,110,7
	};

	hb_vmExecute( pcode, symbols );
}

