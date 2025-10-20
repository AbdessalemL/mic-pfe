terraform {
  required_version = ">= 1.2.8"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.2.0"
    }
  }
}

provider "azurerm" {
  subscription_id = "0b86b0f9-d3f5-4387-8003-3b8955b9e8fa"
  client_id       = "9ccd192d-59e9-4848-ad07-b1497498140e"
  client_secret   = "R0a8Q~jThbmCf-wsULmlreopEmP0AKEiEfXdbaUt"
  tenant_id       = "a7053885-9662-4f31-b58b-7200f57fad5b"
  features {}
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "aks_rg" {
  name     = "aks-public-rg"
  location = "East US"
}

resource "azurerm_virtual_network" "aks_vnet" {
  name                = "aks-vnet"
  address_space       = ["10.0.0.0/8"]
  location            = azurerm_resource_group.aks_rg.location
  resource_group_name = azurerm_resource_group.aks_rg.name
}

resource "azurerm_subnet" "aks_subnet" {
  name                 = "aks-subnet"
  resource_group_name  = azurerm_resource_group.aks_rg.name
  virtual_network_name = azurerm_virtual_network.aks_vnet.name
  address_prefixes     = ["10.240.0.0/16"]
}

resource "azurerm_kubernetes_cluster" "aks_cluster" {
  name                = "aks-public-cluster"
  location            = azurerm_resource_group.aks_rg.location
  resource_group_name = azurerm_resource_group.aks_rg.name
  dns_prefix          = "akspublic"

  default_node_pool {
    name       = "default"
    node_count = 2
    vm_size    = "Standard_DS3_v2"
    vnet_subnet_id = azurerm_subnet.aks_subnet.id
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "azure"
    load_balancer_sku = "standard"
    network_policy = "azure"
  }

  api_server_access_profile {
  authorized_ip_ranges = ["0.0.0.0/0"]
}
}

output "kube_config" {
  value     = azurerm_kubernetes_cluster.aks_cluster.kube_config_raw
  sensitive = true
}