# ============================================
# VALIDATION
# ============================================

.PHONY: check-env
check-env: ## Check .env
	@if [ ! -f .env ]; then \
		echo ""; \
		echo "ERROR: .env file not found."; \
		echo "  Run 'make' to create it, or copy the example and fill it in:"; \
		echo "    cp .env.example .env"; \
		echo ""; \
		exit 1; \
	fi
	@if [ -z "$(GIT_USER)" ]; then \
		echo "ERROR: GIT_USER is not set in .env"; exit 1; \
	fi
	@if [ "$(PROFILE)" != "main" ] && [ "$(PROFILE)" != "work" ]; then \
		echo "ERROR: PROFILE must be 'main' or 'work' in .env (got: '$(PROFILE)')"; exit 1; \
	fi
	@echo "Config: profile=$(PROFILE) git_user=$(GIT_USER)"

.PHONY: print-variables
print-variables: ## Show resolved .env values
	@echo "=== .env ==="
	@echo "  PROFILE:              $(PROFILE)"
	@echo "  GIT_USER:             $(GIT_USER)"
	@echo "  DEV_SETUP_REPO:       $(if $(DEV_SETUP_REPO),$(DEV_SETUP_REPO),(not set - skipped))"
	@echo "  OBSIDIAN_NOTES_REPO:  $(if $(OBSIDIAN_NOTES_REPO),$(OBSIDIAN_NOTES_REPO),(not set - skipped))"
	@echo "  GIT_SSH_KEY:          $(if $(GIT_SSH_KEY),$(GIT_SSH_KEY),(not set - default SSH identity))"
	@echo "  GIT_SSH_AGENT:        $(if $(GIT_SSH_AGENT),$(GIT_SSH_AGENT),(not set))"
	@echo "=== System ==="
	@echo "  OS:     $(UNAME_S)"
	@echo "  SHELL:  $(SHELL)"
	@echo ""
