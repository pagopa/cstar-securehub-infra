data "azurerm_subscription" "current" {}

# 🔐 KV
data "azurerm_key_vault" "domain_kv" {
  name                = local.key_vault_name
  resource_group_name = local.key_vault_rg_name
}

# Monitoring
data "azurerm_resource_group" "monitor_rg" {
  name = local.monitoring_rg
}

data "azurerm_key_vault_secret" "slack_webhook_email" {
  count        = var.srtp_alerts_enabled ? 1 : 0
  name         = "slack-webhook-email-alert"
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}

data "azurerm_key_vault_secret" "jsm_azure_api_key" {
  count        = var.srtp_alerts_enabled && var.srtp_jsm_alerts_enabled ? 1 : 0
  name         = "jsm-azure-api-key"
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}

data "azurerm_log_analytics_workspace" "log_analytics_workspace" {
  name                = "${local.project}-law"
  resource_group_name = local.monitoring_rg
}

data "azurerm_log_analytics_workspace" "core_log_analytics_workspace" {
  name                = "${var.prefix}-${var.env_short}-law"
  resource_group_name = "${var.prefix}-${var.env_short}-monitor-rg"
}

# Data Explorer (ADX) cluster hosting the srtp database (managed in srtp_common)
data "azurerm_kusto_cluster" "kusto_cluster" {
  name                = "${local.product}-platform"
  resource_group_name = "${local.product}-platform-data-rg"
}

#
# RG
#
data "azurerm_resource_group" "identities_rg" {
  name = local.identities_rg
}

#
# Storage Account
#
data "azurerm_storage_account" "rtp_storage_account" {
  name                = replace(local.srtp_storage_account_name, "-", "")
  resource_group_name = local.data_rg
}

data "azurerm_storage_account" "rtp_share_storage_account" {
  name                = replace(local.srtp_storage_account_share, "-", "")
  resource_group_name = local.data_rg
}

# APIM
data "azurerm_api_management" "apim" {
  name                = local.apim_name
  resource_group_name = local.apim_rg_name
}

### Identity
data "azurerm_key_vault_secret" "workload_identity_client_id" {
  name         = local.secret_name_workload_identity_client_id
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}

data "azurerm_key_vault_secret" "workload_identity_service_account_name" {
  name         = local.secret_name_workload_identity_service_account_name
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}

data "azurerm_user_assigned_identity" "workload_identity_aks" {
  name                = local.secret_name_workload_identity
  resource_group_name = local.aks_resource_group_name
}

### ARGO
data "azurerm_key_vault_secret" "argocd_admin_username" {
  name         = "argocd-admin-username"
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}

data "azurerm_key_vault_secret" "argocd_admin_password" {
  name         = "argocd-admin-password"
  key_vault_id = data.azurerm_key_vault.domain_kv.id
}
