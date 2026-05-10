.DEFAULT_GOAL := help

# Variables
CONTAINER_RUNTIME := $(shell command -v docker 2>/dev/null || command -v podman 2>/dev/null)
CONTAINER_CMD := $(if $(CONTAINER_RUNTIME),$(notdir $(CONTAINER_RUNTIME)),)

APP_NAME := starter-app
APP_DIR := app
IAC_DIR := iac/terraform
K8S_CHART := k8s/starter-app

HADOLINT_IMAGE := docker.io/hadolint/hadolint:latest
TRIVY_IMAGE := docker.io/aquasec/trivy:latest
TFSEC_IMAGE := docker.io/aquasec/tfsec:latest

ifeq ($(CONTAINER_CMD),)
$(error Neither docker nor podman found. Please install one of them.)
endif

# Phony targets
.PHONY: help check-deps check-container
.PHONY: scan-all scan-dockerfile scan-image scan-terraform scan-k8s
.PHONY: build run stop clean test-local
.PHONY: tf-init tf-validate tf-plan tf-fmt
.PHONY: helm-lint helm-template

help: ## Show this help message
	@echo "DevOps Assessment - Available Commands"
	@echo ""
	@echo "Container Runtime: $(CONTAINER_CMD)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'
	@echo ""

check-deps: ## Check if required dependencies are installed
	@echo "Checking dependencies..."
	@command -v $(CONTAINER_CMD) >/dev/null 2>&1 || { echo "Error: $(CONTAINER_CMD) is required but not installed"; exit 1; }
	@echo "  ✓ Container runtime: $(CONTAINER_CMD)"
	@command -v tofu >/dev/null 2>&1 && echo "  ✓ OpenTofu: installed" || echo "  ⚠ OpenTofu: not installed (required for IaC operations)"
	@command -v helm >/dev/null 2>&1 && echo "  ✓ Helm: installed" || echo "  ⚠ Helm: not installed (required for K8s operations)"
	@command -v curl >/dev/null 2>&1 && echo "  ✓ curl: installed" || echo "  ⚠ curl: not installed (required for testing)"
	@echo ""

check-container: check-deps ## Show container runtime version
	@echo "Container Runtime: $(CONTAINER_CMD)"
	@echo "Version:"
	@$(CONTAINER_CMD) --version

scan-all: scan-dockerfile scan-terraform scan-k8s ## Run all security scans
	@echo ""
	@echo "=========================================="
	@echo "All security scans completed!"
	@echo "=========================================="
	@echo ""
	@echo "Next steps:"
	@echo "  1. Review findings above"
	@echo "  2. Fix identified issues"
	@echo "  3. Run 'make scan-all' again to verify"
	@echo "  4. Build and test: make build && make run"
	@echo ""

scan-dockerfile: ## Scan Dockerfile with hadolint
	@echo "=========================================="
	@echo "Scanning Dockerfile with Hadolint..."
	@echo "=========================================="
	@cat $(APP_DIR)/Dockerfile | $(CONTAINER_CMD) run --rm -i $(HADOLINT_IMAGE) || true
	@echo ""

scan-image: build ## Scan container image with trivy
	@echo "=========================================="
	@echo "Scanning container image with Trivy..."
	@echo "=========================================="
	@$(CONTAINER_CMD) run --rm -v /var/run/docker.sock:/var/run/docker.sock \
		$(TRIVY_IMAGE) image --severity HIGH,CRITICAL $(APP_NAME):latest || true
	@echo ""

scan-terraform: ## Scan Terraform/OpenTofu with tfsec
	@echo "=========================================="
	@echo "Scanning Terraform with tfsec..."
	@echo "=========================================="
	@$(CONTAINER_CMD) run --rm -v $(PWD)/$(IAC_DIR):/src $(TFSEC_IMAGE) /src || true
	@echo ""

scan-k8s: ## Scan Kubernetes manifests with trivy
	@echo "=========================================="
	@echo "Scanning Kubernetes manifests with Trivy..."
	@echo "=========================================="
	@$(CONTAINER_CMD) run --rm -v $(PWD)/$(K8S_CHART):/src $(TRIVY_IMAGE) \
		config --severity HIGH,CRITICAL /src || true
	@echo ""

build: ## Build container image
	@echo "Building container image with $(CONTAINER_CMD)..."
	@cd $(APP_DIR) && $(CONTAINER_CMD) build -t $(APP_NAME):latest .
	@echo "Build complete!"

run: ## Run container locally
	@echo "Running container with $(CONTAINER_CMD)..."
	@$(CONTAINER_CMD) run -d -p 8080:80 \
		-e APP_ENVIRONMENT=local \
		-e APP_VERSION=dev \
		-e CLUSTER_NAME=local \
		-e NAMESPACE=default \
		--name $(APP_NAME) \
		$(APP_NAME):latest
	@echo ""
	@echo "Application running at http://localhost:8080"
	@echo "View logs: $(CONTAINER_CMD) logs $(APP_NAME)"
	@echo "Stop: make stop"

stop: ## Stop running container
	@echo "Stopping container..."
	@$(CONTAINER_CMD) stop $(APP_NAME) 2>/dev/null || true
	@$(CONTAINER_CMD) rm $(APP_NAME) 2>/dev/null || true
	@echo "Container stopped and removed"

clean: stop ## Remove built images
	@echo "Removing images..."
	@$(CONTAINER_CMD) rmi $(APP_NAME):latest 2>/dev/null || true
	@echo "Cleanup complete"

tf-init: ## Initialize OpenTofu/Terraform
	@echo "Initializing Terraform..."
	@cd $(IAC_DIR) && tofu init

tf-validate: tf-init ## Validate OpenTofu/Terraform
	@echo "Validating Terraform..."
	@cd $(IAC_DIR) && tofu validate

tf-plan: tf-init ## Plan OpenTofu/Terraform changes
	@echo "Planning Terraform changes..."
	@cd $(IAC_DIR) && tofu plan

tf-fmt: ## Format OpenTofu/Terraform files
	@echo "Formatting Terraform files..."
	@cd $(IAC_DIR) && tofu fmt -recursive

helm-lint: ## Lint Helm chart
	@echo "Linting Helm chart..."
	@command -v helm >/dev/null 2>&1 || (echo "ERROR: helm not installed (brew install helm)" && exit 1)
	@helm lint $(K8S_CHART)

helm-template: ## Template Helm chart
	@echo "Templating Helm chart..."
	@command -v helm >/dev/null 2>&1 || (echo "ERROR: helm not installed (brew install helm)" && exit 1)
	@helm template starter-app $(K8S_CHART)

test-local: build ## Test application locally
	@echo "Testing application locally..."
	@$(MAKE) run
	@echo "Waiting for application to start..."
	@sleep 3
	@echo "Testing HTTP endpoint..."
	@curl -f http://localhost:8080 || (echo "Application test failed!" && $(MAKE) stop && exit 1)
	@echo ""
	@echo "Application test passed!"
	@$(MAKE) stop
