
locals {
  common_tags = {
    Environment = "interview"
    ManagedBy   = "OpenTofu"
    Purpose     = "DevOps-Assessment"
  }
}

resource "azurerm_resource_group" "rg" {
  name     = "${var.prefix}-rg"
  location = var.location
  tags     = local.common_tags
}

output "name" { value = azurerm_resource_group.rg.name }
output "tags" { value = local.common_tags }
