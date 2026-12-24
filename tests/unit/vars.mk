# Read by run.sh together with src/Makefile of a built tree: prints the
# compiler, the flags and the objects of qico, one per line.
unit-vars:
	@echo "$(CC)"
	@echo "$(DEFS) $(DEFAULT_INCLUDES) $(INCLUDES) $(AM_CPPFLAGS) $(CPPFLAGS)"
	@echo "$(CFLAGS)"
	@echo "$(LDFLAGS)"
	@echo "$(am_qico_OBJECTS) $(qico_LDADD)"
	@echo "$(LIBS)"
