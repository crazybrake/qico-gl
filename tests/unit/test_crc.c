/*
 * CRC32 of crc.c and of ZModem (ls_zmodem.h), against the check value of
 * CRC-32 (the same as zlib): 0xcbf43926 for "123456789".
 */
#include "headers.h"
#include "crc.h"
#include "ls_zmodem.h"
#include "unit.h"

static unsigned long zcrc(const unsigned char *p, size_t n)
{
	unsigned long crc = LSZ_INIT_CRC32;

	while ( n-- )
		crc = LSZ_UPDATE_CRC32( *p++, crc );
	return LSZ_FINISH_CRC32( crc );
}

int main(void)
{
	const char *s = "123456789";

	CHECK_INT( CRC32_FINISH( crc32block( (void *) s, strlen( s ))), 0xcbf43926UL );
	CHECK_INT( CRC32_FINISH( crc32s( (void *) s )), 0xcbf43926UL );
	CHECK_INT( zcrc( (const unsigned char *) s, strlen( s )), 0xcbf43926UL );

	/* a NUL byte counts like each other byte */
	CHECK_INT( CRC32_FINISH( crc32block( "\0", 1 )), 0xd202ef8dUL );
	CHECK_INT( zcrc( (const unsigned char *) "\0", 1 ), 0xd202ef8dUL );
	CHECK( zcrc( (const unsigned char *) "a\0b", 3 ) != zcrc( (const unsigned char *) "a", 1 ));

	UNIT_DONE( "crc" );
}
