
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "${var.prefix}-aks"
  location            = var.location
  resource_group_name = var.resource_group_name

  dns_prefix = "${var.prefix}-dns"

  identity { type = "SystemAssigned" }

#"To make the infrastructure elastic, I would enable the cluster autoscaler directly in the default_node_pool block.
#Instead of a fixed node_count, I'll set enable_auto_scaling to true and define a min_count and max_count. This ensures that Azure 
#automatically provisions new nodes when the pods' resource requests exceed the current capacity, and removes them when traffic is low to optimize costs."

  default_node_pool {
    name       = "system" 
    node_count = 1                  #in production, don't fix a node_count - we can use availability zones and autoscaling
    vm_size    = "Standard_DS2_v2"
  }

  */default_node_pool {
    name                = "system"
    vm_size             = "Standard_DS2_v2"
    
    # Habilitando o Autoscaling (MUITO pedido em entrevistas)
    enable_auto_scaling = true
    min_count           = 1
    max_count           = 3
    
    # Organização por Zonas de Disponibilidade (Resiliência)
    zones               = [1, 2, 3]
  }/*

  role_based_access_control_enabled = true

  image_cleaner_enabled        = true
  image_cleaner_interval_hours = 48

  tags = var.tags
}

*/ This block is critical because, by default, an AKS cluster does not have permission to pull private images from an Azure Container Registry (ACR).
Using the Kubelet Identity of the cluster and assigning it the 'AcrPull' role over the ACR resource. This follows the Principle of Least Privilege, 
allowing the nodes to pull images securely using a Managed Identity instead of using admin passwords or static service principals." */

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}

output "name" { value = azurerm_kubernetes_cluster.aks.name }

/* private_cluster_enabled = true: This would hide the API server entirely from the internet, making it accessible only via a 
VPN or a Jumpbox within the VNET.

api_server_authorized_ip_ranges: This is a list of specific CIDR blocks (IPs) allowed to talk to the API. If this block is 
missing (like it is in your code), Azure allows 0.0.0.0/0 (everyone) to try and connect to your cluster’s login endpoint.
api_server_authorized_ip_ranges = ["SUA_IP_AQUI/32"] */