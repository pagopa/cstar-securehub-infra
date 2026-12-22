locals {
  parametrized_daily_pipeline = "idpay_copy_rdb_products_to_csv"

  pipelines_T = [
    "idpay_merchant_copy",
    "idpay_merchant_counters_copy",
    "idpay_onboarding_citizen_copy",
    "idpay_pos_copy",
    "idpay_reported_user_copy",
    "rdb_product_copy"
  ]

  pipelines_U = [
    "idpay_initiative_counters_copy",
    "idpay_postgres_reports_copy",
    "idpay_postgres_reward_batches_copy",
    "idpay_postgres_reward_transactions_copy",
    "idpay_timeline_copy",
    "idpay_postgres_transaction_copy",
    "idpay_wallet_copy"
  ]

  pipelines_daily = [
    "idpay_data_vault_copy"
  ]

  pipelines_T_indexed = {
    for idx, name in local.pipelines_T :
    name => idx
  }

  # Multi-initiative export: initiatives with each daily export enabled, keyed by
  # key. "index" is the position in var.multi_initiatives and staggers the trigger hours.
  export_csv_initiatives = {
    for idx, ini in var.multi_initiatives : ini.key => merge(ini, { index = idx }) if ini.exports.csv != null
  }

  export_products_initiatives = {
    for idx, ini in var.multi_initiatives : ini.key => merge(ini, { index = idx }) if ini.exports.products
  }

  export_pos_initiatives = {
    for idx, ini in var.multi_initiatives : ini.key => merge(ini, { index = idx }) if ini.exports.pos
  }
}

resource "azurerm_data_factory_trigger_schedule" "daily_triggers_T" {
  for_each = local.pipelines_T_indexed

  name            = "trigger-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  frequency       = "Day"
  interval        = 1

  start_time = "2025-10-08T08:00:00Z"
  time_zone  = "W. Europe Standard Time"

  pipeline {
    name = each.key
  }

  schedule {
    hours   = [floor((each.value * 10) / 60)]
    minutes = [(each.value * 10) % 60]
  }

  depends_on = [azurerm_data_factory_pipeline.pipelines]
}

resource "azurerm_data_factory_trigger_schedule" "daily_triggers_U" {
  for_each = toset(local.pipelines_U)

  name            = "trigger-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  frequency       = "Day"
  interval        = 1

  start_time = "2025-10-08T08:00:00Z"
  time_zone  = "W. Europe Standard Time"

  pipeline {
    name = each.key
  }

  schedule {
    hours   = [0]
    minutes = [0]
  }

  depends_on = [azurerm_data_factory_pipeline.pipelines]
}

resource "azurerm_data_factory_trigger_schedule" "daily_triggers_data_vault" {
  for_each = toset(local.pipelines_daily)

  name            = "trigger-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  frequency       = "Day"
  interval        = 1

  start_time = "2025-10-08T08:00:00Z"
  time_zone  = "W. Europe Standard Time"

  schedule {
    hours   = [2]
    minutes = [0]
  }

  pipeline {
    name = each.key
  }

  depends_on = [azurerm_data_factory_pipeline.pipelines]
}

# ─────────────────────────────────────────────────────────────────
# Multi-Initiative Export Triggers
# CSV, products and POS triggers are created per initiative according to var.multi_initiatives[*].exports
# Schedule offset: CSV at 01:xx, Products at 02:xx, POS at 03:xx
# ─────────────────────────────────────────────────────────────────

resource "azurerm_data_factory_trigger_schedule" "export_csv_daily" {
  for_each = local.export_csv_initiatives

  name            = "trigger-idpay_copy_rdb_products_to_csv-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  interval        = 1
  frequency       = "Day"

  start_time = "2025-10-27T00:00:00Z"
  time_zone  = "W. Europe Standard Time"

  pipeline {
    name = "idpay_copy_rdb_products_to_csv"
    parameters = {
      initiativeId       = each.value.initiative_id
      initiativeFolder   = each.value.initiative_folder
      initiativeName     = each.value.initiative_name
      subscriptionId     = data.azurerm_subscription.current.subscription_id
      resourceGroup      = data.azurerm_resource_group.idpay_data_rg.name
      exportAccountName  = module.cdn_multi_initiative[0].storage_account_name
      notifyUrl          = local.notify_url
      kvUrl              = data.azurerm_key_vault.domain_kv.vault_uri
      kvSecretName       = each.value.exports.csv.kv_secret_subkey
      notifyToSecretName = each.value.exports.csv.kv_secret_email
    }
  }

  schedule {
    hours   = [1 + each.value.index]
    minutes = [0]
  }

  depends_on = [
    azurerm_data_factory_pipeline.pipelines,
    azurerm_role_assignment.adf_can_access_multi_initiative_storage,
    azurerm_role_assignment.adf_can_list_service_sas_multi_initiative
  ]
}

resource "azurerm_data_factory_trigger_schedule" "export_products_daily" {
  for_each = local.export_products_initiatives

  name            = "trigger-idpay_product_export_daily-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  interval        = 1
  frequency       = "Day"

  start_time = "2025-10-27T00:00:00Z"
  time_zone  = "W. Europe Standard Time"

  pipeline {
    name = "idpay_product_export_daily"
    parameters = {
      initiativeId      = each.value.initiative_id
      initiativeFolder  = each.value.initiative_folder
      exportAccountName = module.cdn_multi_initiative[0].storage_account_name
    }
  }

  schedule {
    hours   = [2 + each.value.index]
    minutes = [0]
  }

  depends_on = [
    azurerm_data_factory_pipeline.pipelines,
    azurerm_role_assignment.adf_can_access_multi_initiative_storage
  ]
}

resource "azurerm_data_factory_trigger_schedule" "export_pos_daily" {
  for_each = local.export_pos_initiatives

  name            = "trigger-idpay_pos_export_daily-${each.key}"
  data_factory_id = data.azurerm_data_factory.data_factory.id
  activated       = true
  interval        = 1
  frequency       = "Day"

  start_time = "2025-10-27T00:00:00Z"
  time_zone  = "W. Europe Standard Time"

  pipeline {
    name = "idpay_pos_export_daily"
    parameters = {
      initiativeId      = each.value.initiative_id
      initiativeFolder  = each.value.initiative_folder
      exportAccountName = module.cdn_multi_initiative[0].storage_account_name
    }
  }

  schedule {
    hours   = [3 + each.value.index]
    minutes = [0]
  }

  depends_on = [
    azurerm_data_factory_pipeline.pipelines,
    azurerm_role_assignment.adf_can_access_multi_initiative_storage
  ]
}
