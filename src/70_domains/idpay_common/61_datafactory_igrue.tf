# IGRUE E56: keep the original ADF definitions, including typed parameters
# and the inline ADX anchor source. Subdirectories are excluded from the generic
# non-recursive *.json loaders.

locals {
  igrue_dataset_templates = {
    for filename in fileset("${path.module}/data_factory_datasets/igrue", "*.json") :
    trimsuffix(filename, ".json") => jsondecode(file("${path.module}/data_factory_datasets/igrue/${filename}"))
  }

  igrue_dataflow = jsondecode(file("${path.module}/data_factory_dataflows/igrue/df_write_igrue_e56.json"))

  igrue_pipeline = jsondecode(templatefile("${path.module}/data_factory_pipelines/templated/idpay_igrue_payments_export.json", {
    data_factory_api_base_url = trimsuffix(var.data_factory_api_base_url, "/")
    kv_url                    = "${trimsuffix(data.azurerm_key_vault.domain_kv.vault_uri, "/")}/"
    selfcare_base_url         = var.env == "prod" ? "https://api.selfcare.pagopa.it" : "https://api.${var.env}.selfcare.pagopa.it"
  }))
}

resource "azapi_resource" "igrue_datasets" {
  for_each = local.igrue_dataset_templates

  type      = "Microsoft.DataFactory/factories/datasets@2018-06-01"
  name      = each.value.name
  parent_id = data.azurerm_data_factory.data_factory.id

  body = {
    properties = each.value.properties
  }

  depends_on = [
    azurerm_data_factory_linked_service_kusto.kusto,
    azurerm_data_factory_linked_custom_service.idpay_blob_storage_trx_report_linked_service,
    azurerm_storage_container.idpay
  ]
}

resource "azapi_resource" "df_write_igrue_e56" {
  type      = "Microsoft.DataFactory/factories/dataflows@2018-06-01"
  name      = local.igrue_dataflow.name
  parent_id = data.azurerm_data_factory.data_factory.id

  body = {
    properties = local.igrue_dataflow.properties
  }

  depends_on = [
    azapi_resource.igrue_datasets,
    azurerm_data_factory_linked_service_kusto.kusto
  ]
}

resource "azapi_resource" "idpay_igrue_payments_export" {
  schema_validation_enabled = false
  type                      = "Microsoft.DataFactory/factories/pipelines@2018-06-01"
  name                      = local.igrue_pipeline.name
  parent_id                 = data.azurerm_data_factory.data_factory.id

  body = {
    properties = local.igrue_pipeline.properties
  }

  depends_on = [
    azapi_resource.igrue_datasets,
    azapi_resource.df_write_igrue_e56
  ]
}

