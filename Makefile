setup:
	./install.sh
	./init.sh

# Checks the scripts and the configuration, see scripts/check.sh
check:
	./scripts/check.sh

.PHONY: setup check
