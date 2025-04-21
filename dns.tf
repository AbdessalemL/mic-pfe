# dns.tf
resource "azurerm_dns_zone" "kafka" {
  name                = ".kafka-mic.cloud"
  resource_group_name = "abdo-grp"
  tags = {
    Environment  = "Prod"
    Application  = "Kafka"
    Department   = "SecOps"
    Criticality  = "High"
  }
}

resource "azurerm_role_assignment" "dns_contributor" {
  scope                = azurerm_dns_zone.kafka.id
  role_definition_name = "DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.cert_manager.principal_id
}