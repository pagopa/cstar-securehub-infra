locals {

  collections_rdb = [
    {
      name = "role_permission"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        }
      ]
    },
    {
      name = "portal_consent"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        }
      ]
    },
    {
      name = "product_file"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        },
        {
          keys   = ["dateUpload"]
          unique = false
        }
      ]
    },
    {
      name = "initiatives_config"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        }
      ]
    },
    {
      name = "producers_initiative"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        },
        {
          keys   = ["producerId"]
          unique = false
        },
        {
          keys   = ["initiativeId"]
          unique = false
        },
        {
          keys   = ["initiativeName"]
          unique = false
        }
      ]
    },
    {
      name = "product"
      indexes = [
        {
          keys   = ["_id"]
          unique = true
        },
        {
          keys   = ["registrationDate"]
          unique = false
        },
        {
          keys   = ["category"]
          unique = false
        },
        {
          keys   = ["energyClass"]
          unique = false
        },
        {
          keys   = ["eprelCode"]
          unique = false
        },
        {
          keys   = ["status"]
          unique = false
        },
        {
          keys   = ["productName"]
          unique = false
        },
        {
          keys   = ["productCode"]
          unique = false
        },
        {
          keys   = ["gtinCode"]
          unique = false
        },
        {
          keys   = ["fullProductName"]
          unique = false
        },
        {
          keys   = ["brand"]
          unique = false
        },
        {
          keys   = ["model"]
          unique = false
        },
        {
          keys   = ["organizationName"]
          unique = false
        },
        {
          keys   = ["category", "productFileId"]
          unique = false
        },
        {
          keys   = ["initiativeId", "status", "registrationDate"]
          unique = false
        },
        {
          keys   = ["initiativeId", "organizationId", "category", "registrationDate"]
          unique = false
        },
        {
          keys   = ["initiativeId", "registrationDate"]
          unique = false
        }
      ]
    }
  ]
}

#
# Database rdb
#
resource "azurerm_cosmosdb_mongo_database" "rdb" {
  name                = "rdb"
  resource_group_name = data.azurerm_resource_group.idpay_data_rg.name
  account_name        = module.cosmos_db_account.name

  throughput = null

  dynamic "autoscale_settings" {
    for_each = var.env == "dev" ? [] : [1]
    content {
      max_throughput = 1000
    }
  }

  lifecycle {
    ignore_changes = [
      autoscale_settings,
      throughput
    ]
  }
}

#
# Collection rdb
#
resource "azurerm_cosmosdb_mongo_collection" "mongodb_collections_rdb" {

  for_each = {
    for index, coll in local.collections_rdb :
    coll.name => coll
  }

  name                = each.value.name
  resource_group_name = data.azurerm_resource_group.idpay_data_rg.name

  account_name  = module.cosmos_db_account.name
  database_name = azurerm_cosmosdb_mongo_database.rdb.name

  # Inherit database throughput in provisioned environments; DEV keeps serverless settings.
  # Existing dedicated collections require the coordinated dump/recreate/import procedure.
  throughput = null

  dynamic "index" {
    for_each = each.value.indexes
    iterator = index
    content {
      keys   = index.value.keys
      unique = index.value.unique
    }
  }

  timeouts {
  }
}

data "azurerm_key_vault_secret" "mongodb_primary_connection_string" {
  name         = "mongodb-primary-connection-string"
  key_vault_id = data.azurerm_key_vault.domain_kv.id

  depends_on = [
    azurerm_key_vault_secret.cosmosdb_account_mongodb_primary_connection_strings
  ]
}

locals {
  rdb_initiative_configs = {
    (var.bonus_decoder_initiative_id)          = "${path.module}/rdb_initiatives/bonus_decoder.json"
    (var.bonus_elettrodomestici_initiative_id) = "${path.module}/rdb_initiatives/bonus_elettrodomestici.json"
  }
}

resource "terraform_data" "rdb_initiative_config" {
  for_each         = local.rdb_initiative_configs
  triggers_replace = filesha256(each.value)

  lifecycle {
    replace_triggered_by = [
      azurerm_cosmosdb_mongo_database.rdb,
      azurerm_cosmosdb_mongo_collection.mongodb_collections_rdb["initiatives_config"],
    ]
  }

  provisioner "local-exec" {
    command     = <<-EOT
      set -euo pipefail
      REPO_ROOT="${abspath("${path.module}/../../..")}"
      VENV_DIR="$(mktemp -d /tmp/rdb_upsert_venv.XXXXXX)"
      trap 'rm -rf "$VENV_DIR"' EXIT
      python3 -m venv "$VENV_DIR"
      "$VENV_DIR/bin/pip" install --quiet --disable-pip-version-check -r "$REPO_ROOT/scripts/requirements.txt"
      "$VENV_DIR/bin/python3" "$REPO_ROOT/scripts/rdb_upsert_initiative_config.py"
    EOT
    interpreter = ["/bin/bash", "-c"]
    environment = {
      MONGO_CS         = data.azurerm_key_vault_secret.mongodb_primary_connection_string.value
      MONGO_DB_NAME    = azurerm_cosmosdb_mongo_database.rdb.name
      MONGO_COLLECTION = "initiatives_config"
      DOC_ID           = each.key
      DOC_FILE         = each.value
    }
  }

  depends_on = [
    azurerm_cosmosdb_mongo_database.rdb,
    azurerm_cosmosdb_mongo_collection.mongodb_collections_rdb,
    azurerm_key_vault_secret.cosmosdb_account_mongodb_primary_connection_strings
  ]
}
