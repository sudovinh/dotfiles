# ============================================
# LINT + TEST
# ============================================

.PHONY: lint
lint:
	@echo "--- Makefile syntax check ---"
	@$(MAKE) -n all > /dev/null 2>&1 && echo "  Syntax: OK" || (echo "  Syntax: FAIL" && exit 1)
	@echo "--- checkmake analysis (advisory) ---"
	@if command -v checkmake > /dev/null 2>&1; then \
		checkmake Makefile || true; \
	else \
		echo "  checkmake not installed, skipping (brew install checkmake)"; \
	fi
	@echo "Lint passed."

.PHONY: test
test: ## Run the test suite (tests/run.sh; pass T=<filter> to run some)
	@tests/run.sh $(T)
