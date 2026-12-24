/* the stdin_gone() check of qcc (glasslike/qico#16) with events POLLIN and
 * with POLLIN|POLLHUP, for: a pipe at EOF, a pty whose master is closed
 * (hangup), and a live pty with no input (must not be "gone") */
#define _XOPEN_SOURCE 600
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <poll.h>
#include <unistd.h>
#include <sys/wait.h>

static int gone(int fd, short ev, short *rev)
{
	struct pollfd pfd;
	pfd.fd = fd; pfd.events = ev; pfd.revents = 0;
	if (poll(&pfd, 1, 0) < 0) return 0;
	*rev = pfd.revents;
	return (pfd.revents & (POLLHUP | POLLERR)) != 0;
}

static void show(const char *c, int fd)
{
	short r1 = 0, r2 = 0;
	int a = gone(fd, POLLIN, &r1), b = gone(fd, POLLIN | POLLHUP, &r2);
	printf("%-22s POLLIN: gone=%d revents=0x%03x   POLLIN|POLLHUP: gone=%d revents=0x%03x\n",
	    c, a, (unsigned)r1, b, (unsigned)r2);
}

static int pty_slave(int *m)
{
	char *n; int s;
	if ((*m = posix_openpt(O_RDWR | O_NOCTTY)) < 0 || grantpt(*m) || unlockpt(*m) ||
	    !(n = ptsname(*m)) || (s = open(n, O_RDWR | O_NOCTTY)) < 0) { perror("pty"); exit(2); }
	return s;
}

int main(void)
{
	int p[2], m, s;
	if (pipe(p)) return 2;
	close(p[1]);
	show("pipe, writer closed", p[0]);
	s = pty_slave(&m);
	show("pty, live, no input", s);
	close(m);
	show("pty, master closed", s);
	return 0;
}
