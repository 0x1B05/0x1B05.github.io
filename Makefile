.SUFFIXES:
.DELETE_ON_ERROR:

SITE_DIR := _site
SITE_ASSET_DIR := $(SITE_DIR)/assets
DEPS_DIR := .deps
PAGEFIND_BIN := ./node_modules/.bin/pagefind
PAGEFIND_FLAGS := --site $(SITE_DIR) --output-path $(DEPS_DIR)/pagefind --force-language en
PAGEFIND_DIR := $(SITE_DIR)/pagefind
TYPST_HTML_FLAGS := --root .. --features html --format html
PORT ?= 8000

# Only index.typ files outside private directories are pages.
TYP_FILES := $(shell find content -type f -name 'index.typ' -not -path '*/_*' | LC_ALL=C sort)
HTML_FILES := $(patsubst content/%.typ,$(SITE_DIR)/%.html,$(TYP_FILES))
DEP_FILES := $(patsubst content/%.typ,$(DEPS_DIR)/%.d,$(TYP_FILES))
ASSET_FILES := $(shell find assets -type f | LC_ALL=C sort)
ASSET_OUTPUTS := $(addprefix $(SITE_DIR)/,$(ASSET_FILES))

BUILT_FILES := $(shell find $(SITE_DIR) $(DEPS_DIR) -path $(SITE_DIR)/pagefind -prune -o -type f -print 2>/dev/null)
STALE_ASSETS := $(filter-out $(ASSET_OUTPUTS),$(filter $(SITE_ASSET_DIR)/%,$(BUILT_FILES)))
BUILT_PAGES := $(filter %/index.html %/index.d,$(filter-out $(SITE_ASSET_DIR)/%,$(BUILT_FILES)))
STALE_PAGES := $(filter-out $(HTML_FILES) $(DEP_FILES),$(BUILT_PAGES))

# The main target 'html' builds pages, copies assets, and indexes the site for search.
html: search-index

# Explicit target for GitHub Pages style deployments
pages:
	@$(MAKE) clean
	@$(MAKE) html
	@touch $(SITE_DIR)/.nojekyll
	@printf '%s\n' "$(SITE_DIR)"

github-pages: pages

preview:
	@python3 scripts/preview.py --port $(PORT)

# Let live preview reload the rendered pages before running Pagefind.
render: $(DEPS_DIR)/pages.stamp

# --deps records every file the compilation reads (imports, images, …) as a
# Make rule, giving exact per-page rebuild triggers.
$(SITE_DIR)/%.html: content/%.typ
	@mkdir -p $(@D) $(DEPS_DIR)/$(*D)
	typst compile $(TYPST_HTML_FLAGS) --deps $(DEPS_DIR)/$*.d --deps-format make $< $@

EXISTING_DEPS := $(wildcard $(DEP_FILES))
-include $(EXISTING_DEPS)

# Recompile pages with missing depfiles or absolute targets from older previews.
DEP_RULES := $(if $(EXISTING_DEPS),$(shell cat $(EXISTING_DEPS)))
TRACKED_PAGES := $(patsubst %:,%,$(filter %:,$(DEP_RULES)))
$(filter-out $(TRACKED_PAGES),$(HTML_FILES)): FORCE

# Give old inputs empty rules so Typst can recheck a removed or renamed import.
$(sort $(filter-out %:,$(DEP_RULES))):

assets: $(ASSET_OUTPUTS)

# Clear old paths before creating new ones, including file ↔ directory moves.
ifneq ($(STALE_ASSETS),)
assets $(filter-out $(BUILT_FILES),$(ASSET_OUTPUTS)): prune-assets
prune-assets:
	rm -f $(STALE_ASSETS)
	@find $(SITE_ASSET_DIR) -depth -type d -empty -delete
endif

$(SITE_ASSET_DIR)/%: assets/%
	@mkdir -p $(@D)
	@cp $< $@

# A deleted page is no longer a prerequisite. Record the deletion so even a
# failed Pagefind run will be retried after the old files have been removed.
$(DEPS_DIR)/pages.stamp: $(if $(STALE_PAGES),FORCE) | $(HTML_FILES) assets
	@mkdir -p $(@D)
	@touch $@
ifneq ($(STALE_PAGES),)
	rm -f $(STALE_PAGES)
	@rmdir -p --ignore-fail-on-non-empty $(sort $(dir $(STALE_PAGES)))
endif

search-index: $(PAGEFIND_DIR)/pagefind-entry.json

ifeq ($(wildcard $(PAGEFIND_DIR)/pagefind.js),)
$(PAGEFIND_DIR)/pagefind-entry.json: FORCE
endif

$(PAGEFIND_DIR)/pagefind-entry.json: $(HTML_FILES) $(DEPS_DIR)/pages.stamp package-lock.json

# Preview indexes already rendered files in the background. Date the bundle
# from the start of the scan so later saves still invalidate it on restart.
$(PAGEFIND_DIR)/pagefind-entry.json preview-index:
	@test -x $(PAGEFIND_BIN) || (printf '%s\n' "Missing $(PAGEFIND_BIN). Run npm install to set up Pagefind." >&2; exit 1)
	@rm -rf $(DEPS_DIR)/pagefind
	@touch $(DEPS_DIR)/pagefind.started
	@$(PAGEFIND_BIN) $(PAGEFIND_FLAGS)
	@touch -r $(DEPS_DIR)/pagefind.started $(DEPS_DIR)/pagefind/pagefind-entry.json
	@rm -rf $(PAGEFIND_DIR)
	@mv $(DEPS_DIR)/pagefind $(PAGEFIND_DIR)

clean:
	rm -rf $(SITE_DIR) $(DEPS_DIR)

.PHONY: html clean assets prune-assets pages github-pages preview render search-index preview-index FORCE
