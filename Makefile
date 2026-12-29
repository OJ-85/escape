# Every target is a thin wrapper, so local runs and continuous integration match.
# Add FEATURE=<name> to unit, scenario and golden to run one feature's tests.
.PHONY: setup lint import validate unit scenario golden golden-update test art run run-headless export-linux export-windows export-web format clean help

GODOT ?= .tools/godot/godot
export GODOT := $(abspath $(GODOT))

help: ## List the targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | expand -t 18

setup: ## Install the engine and tools, then import assets
	tools/setup.sh

lint import validate unit scenario golden: ## Run one stage of the checks
	tools/ci/run_all.sh $@

test: ## Run every check a pull request must pass
	tools/ci/run_all.sh

golden-update: ## Re-render golden screenshots and accept them as the new baseline
	GOLDEN_UPDATE=1 tools/ci/run_all.sh golden

art: ## Draw all generated art again. See docs/style/README.md
	tools/artgen/run.sh

format: ## Format all GDScript
	find game tools tests -name '*.gd' -not -path '*/.*' -print0 | xargs -0 .tools/venv/bin/gdformat

run: ## Play the game. Pass arguments with ARGS="--sandbox=player"
	$(GODOT) --path . -- $(ARGS)

run-headless: ## Boot the game without a display, then quit
	$(GODOT) --headless --path . -- --smoke-test $(ARGS)

export-linux: ## Build and start-test the Linux release
	tools/ci/export.sh linux

export-windows: ## Build the Windows release
	tools/ci/export.sh windows

export-web: ## Build the browser release
	tools/ci/export.sh web

clean: ## Delete build output and the import cache
	rm -rf build .godot
