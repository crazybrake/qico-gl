/*
 * tty.c: tty_bufblock() and tty_bufflush() with a remote that does not
 * read: a hangup, the session limit, a lost connection or a long stall
 * end the wait; a slow remote gets all bytes in the right order.
 * Each case runs in a child with a limit, because the bug is an endless
 * loop.
 */
#include "headers.h"
#include <sys/socket.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include "clserv.h"
#include "tty.h"
#include "unit.h"

extern int tty_status;

#define TOTAL	400000

static int srv, sv[2];
static struct sockaddr_in line;
static time_t step = 0, skew = 0;	/* a clock that the test can move */

time_t time(time_t *t)
{
	struct timeval tv;

	gettimeofday( &tv, NULL );
	skew += step;
	tv.tv_sec += skew;
	if ( t )
		*t = tv.tv_sec;
	return tv.tv_sec;
}

static size_t part = 0;		/* write() takes so many bytes, then 6 s pass */

ssize_t write(int fd, const void *buf, size_t n)
{
	struct iovec v;
	ssize_t rc;

	v.iov_base = (void *) buf;
	v.iov_len = ( part && n > part ) ? part : n;
	rc = writev( fd, &v, 1 );
	if ( part && rc > 0 )
		skew += 6;
	return rc;
}

static unsigned char pat(size_t i)
{
	return (unsigned char) ( i * 7 + i / 251 + i / 65521 );
}

/* a child does fn() after msec */
static void later(int msec, void (*fn)(void))
{
	fflush( NULL );
	if ( fork() == 0 ) {
		usleep( msec * 1000 );
		fn();
		_exit( 0 );
	}
}

static void send_hangup(void)
{
	xsendto( srv, "\1\0N", 3, (struct sockaddr *) &line );
}

static void send_skip(void)
{
	xsendto( srv, "\1\0L", 3, (struct sockaddr *) &line );
}

static void hup_limit(int sig)
{
	(void) sig;
	tty_gothup = HUP_SESLIMIT;
}

static void in_ms(int msec, void (*h)(int))
{
	struct itimerval it;

	memset( &it, 0, sizeof( it ));
	it.it_value.tv_sec = msec / 1000;
	it.it_value.tv_usec = ( msec % 1000 ) * 1000;
	signal( SIGALRM, h );
	setitimer( ITIMER_REAL, &it, NULL );
}

static void jump(int sig)
{
	(void) sig;
	skew += 200;
}

static void drop_remote(int sig)
{
	(void) sig;
	close( sv[1] );
}

/* write more than the socket and the buffer take; 0 - an error came back */
static int fill(void)
{
	static char big[1 << 20];

	return tty_bufblock( big, sizeof( big )) == OK;
}

static int by_chars(void)
{
	int i;

	for( i = 0; i < ( 1 << 20 ); i++ )
		if ( tty_bufc( 'x' ) < 0 )
			return 0;
	return 1;
}

static int c_hangup(void)
{
	later( 300, send_hangup );
	return !fill() && tty_gothup == HUP_OPERATOR;
}

static int c_hangup_chars(void)
{
	later( 300, send_hangup );
	return !by_chars() && tty_gothup == HUP_OPERATOR;
}

static int c_skip_hangup(void)
{
	later( 200, send_skip );
	later( 900, send_hangup );
	return !fill() && tty_gothup == HUP_OPERATOR && rxstatus == RX_SKIP;
}

static int c_flush_hangup(void)
{
	/* the data stays in the buffer: the socket is full */
	while( write( tty_fd, "0123456789", 10 ) > 0 );
	tty_bufc( 'x' );
	later( 300, send_hangup );
	return tty_bufflush( 60 ) < 0 && tty_gothup == HUP_OPERATOR;
}

static int c_limit(void)
{
	in_ms( 300, hup_limit );
	return !fill() && tty_gothup == HUP_SESLIMIT;
}

static int c_lost(void)
{
	signal( SIGPIPE, tty_sighup );
	in_ms( 300, drop_remote );
	return !fill() && tty_gothup == HUP_LINE;
}

static int c_stall(void)
{
	in_ms( 300, jump );
	return !fill() && tty_gothup == HUP_LINE;
}

static int c_flush_timeout(void)
{
	/* a timeout is not an error, the data stays */
	while( write( tty_fd, "0123456789", 10 ) > 0 );
	tty_bufc( 'x' );
	return tty_bufflush( 1 ) == 0 && tty_status == TTY_TIMEOUT && !tty_gothup;
}

/* the time of the flush ends exactly now: a timeout, not an error */
static int c_clock(void)
{
	while( write( tty_fd, "0123456789", 10 ) > 0 );
	tty_bufc( 'x' );
	step = 1;
	return tty_bufflush( 1 ) == 0 && tty_status == TTY_TIMEOUT && !tty_gothup;
}

/* each flush sends a part and its time is over: no byte is lost */
static int c_order(void)
{
	unsigned char buf[1000];
	size_t i, n;
	pid_t pid;
	int st;

	fflush( NULL );
	if (( pid = fork()) == 0 ) {
		size_t got = 0;
		ssize_t k;

		close( sv[0] );
		while( got < TOTAL && ( k = read( sv[1], buf, sizeof( buf ))) > 0 )
			for( i = 0; i < (size_t) k; i++, got++ )
				if ( buf[i] != pat( got ))
					_exit( 1 );
		_exit( got == TOTAL ? 0 : 2 );
	}
	close( sv[1] );
	part = 700;
	for( i = 0; i < TOTAL; i += sizeof( buf )) {
		for( n = 0; n < sizeof( buf ); n++ )
			buf[n] = pat( i + n );
		if ( tty_bufblock( buf, sizeof( buf )) != OK )
			return 0;
	}
	part = 0;
	if ( tty_bufflush( 5 ) < 0 )
		return 0;
	close( sv[0] );
	return waitpid( pid, &st, 0 ) == pid && WIFEXITED( st ) && !WEXITSTATUS( st );
}

/* 1 - good, 0 - bad, -1 - did not end */
static int run(int (*fn)(void), int limit)
{
	struct sockaddr_in sa;
	socklen_t len = sizeof( sa );
	pid_t pid;
	int st, i;

	fflush( NULL );
	if (( pid = fork()) == 0 ) {
		srv = socket( AF_INET, SOCK_DGRAM, 0 );
		memset( &sa, 0, sizeof( sa ));
		sa.sin_family = AF_INET;
		sa.sin_addr.s_addr = htonl( INADDR_LOOPBACK );
		if ( bind( srv, (struct sockaddr *) &sa, sizeof( sa )))
			_exit( 3 );
		getsockname( srv, (struct sockaddr *) &sa, &len );
		ssock = socket( AF_INET, SOCK_DGRAM, 0 );
		if ( connect( ssock, (struct sockaddr *) &sa, sizeof( sa )))
			_exit( 3 );
		len = sizeof( line );
		getsockname( ssock, (struct sockaddr *) &line, &len );
		xsend_cb = xsend;
		if ( socketpair( AF_UNIX, SOCK_STREAM, 0, sv ))
			_exit( 3 );
		fcntl( sv[0], F_SETFL, O_NONBLOCK );
		tty_fd = sv[0];
		is_ip = 1;
		tty_online = TRUE;
		_exit( fn() ? 0 : 1 );
	}
	for( i = 0; i < limit * 20; i++ ) {
		if ( waitpid( pid, &st, WNOHANG ) == pid )
			return WIFEXITED( st ) && WEXITSTATUS( st ) == 0;
		usleep( 50000 );
	}
	kill( pid, SIGKILL );
	waitpid( pid, &st, 0 );
	return -1;
}

int main(void)
{
	CHECK_INT( run( c_order, 20 ), 1 );
	CHECK_INT( run( c_flush_timeout, 4 ), 1 );
	CHECK_INT( run( c_clock, 4 ), 1 );
	CHECK_INT( run( c_hangup, 4 ), 1 );
	CHECK_INT( run( c_hangup_chars, 4 ), 1 );
	CHECK_INT( run( c_skip_hangup, 4 ), 1 );
	CHECK_INT( run( c_flush_hangup, 4 ), 1 );
	CHECK_INT( run( c_limit, 4 ), 1 );
	CHECK_INT( run( c_lost, 4 ), 1 );
	CHECK_INT( run( c_stall, 8 ), 1 );

	UNIT_DONE( "ttytx" );
}
