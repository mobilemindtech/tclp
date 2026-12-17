# tclp - The Tcl Package Manager
#
#   make check-deps      check required packages and commands
#   make test            run the test suite (TESTS=make.test to run one file)
#   make install         install into $(DESTDIR)$(BINDIR)/tclp
#   make uninstall       remove the installed script
#
# Variables:
#   TCLSH    tcl shell used to run the tests (default: tclsh)
#   PREFIX   installation prefix (default: /usr)
#   BINDIR   folder of the script (default: $(PREFIX)/bin)
#   DESTDIR  staging root for packaging (default: empty)

TCLSH   ?= tclsh
PREFIX  ?= /usr
BINDIR  ?= $(PREFIX)/bin
DESTDIR ?=
TESTS   ?= *.test

VERSION := $(shell sed -n 's/^ *variable version \([0-9.]*\)$$/\1/p' tclp)
TARGET  := $(DESTDIR)$(BINDIR)/tclp

.PHONY: all help install uninstall test check-deps version

all: help

help:
	@echo "tclp $(VERSION)"
	@echo ""
	@echo "Targets:"
	@echo "  check-deps   check that the required packages and commands are available"
	@echo "  test         run the test suite"
	@echo "  install      install into $(TARGET)"
	@echo "  uninstall    remove $(TARGET)"
	@echo "  version      print the version"
	@echo ""
	@echo "Variables:"
	@echo "  TCLSH=$(TCLSH)"
	@echo "  PREFIX=$(PREFIX)"
	@echo "  BINDIR=$(BINDIR)"
	@echo "  DESTDIR=$(DESTDIR)"
	@echo "  TESTS=$(TESTS)"

version:
	@echo $(VERSION)

check-deps:
	@printf '%s\n' \
	  'set missing {}' \
	  'if {[catch {package require yaml} v]} { lappend missing "yaml (tcllib)" } else { puts "ok      yaml $$v" }' \
	  'if {[auto_execok git] eq ""} { lappend missing git } else { puts "ok      git" }' \
	  'if {[auto_execok make] eq ""} { puts "absent  make (optional)" } else { puts "ok      make" }' \
	  'if {[llength $$missing]} { puts stderr "missing: [join $$missing {, }]"; exit 1 }' \
	  | $(TCLSH)

test:
	$(TCLSH) tests/all.tcl -file "$(TESTS)"

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 tclp "$(TARGET)"
	@echo "tclp $(VERSION) installed in $(TARGET)"

uninstall:
	rm -f "$(TARGET)"
