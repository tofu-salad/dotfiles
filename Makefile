SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c
.DEFAULT_GOAL := help

HOSTS := laptop desktop vm

DOTS := $(CURDIR)/dots
HOME_DOTFILES := .bashrc .bash_profile .tmux.conf
CONFIG_DIRS := $(notdir $(patsubst %/,%,$(wildcard $(DOTS)/*/)))

.PHONY: help home stow/home stow/config format update/all update/stable update/unstable \
        $(HOSTS) $(addprefix hw/,$(HOSTS)) $(addprefix new/,$(HOSTS))

help: ## Show this help
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_/-]+:.*## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*## "}; {printf "  make %-22s %s\n", $$1, $$2}'
	@printf "  make %-22s %s\n" "<host>" "Rebuild system ($(HOSTS))"
	@printf "  make %-22s %s\n" "hw/<host>" "Regenerate hardware-configuration.nix"
	@printf "  make %-22s %s\n" "new/<host>" "Fresh install: hw/<host> then rebuild"

stow/home: ## Symlink ~/.bashrc, ~/.bash_profile and ~/.tmux.conf
	@set -e; for f in $(HOME_DOTFILES); do \
		target="$(HOME)/$$f"; \
		if [ -e "$$target" ] && [ ! -L "$$target" ]; then \
			echo "refusing to overwrite $$target (move it first)"; exit 1; \
		fi; \
		ln -sfn "$(DOTS)/$$f" "$$target"; \
		echo "linked $$target"; \
	done

stow/config: ## Symlink XDG config dirs into ~/.config
	@mkdir -p $(HOME)/.config
	@set -e; for d in $(CONFIG_DIRS); do \
		target="$(HOME)/.config/$$d"; \
		if [ -e "$$target" ] && [ ! -L "$$target" ]; then \
			echo "refusing to overwrite $$target (move it first)"; exit 1; \
		fi; \
		ln -sfn "$(DOTS)/$$d" "$$target"; \
		echo "linked $$target"; \
	done

format: ## Format nix files
	find . -name '*.nix' -not -path './.git/*' -exec nix fmt {} +

home: ## Build home-manager setup (tofu)
	home-manager switch --flake .#tofu

# Regular rebuild
$(HOSTS): %:
	sudo nixos-rebuild switch --flake .#$*

# Regenerate hardware config (run on the target machine).
# Writes to a temp file first so a failed generate can't leave an empty file.
$(addprefix hw/,$(HOSTS)): hw/%:
	@set -e; tmp=$$(mktemp); trap 'rm -f $$tmp' EXIT; \
	sudo nixos-generate-config --show-hardware-config > $$tmp; \
	cat $$tmp > nix/hosts/$*/hardware-configuration.nix
	nix fmt nix/hosts/$*/hardware-configuration.nix

# Fresh install on a new machine
$(addprefix new/,$(HOSTS)): new/%: hw/%
	$(MAKE) $*

update/all: ## Update all inputs
	nix flake update

update/stable: ## Update nixpkgs
	nix flake update nixpkgs

update/unstable: ## Update nixpkgs-unstable
	nix flake update nixpkgs-unstable
