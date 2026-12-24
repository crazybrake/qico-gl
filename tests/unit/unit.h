/*
 * A small test frame for the unit tests of qico: no library, C99.
 * CHECK() counts a failure and goes on; the test program returns 1 when
 * a check failed.
 */
#ifndef QICO_UNIT_H
#define QICO_UNIT_H

#include <stdio.h>
#include <string.h>

static int unit_checks, unit_failures;

#define CHECK(cond) do { \
	unit_checks++; \
	if ( !( cond )) { \
		unit_failures++; \
		fprintf( stderr, "%s:%d: FAIL: %s\n", __FILE__, __LINE__, #cond ); \
	} \
} while ( 0 )

#define CHECK_INT(got, want) do { \
	long long g_ = (long long) ( got ), w_ = (long long) ( want ); \
	unit_checks++; \
	if ( g_ != w_ ) { \
		unit_failures++; \
		fprintf( stderr, "%s:%d: FAIL: %s is %lld, not %lld\n", \
			__FILE__, __LINE__, #got, g_, w_ ); \
	} \
} while ( 0 )

#define CHECK_STR(got, want) do { \
	const char *g_ = ( got ), *w_ = ( want ); \
	unit_checks++; \
	if ( !g_ || strcmp( g_, w_ )) { \
		unit_failures++; \
		fprintf( stderr, "%s:%d: FAIL: %s is \"%s\", not \"%s\"\n", \
			__FILE__, __LINE__, #got, g_ ? g_ : "(null)", w_ ); \
	} \
} while ( 0 )

#define UNIT_DONE(name) do { \
	printf( "%s: %d checks, %d failed\n", ( name ), unit_checks, unit_failures ); \
	return unit_failures ? 1 : 0; \
} while ( 0 )

#endif
