# ai-agent-core Makefile

.PHONY: help compile install-global list inject-to-project update validate clean

COMPILE := python3 scripts/compile.py
INSTALL := ./scripts/install.sh

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

compile: ## Compile all harnesses Source/ -> Distributable/
	$(COMPILE) --all

install-global: ## Compile + install enabled global harnesses (HARNESSES=id1,id2 to restrict)
	$(INSTALL) --global $(if $(HARNESSES),--only $(HARNESSES))

list: ## Print the harness matrix
	$(INSTALL) --list

inject-to-project: ## Inject into a project: make inject-to-project PROJECT=/path [MEMORY_BANK=transient]
	@test -n "$(PROJECT)" || { echo "Usage: make inject-to-project PROJECT=/path/to/project [MEMORY_BANK=committed|transient|none]"; exit 1; }
	$(INSTALL) --project "$(PROJECT)" --memory-bank $(if $(MEMORY_BANK),$(MEMORY_BANK),transient)

update: ## git pull --rebase + recompile + refresh global harnesses
	$(INSTALL) --update

validate: ## Compile all harnesses to a temp dir + schema/dedup/header checks
	python3 -m py_compile scripts/agents.py scripts/compile.py scripts/validate.py scripts/harnesses.py
	@tmp=$$(mktemp -d); \
	python3 scripts/compile.py --all --out "$$tmp" && \
	python3 scripts/validate.py --dist "$$tmp" --require-all; \
	rc=$$?; rm -rf "$$tmp"; exit $$rc

clean: ## Delete the local generated Distributable/
	rm -rf Distributable
