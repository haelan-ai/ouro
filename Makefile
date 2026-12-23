# SPDX-License-Identifier: MPL-2.0

# Run the greenhouse with `make greenhouse`. Run every check with `make check`.
export PATH := $(HOME)/.elan/bin:$(PATH)
export CARGO_TARGET_DIR := $(CURDIR)/target
export RUSTDOCFLAGS := -D warnings
OUT := $(CURDIR)/target/proofs
MODULES := Foundation/Identity Foundation/Definitions Foundation/Library Foundation/Schema Foundation/Rate Foundation/Counter Foundation/Systems \
           Foundation/Contracts Ring/Admission Ring/Disclosure Engine/Bootstrap Engine/Transitions Engine/Ownership Engine/Release \
           Engine/Lifecycle Engine/Mutation Engine/Recovery Engine/Publication Engine/Admission Engine/Live Ring/Enforcement Ring/Independence Client/Query Ring/Observation Ring/Authority Ring/Inventory Ring/Projection Client/Watch Client/Submission Client/Connection Client/Review Engine/Upgrade \
           Cases/Systems Cases/Engine Cases/Library Cases/Schema Cases/Rate Cases/Counter Cases/Ownership Cases/Release Cases/Lifecycle Cases/Authority Cases/Mutation Cases/Projection Cases/Recovery Cases/Intake Cases/Live Cases/Enforcement Cases/Query Cases/Watch Cases/Conditions Cases/Submission Cases/Connection Cases/Inventory Cases/Reservation Cases/Review Cases/Publication Cases/Upgrade
NAMES := $(subst /,.,$(MODULES))
CARGO := cargo --offline --locked

.PHONY: check fmt format lint test docs greenhouse proofs compare
check: format lint test docs compare greenhouse
fmt:
	cargo fmt --all
format:
	cargo fmt --all --check
lint:
	@set -eu; \
	    packages=$$($(CARGO) tree --prefix depth --all-features --target all --edges normal,build,dev); \
	    if printf '%s\n' "$$packages" | grep -q '^1'; then \
	        echo "Ouro must build with std alone." >&2; printf '%s\n' "$$packages" >&2; exit 1; \
	    fi
	$(CARGO) clippy --all-targets -- -D warnings
test:
	$(CARGO) test
docs:
	$(CARGO) doc --no-deps
greenhouse:
	$(CARGO) build --example greenhouse
	@set -eu; image="target/debug/examples/greenhouse"; \
	    expected=$$(shasum -a 256 "$$image" | cut -d ' ' -f 1); \
	    "$$image" "$$expected"

proofs:
	@set -eu; cd proofs; export LEAN_PATH="$(OUT)"; \
	    for module in $(MODULES); do \
	        mkdir -p "$(OUT)/$$(dirname "$$module")"; \
	        lean -DwarningAsError=true -o "$(OUT)/$$module.olean" "$$module.lean"; \
	    done; \
	    "$$(elan which leanchecker)" --verbose $(NAMES); \
	    lean --run check/Audit.lean $(NAMES) > "$(OUT)/axioms.tsv"; \
	    lean --run Cases/Systems.lean > "$(OUT)/systems.lean.tsv"; \
	    lean --run Cases/Engine.lean > "$(OUT)/engine.lean.tsv"; \
	    lean --run Cases/Schema.lean > "$(OUT)/schema.lean.tsv"; \
	    lean --run Cases/Library.lean > "$(OUT)/library.lean.tsv"; \
	    lean --run Cases/Rate.lean > "$(OUT)/rate.lean.tsv"; \
	    lean --run Cases/Counter.lean > "$(OUT)/counter.lean.tsv"; \
	    lean --run Cases/Authority.lean > "$(OUT)/authority.lean.tsv"; \
	    lean --run Cases/Projection.lean > "$(OUT)/projection.lean.tsv"; \
	    lean --run Cases/Recovery.lean > "$(OUT)/recovery.lean.tsv"; \
	    lean --run Cases/Live.lean > "$(OUT)/live.lean.tsv"; \
	    lean --run Cases/Enforcement.lean > "$(OUT)/enforcement.lean.tsv"; \
	    lean --run Cases/Query.lean > "$(OUT)/query.lean.tsv"; \
	    lean --run Cases/Watch.lean > "$(OUT)/watch.lean.tsv"; \
	    lean --run Cases/Conditions.lean > "$(OUT)/conditions.lean.tsv"; \
	    lean --run Cases/Submission.lean > "$(OUT)/submission.lean.tsv"; \
	    lean --run Cases/Reservation.lean > "$(OUT)/reservation.lean.tsv"; \
	    lean --run Cases/Review.lean > "$(OUT)/review.lean.tsv"; \
	    lean --run Cases/Publication.lean > "$(OUT)/publication.lean.tsv"; \
	    lean --run Cases/Upgrade.lean > "$(OUT)/upgrade.lean.tsv"; \
	    lean --run Cases/Inventory.lean > "$(OUT)/inventory.lean.tsv"; \
	    lean --run Cases/Connection.lean > "$(OUT)/connection.lean.tsv"; \
	    lean --run Cases/Intake.lean > "$(OUT)/intake.lean.tsv"; \
	    lean --run Cases/Mutation.lean > "$(OUT)/mutation.lean.tsv"; \
	    lean --run Cases/Ownership.lean > "$(OUT)/ownership.lean.tsv"; \
	    lean --run Cases/Release.lean > "$(OUT)/release.lean.tsv"; \
	    lean --run Cases/Lifecycle.lean > "$(OUT)/lifecycle.lean.tsv"

compare: proofs
	@set -eu; for model in library schema rate counter systems engine ownership release lifecycle authority mutation projection recovery intake live enforcement query watch conditions submission connection inventory reservation review publication upgrade; do \
	    $(CARGO) run --quiet --example compare -- "$$model" > "$(OUT)/$$model.rust.tsv"; \
	    diff -u "$(OUT)/$$model.lean.tsv" "$(OUT)/$$model.rust.tsv"; \
	    echo "Rust and Lean agree on $$(($$(wc -l < "$(OUT)/$$model.rust.tsv") - 1)) cases ($$model)"; \
	done
