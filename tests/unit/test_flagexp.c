/*
 * if-expressions of the config (flagexp.y, flaglex.l): the flags of the
 * remote node, the logical operators, and many expressions one after the
 * other, as a session checks them.
 */
#include "headers.h"
#include "unit.h"

static int expr(const char *s)
{
	slist_t e = { NULL, NULL };
	int rc;

	e.str = xstrdup( s );
	rc = flagexp( &e, 0 );
	xfree( e.str );
	return rc;
}

int main(void)
{
	ninfo_t node;
	int i;

	memset( &node, 0, sizeof( node ));
	rnode = &node;

	/* one flag */
	node.options = O_PWD;
	CHECK_INT( expr( "protected" ), 1 );
	CHECK_INT( expr( "listed" ), 0 );
	CHECK_INT( expr( "!protected" ), 0 );
	CHECK_INT( expr( "not listed" ), 1 );

	/* the operators give 0 or 1, not the option bits */
	node.options = O_PWD | O_LST;
	CHECK_INT( expr( "protected & listed" ), 1 );
	CHECK_INT( expr( "protected | listed" ), 1 );
	CHECK_INT( expr( "protected ^ listed" ), 0 );
	CHECK_INT( expr( "protected xor listed" ), 0 );
	node.options = O_PWD;
	CHECK_INT( expr( "protected ^ listed" ), 1 );
	CHECK_INT( expr( "(protected | listed) & !bad" ), 1 );

	/* the same expression many times: each parse starts clean */
	node.options = O_PWD;
	for ( i = 0; i < 5; i++ ) {
		CHECK_INT( expr( "protected" ), 1 );
		CHECK_INT( expr( "listed" ), 0 );
	}

	/* a bad expression is false, and the next one still works */
	CHECK_INT( expr( "protected &" ), 0 );
	CHECK_INT( expr( "protected" ), 1 );

	/* no remote node: the flags are false */
	rnode = NULL;
	CHECK_INT( expr( "protected" ), 0 );

	UNIT_DONE( "flagexp" );
}
