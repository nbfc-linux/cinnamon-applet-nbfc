datadir = /usr/share

appletdir = $(datadir)/cinnamon/applets/nbfc-linux@localhost

FILES = metadata.json applet.js README.md LICENSE

all:
	@echo 'Targets: install uninstall clean'

install:
	install -d $(DESTDIR)$(appletdir)
	install -m 644 $(FILES) $(DESTDIR)$(appletdir)/

uninstall:
	rm -f $(addprefix $(DESTDIR)$(appletdir)/,$(FILES))

clean:
	rm -rf __pycache__ tools/__pycache__

README.md: README.md.in
	./tools/update_readme.py README.md.in > README.md

.PHONY: all install uninstall clean