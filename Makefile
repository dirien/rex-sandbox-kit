# rex-sandbox-kit: build, validate, publish and try the Rex mixin.
# `sbx` and `docker` run on your HOST.

REGISTRY ?= ghcr.io/dirien
KIT      ?= ./kit
VERSION  ?= $(shell git describe --tags --abbrev=0 2>/dev/null || echo v0.1.0)
AGENT    ?= shell
WORKDIR  ?= .
NAME     ?= rex-$(notdir $(abspath $(WORKDIR)))

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show this help
	@grep -hE '^[a-zA-Z0-9_.-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

.PHONY: validate
validate: ## Validate the kit in sbx's kit builder (needs the sbx daemon)
	sbx kit validate $(KIT)

.PHONY: build-kit
build-kit: ## Build the mixin with buildx (the sandbox-kit frontend validates it; no push)
	docker buildx build $(KIT) -f $(KIT)/rex.yaml --platform linux/amd64,linux/arm64 --output type=cacheonly

.PHONY: inspect
inspect: ## Show the kit's details
	sbx kit inspect $(KIT) --json

.PHONY: publish-kit
publish-kit: ## Push the kit to $(REGISTRY) as :$(VERSION) and :latest (needs docker login)
	REGISTRY=$(REGISTRY) TAG=$(VERSION) ./scripts/push-kit.sh
	REGISTRY=$(REGISTRY) TAG=latest    ./scripts/push-kit.sh

.PHONY: run-kit
run-kit: ## Create a sandbox for WORKDIR from the local kit and register it in Rex
	sbx create --name $(NAME) --kit $(KIT) $(AGENT) $(WORKDIR)
	rex hosts add $(NAME) ssh://$(NAME).sbx || rex hosts edit $(NAME) --endpoint ssh://$(NAME).sbx
	rex -S $(NAME) new

.PHONY: clean
clean: ## Remove the test sandbox and its Rex host
	-rex hosts remove $(NAME)
	-sbx rm $(NAME)
