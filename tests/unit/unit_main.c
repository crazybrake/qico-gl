/*
 * The symbols of main.c that the other objects of qico use: the tests
 * link all objects but main.o, and get these instead.
 */
#include "headers.h"

char progname[] = "qico-unit";

void stopit(int rc)
{
	fprintf( stderr, "stopit(%d) called in a unit test\n", rc );
	exit( 2 );
}

RETSIGTYPE sigerr(int sig)
{
	fprintf( stderr, "signal %d in a unit test\n", sig );
	exit( 2 );
}
