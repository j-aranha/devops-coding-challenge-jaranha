# Azure Container Registry Module
#
# Implement a container registry that:
# - Follows Azure naming conventions and constraints
# - Integrates with AKS using managed identity authentication
# - Uses an appropriate service tier for development workloads
# - Provides outputs needed by other modules
#
# The AKS module expects to receive registry information for RBAC configuration.

resource "azurerm_container_registry" "acr" {
  name                = "${var.prefix}-acr-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name

  sku                 = "Basic"
  admin_enabled       = false # Security best practice: Use Managed Identity instead
  tags                = var.tags }

output "name"         { value = "azurerm_container_registry.acr.name" }
output "id"           { value = "azurerm_container_registry.acr.id" }
output "login_server" { value = "azurerm_container_registry.acr.login_server" }
