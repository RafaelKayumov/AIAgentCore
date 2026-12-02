# ai-agent-core Makefile

.PHONY: help compile install-global list inject-to-project update validate clean

COMPILE := python3 scripts/compile.py
INSTALL := ./scripts/install.sh

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

compile: ## Compile Source/ -> Distributable/
	$(COMPILE)

install-global: ## Compile + install enabled global harnesses (HARNESSES=id1,id2 to restrict)
	$(INSTALL) --global $(if $(HARNESSES),--only $(HARNESSES))

list: ## Print the harness matrix
	$(INSTALL) --list

inject-to-project: ## Inject into a project: make inject-to-project PROJECT=/path [MEMORY_BANK=transient]
	@test -n "$(PROJECT)" || { echo "Usage: make inject-to-project PROJECT=/path/to/project [MEMORY_BANK=committed|transient|none]"; exit 1; }
	$(INSTALL) --project "$(PROJECT)" --memory-bank $(if $(MEMORY_BANK),$(MEMORY_BANK),transient)

update: ## git pull --rebase + recompile + refresh global harnesses
	$(INSTALL) --update

validate: ## Compile + schema/dedup/header checks + drift check
	python3 -m py_compile scripts/compile.py scripts/validate.py scripts/harnesses.py
	$(COMPILE)
	python3 scripts/validate.py
	@git diff --exit-code -- Distributable/ >/dev/null 2>&1 \
		&& echo "validate: Distributable/ is in sync" \
		|| { echo "DRIFT: Distributable/ differs from generated output; run make compile"; exit 1; }

clean: ## Delete the generated Distributable/
	rm -rf Distributable
