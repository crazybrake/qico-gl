/*
 * tty.c: tty_select() and tty_hasdata() watch the control socket: a
 * hangup of qcc ends a wait for the link at once, another command does
 * not shorten it, a broken datagram does not make it spin.
 */
#include "headers.h"
#include <sys/socket.h>
#include "clserv.h"
#include "tty.h"
#include "unit.h"
#include <sys/resource.h>
#include <netinet/in.h>
#include <arpa/inet.h>

static int srv;			/* the side of the queue manager */
static struct sockaddr_in line;	/* the address of ssock */

/* send a packet to the line from a child after msec */
static void later(int msec, const char *pkt, size_t len, int raw)
{
	fflush( NULL );
	if ( fork() == 0 ) {
		usleep( msec * 1000 );
		if ( raw )
			sendto( srv, pkt, len, 0, (struct sockaddr *) &line, sizeof( line ));
		else
			xsendto( srv, pkt, len, (struct sockaddr *) &line );
		_exit( 0 );
	}
}

static void put_link(int fd, int msec)
{
	fflush( NULL );
	if ( fork() == 0 ) {
		usleep( msec * 1000 );
		if ( write( fd, "x", 1 ) != 1 )
			_exit( 1 );
		_exit( 0 );
	}
}

static double now(void)
{
	struct timeval tv;

	gettimeofday( &tv, NULL );
	return tv.tv_sec + tv.tv_usec / 1e6;
}

static double cpu(void)
{
	struct rusage ru;

	getrusage( RUSAGE_SELF, &ru );
	return ru.ru_utime.tv_sec + ru.ru_stime.tv_sec
		+ ( ru.ru_utime.tv_usec + ru.ru_stime.tv_usec ) / 1e6;
}

int main(void)
{
	struct sockaddr_in sa;
	socklen_t len = sizeof( sa );
	struct timeval tv;
	boolean rd, wd;
	int sv[2], rc;
	double t, c;

	/* a queue manager and a line on the loopback, as cls_conn() makes them */
	srv = socket( AF_INET, SOCK_DGRAM, 0 );
	memset( &sa, 0, sizeof( sa ));
	sa.sin_family = AF_INET;
	sa.sin_addr.s_addr = htonl( INADDR_LOOPBACK );
	CHECK_INT( bind( srv, (struct sockaddr *) &sa, sizeof( sa )), 0 );
	CHECK_INT( getsockname( srv, (struct sockaddr *) &sa, &len ), 0 );
	ssock = socket( AF_INET, SOCK_DGRAM, 0 );
	CHECK_INT( connect( ssock, (struct sockaddr *) &sa, sizeof( sa )), 0 );
	len = sizeof( line );
	CHECK_INT( getsockname( ssock, (struct sockaddr *) &line, &len ), 0 );
	xsend_cb = xsend;
	CHECK_INT( socketpair( AF_UNIX, SOCK_STREAM, 0, sv ), 0 );
	tty_fd = sv[0];
	is_ip = 1;

	/* nothing comes: the full time, as before */
	rd = TRUE; tv.tv_sec = 1; tv.tv_usec = 0; t = now();
	CHECK_INT( tty_select( &rd, NULL, &tv ), 0 );
	CHECK( !rd && now() - t > 0.9 );

	/* data of the link */
	put_link( sv[1], 200 );
	rd = TRUE; tv.tv_sec = 5; tv.tv_usec = 0; t = now();
	CHECK_INT( tty_select( &rd, NULL, &tv ), 1 );
	CHECK( rd && now() - t < 2 );
	CHECK_INT( tty_getc( 1 ), 'x' );

	/* a skip is taken, and tty_hasdata() still waits for the data */
	rxstatus = 0;
	later( 200, "\1\0L", 3, 0 );
	put_link( sv[1], 2300 );
	t = now();
	CHECK_INT( tty_hasdata( 6, 0 ), 1 );
	CHECK( now() - t > 2 && now() - t < 5 );
	CHECK_INT( rxstatus, RX_SKIP );
	CHECK_INT( tty_gothup, HUP_NONE );
	CHECK_INT( tty_getc( 1 ), 'x' );

	/* a skip does not make the wait longer */
	later( 1200, "\1\0L", 3, 0 );
	t = now();
	CHECK_INT( tty_hasdata( 3, 0 ), 0 );
	CHECK( now() - t > 1.9 && now() - t < 4.5 );

	/* datagrams without a length: no loop at 100% CPU */
	later( 100, "", 0, 1 );
	later( 200, "\1", 1, 1 );
	later( 300, "\0\0", 2, 1 );
	t = now(); c = cpu();
	CHECK_INT( tty_hasdata( 2, 0 ), 0 );
	CHECK( now() - t > 0.9 && cpu() - c < 0.3 );

	/* the hangup: at once, not after the 8 seconds */
	later( 300, "\1\0N", 3, 0 );
	rd = TRUE; wd = FALSE; tv.tv_sec = 8; tv.tv_usec = 0; t = now();
	rc = tty_select( &rd, &wd, &tv );
	CHECK( rc > 0 && !rd && !wd );
	CHECK( now() - t < 2 );
	CHECK_INT( tty_gothup, HUP_OPERATOR );

	/* the same for the protocols that read by characters */
	tty_gothup = HUP_NONE;
	later( 300, "\1\0N", 3, 0 );
	t = now();
	CHECK_INT( tty_getc( 8 ), RCDO );
	CHECK( now() - t < 2 );

	/* the queue manager is gone: the wait goes on without it */
	tty_gothup = HUP_NONE;
	close( srv );
	xsend( ssock, "x", 1 );
	t = now(); c = cpu();
	CHECK_INT( tty_hasdata( 2, 0 ), 0 );
	CHECK( now() - t > 0.9 && cpu() - c < 0.3 );

	UNIT_DONE( "ttyevt" );
}
