resource "azapi_resource" "active_users_table" {
  type      = "Microsoft.OperationalInsights/workspaces/tables@2022-10-01"
  name      = local.active_users_table
  parent_id = azurerm_log_analytics_workspace.log_analytics_workspace.id

  body = {
    properties = {
      plan            = "Analytics"
      retentionInDays = local.active_users_retention_days
      schema = {
        name    = local.active_users_table
        columns = local.active_users_columns
      }
    }
  }
}

resource "azurerm_monitor_data_collection_endpoint" "active_users_dce" {
  name                          = local.active_users_dce_name
  resource_group_name           = data.azurerm_resource_group.srtp_monitoring_rg.name
  location                      = var.location
  public_network_access_enabled = true
  description                   = "Logs Ingestion endpoint for ${local.active_users_table}"
  tags                          = module.tag_config.tags
}

resource "azurerm_monitor_data_collection_rule" "active_users_dcr" {
  name                        = local.active_users_dcr_name
  resource_group_name         = data.azurerm_resource_group.srtp_monitoring_rg.name
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.active_users_dce.id
  description                 = "Active users snapshot pushed by ADF to ${local.active_users_table}"

  stream_declaration {
    stream_name = local.active_users_stream

    dynamic "column" {
      for_each = local.active_users_columns

      content {
        name = column.value.name
        type = column.value.type
      }
    }
  }

  destinations {
    log_analytics {
      name                  = azurerm_log_analytics_workspace.log_analytics_workspace.name
      workspace_resource_id = azurerm_log_analytics_workspace.log_analytics_workspace.id
    }
  }

  data_flow {
    streams       = [local.active_users_stream]
    destinations  = [azurerm_log_analytics_workspace.log_analytics_workspace.name]
    transform_kql = "source"
    output_stream = local.active_users_stream
  }

  tags = module.tag_config.tags

  depends_on = [azapi_resource.active_users_table]
}

resource "azurerm_role_assignment" "adf_active_users_dcr_publisher" {
  scope                = azurerm_monitor_data_collection_rule.active_users_dcr.id
  role_definition_name = "Monitoring Metrics Publisher"
  principal_id         = data.azurerm_data_factory.data_factory.identity[0].principal_id
}

resource "azurerm_data_factory_linked_custom_service" "logs_ingestion_ls" {
  name            = "${var.domain}-LogsIngestion-${var.domain}-ls"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  type            = "RestService"

  type_properties_json = jsonencode({
    url                = azurerm_monitor_data_collection_endpoint.active_users_dce.logs_ingestion_endpoint
    authenticationType = "ManagedServiceIdentity"
    aadResourceId      = "https://monitor.azure.com"
  })

  integration_runtime {
    name = "AutoResolveIntegrationRuntime"
  }
}

resource "azurerm_data_factory_custom_dataset" "adx_activation_success_rate_ds" {
  name            = "${var.domain}_adx_activation_success_rate_ds"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  type            = "AzureDataExplorerTable"

  linked_service {
    name = azurerm_data_factory_linked_service_kusto.kusto_srtp.name
  }

  type_properties_json = jsonencode({
    table = "activation_success_rate"
  })
}

resource "azurerm_data_factory_custom_dataset" "law_active_users_ds" {
  name            = "${var.domain}_law_active_users_ds"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  type            = "RestResource"

  linked_service {
    name = azurerm_data_factory_linked_custom_service.logs_ingestion_ls.name
  }

  type_properties_json = jsonencode({
    relativeUrl = "dataCollectionRules/${azurerm_monitor_data_collection_rule.active_users_dcr.immutable_id}/streams/${local.active_users_stream}?api-version=2023-01-01"
  })
}
