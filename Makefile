# Skate's homepage. Each target uses the programs of the release that
# release.toml names (tools/programs.sh). They're built from the release's
# tag in a checkout of Skate, SKATE_REPO (~/Projects/skate), which takes
# some minutes the first time.
#
#   make serve    serves it at http://127.0.0.1:8900, rebuilding as a
#                 file is edited
#   make test     checks and tests it, and the code that it shows
#   make hooks    checks on commit, and tests on push
#
# `UNRELEASED=1 make test` is for a branch that prepares the homepage for
# the version that Skate's `main` carries.

.PHONY: serve test hooks

serve:
	bin="$$(tools/programs.sh)" && PATH="$$bin:$$PATH" skate serve --profile development skate.toml

test:
	tools/test.sh

hooks:
	git config core.hooksPath .githooks
	@echo "Git hooks enabled: skate check on commit, make test on push."
