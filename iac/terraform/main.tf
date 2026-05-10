
module "rg" {
  source   = "./modules/rg"
  prefix   = var.prefix
  location = var.location
}

module "acr" {
  source              = "./modules/acr"
  prefix              = var.prefix
  location            = var.location
  resource_group_name = module.rg.name
  sku                 = "Basic"
}

module "aks" {
  source              = "./modules/aks"
  prefix              = var.prefix
  location            = var.location
  resource_group_name = module.rg.name
  acr_id              = module.acr.id
  tags                = module.rg.tags
}
