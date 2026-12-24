/*
 * log.c: log_init() with a log file and with syslog names "$facility"
 * and "$facility:priority".
 */
#include "headers.h"
#include <syslog.h>
#include "unit.h"

/* as qico does it: log_done() before the next log_init() */
static int init(const char *name, const char *tty)
{
	int rc = log_init( name, tty );

	log_done();
	return rc;
}

int main(void)
{
	char fn[64];

	/* a log file */
	snprintf( fn, sizeof( fn ), "unit-log.%ld", (long) getpid());
	unlink( fn );
	CHECK_INT( init( fn, NULL ), 1 );
	CHECK( access( fn, F_OK ) == 0 );
	unlink( fn );
	CHECK_INT( init( "/nonexistent/dir/qico.log", NULL ), 0 );
	CHECK_INT( init( NULL, NULL ), 0 );

	/* syslog: a facility, with or without a priority */
	CHECK_INT( init( "$local0", NULL ), 1 );
	CHECK_INT( init( "$local0", "ttyS0" ), 1 );
	CHECK_INT( init( "$local0:info", NULL ), 1 );
	CHECK_INT( init( "$daemon:debug", "ttyS0" ), 1 );
	/* a bad priority: the default priority (info), the facility is good */
	CHECK_INT( init( "$local0:nosuch", NULL ), 1 );
	/* a bad facility: no syslog */
	CHECK_INT( init( "$nosuch", NULL ), 0 );
	CHECK_INT( init( "$nosuch:info", NULL ), 0 );
	CHECK_INT( init( "$", NULL ), 0 );

	UNIT_DONE( "log" );
}
