/*
 * tools.c: qbasename() and the pid files of islocked(): empty, stale, of
 * a live process, and no file descriptor lost on each check.
 */
#include "headers.h"
#include "unit.h"

static void put(const char *fn, const char *text)
{
	FILE *f = fopen( fn, "w" );

	if ( f ) {
		fputs( text, f );
		fclose( f );
	}
}

/* the lowest free descriptor: it grows when a check loses one */
static int next_fd(void)
{
	int fd = open( "/dev/null", O_RDONLY ), n = fd;

	if ( fd >= 0 )
		close( fd );
	return n;
}

int main(void)
{
	char fn[64], buf[32];
	int i, fd0;

	CHECK_STR( qbasename( "/var/spool/ftn/file.pkt" ), "file.pkt" );
	CHECK_STR( qbasename( "file.pkt" ), "file.pkt" );
	CHECK_STR( qbasename( "/var/spool/" ), "" );

	snprintf( fn, sizeof( fn ), "unit-pid.%ld", (long) getpid());

	/* no file: not locked */
	unlink( fn );
	CHECK_INT( islocked( fn ), 0 );

	/* an empty file: locked, and the file is closed again */
	put( fn, "" );
	fd0 = next_fd();
	for ( i = 0; i < 10; i++ )
		CHECK_INT( islocked( fn ), 1 );
	CHECK_INT( next_fd(), fd0 );

	/* the pid of a live process: locked by it */
	snprintf( buf, sizeof( buf ), "%10ld\n", (long) getpid());
	put( fn, buf );
	CHECK_INT( islocked( fn ), getpid());
	CHECK_INT( next_fd(), fd0 );

	/* a pid that does not run: stale, the file is removed */
	put( fn, "  99999999\n" );
	CHECK_INT( islocked( fn ), 0 );
	CHECK( access( fn, F_OK ) != 0 );
	CHECK_INT( next_fd(), fd0 );

	unlink( fn );
	UNIT_DONE( "tools" );
}
