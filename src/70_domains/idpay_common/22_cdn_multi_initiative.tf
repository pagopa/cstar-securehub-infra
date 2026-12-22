locals {
  # Only the SPAs explicitly enabled for each initiative.
  # Keep the bonusnotfound/utente fallback out of the new routing.
  multi_configured_spa_routes = flatten([
    for cfg in var.multi_initiatives : [
      for spa in cfg.spas : "${cfg.initiative_folder}/${spa}"
    ]
  ])

  multi_configured_spa_routes_regex = length(local.multi_configured_spa_routes) > 0 ? join("|", local.multi_configured_spa_routes) : "a^"

  # Legacy routing also rewrites the fallback user SPA.
  multi_legacy_spa_routes_regex = "${local.multi_configured_spa_routes_regex}|bonusnotfound/utente"

  pari_common_rules = {
    # The initiative segment is variable (for example
    # bonuselettrodomestici or bonusdecoder). This rule disables Front Door
    # caching only for the generated pos_export_*.json files across initiatives.
    "DisableCacheListaPuntiVenditaData" = {
      order             = 1
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_pos_initiatives_regex})/lista-punti-vendita/data/pos_export_[^/]+\\.json$"]
          negate       = false
          transforms   = []
        }
      ]

      # Disable caching only for requests matching the condition above.
      actions = [
        {
          type     = "cache"
          behavior = "Disabled"
        }
      ]
    }

    # Disable caching only for generated product JSON and daily CSV exports.
    # Every other asset keeps the route cache policy.
    "DisableCacheElencoProdottiData" = {
      order             = 2
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_products_initiatives_regex})/elenco-prodotti/data/(product_export_[^/]+\\.json|export_daily_[^/]+\\.csv)$"]
          negate       = false
          transforms   = []
        }
      ]

      actions = [
        {
          type     = "cache"
          behavior = "Disabled"
        }
      ]
    }
  }

  # Keep the existing routing until BND-2453 is enabled for this environment.
  pari_legacy_rules = {
    # Redirect only /<bonus>/utente for initiatives not listed in local.multi_initiatives.
    # Exclude bonusnotfound to prevent redirecting the fallback page to itself.
    "RedirectUnknownUserBonus" = {
      order             = 5
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?[^/]+/utente/?$"]
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_user_initiatives_regex}|bonusnotfound)/utente/?$"]
          negate       = true
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound/utente"
      }]
    }

    # Serve index.html for known initiative SPAs and bonusnotfound/utente.
    # Assets and explicit file requests keep their original paths.
    "RewriteInitiativeSpaRouting" = {
      order             = 10
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_legacy_spa_routes_regex})/assets(/.*)?$"]
          negate       = true
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_legacy_spa_routes_regex})(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/"
        destination             = "/{url_path:seg0}/{url_path:seg1}/index.html"
        preserve_unmatched_path = false
      }]
    }

    "RewriteEsercente" = {
      order             = 20
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "BeginsWith"
          match_values = ["^/esercente/assets/"]
          negate       = true
        },
        {
          type         = "url_path"
          operator     = "BeginsWith"
          match_values = ["/esercente/"]
          negate       = false
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
          transforms   = []
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/esercente"
        destination             = "/esercente/index.html"
        preserve_unmatched_path = false
      }]
    }
  }

  pari_new_rules = {
    "RedirectRootAndBonusRoot" = {
      order             = 3
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?((${local.multi_initiatives_regex})/?)?$"]
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound"
      }]
    }

    # Preserve the utente fallback before the generic unknown-bonus redirect.
    "RedirectUnknownBonusUtente" = {
      order             = 4
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?[^/]+/utente/?$"]
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_initiatives_regex}|bonusnotfound|esercente)(/.*)?$"]
          negate       = true
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound/utente"
      }]
    }

    # Redirect unknown initiative roots and all their remaining descendant paths.
    # Preserve the fallback and the standalone esercente application.
    "RedirectUnknownBonus" = {
      order             = 5
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?[^/]+(/.*)?$"]
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_initiatives_regex}|bonusnotfound|esercente)(/.*)?$"]
          negate       = true
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound"
      }]
    }

    "RewriteBonusNotFoundUtente" = {
      order             = 6
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?bonusnotfound/utente/?$"]
          negate       = false
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/"
        destination             = "/bonusnotfound/utente/index.html"
        preserve_unmatched_path = false
      }]
    }

    "RewriteBonusNotFoundSpaRouting" = {
      order             = 8
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?bonusnotfound/assets(/.*)?$"]
          negate       = true
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?bonusnotfound(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/"
        destination             = "/bonusnotfound/index.html"
        preserve_unmatched_path = false
      }]
    }

    # Serve index.html for known initiative SPAs.
    # Assets and explicit file requests keep their original paths.
    "RewriteInitiativeSpaRouting" = {
      order             = 10
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_configured_spa_routes_regex})/assets(/.*)?$"]
          negate       = true
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_configured_spa_routes_regex})(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/"
        destination             = "/{url_path:seg0}/{url_path:seg1}/index.html"
        preserve_unmatched_path = false
      }]
    }

    "RedirectInvalidEsercentePath" = {
      order             = 20
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?[^/]+/esercente(/.*)?$"]
          negate       = false
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound"
      }]
    }

    "RewriteBonusNotFoundSubpaths" = {
      order             = 7
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?bonusnotfound/[^/]+(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?bonusnotfound/(utente|elenco-prodotti|lista-punti-vendita)/?$"]
          negate       = true
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound"
      }]
    }

    "RedirectUnknownBonusWildcard" = {
      order             = 91
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?([^/]+)(/.*)+$"]
          negate       = false
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_initiatives_regex})(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?(${local.multi_configured_spa_routes_regex})(/.*)?$"]
          negate       = true
        }
      ]

      actions = [{
        type          = "redirect"
        redirect_type = "Found"
        protocol      = "Https"
        hostname      = ""
        path          = "/bonusnotfound"
      }]
    }

    "RewriteEsercente" = {
      order             = 19
      behavior_on_match = "Stop"

      conditions = [
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?esercente/assets(/.*)?$"]
          negate       = true
        },
        {
          type         = "url_path"
          operator     = "RegEx"
          match_values = ["^/?esercente(/.*)?$"]
          negate       = false
        },
        {
          type         = "url_file_extension"
          operator     = "LessThanOrEqual"
          match_values = ["0"]
          negate       = false
          transforms   = []
        }
      ]

      actions = [{
        type                    = "rewrite"
        source_pattern          = "/"
        destination             = "/esercente/index.html"
        preserve_unmatched_path = false
      }]
    }
  }
}

module "cdn_multi_initiative" {
  source = "./.terraform/modules/__v4__/cdn_frontdoor_multiple"
  count  = var.enabled_cdn_multi_initiative ? 1 : 0

  resource_group_name        = local.data_rg
  location                   = var.location
  log_analytics_workspace_id = azurerm_log_analytics_workspace.log_analytics_workspace.id
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  enable_diagnostic_setting  = contains(["d", "u"], var.env_short) ? false : true

  profile = {
    name = "${local.project}-multi-initiative"
  }

  storage_account = {
    enabled                  = true
    account_name             = "${local.project}multinit"
    account_replication_type = contains(["d", "u"], var.env_short) ? "LRS" : "ZRS"
    index_document           = "index.html"
    error_404_document       = "error.html"
    origin_group             = "multi-initiative"
  }

  custom_domains = {
    (local.public_dns_zone_pari) = {
      dns_zone_name                = local.public_dns_zone_pari
      dns_zone_resource_group_name = local.core_network_rg
      certificate_type             = "CustomerCertificate"
      keyvault_id                  = data.azurerm_key_vault.domain_kv.id
      keyvault_certificate_name    = replace(local.public_dns_zone_pari, ".", "-")
      enable_dns_records           = true
    }
  }

  endpoints = {
    "web" = {
      name = "${local.project}-cdn-web"
    }
  }

  origin_groups = {
    "multi-initiative" = {
      description = "Static content pool for multi-initiative CDN"
      members     = [] # The storage account origin is wired automatically when the storage account is enabled and the origin group is specified.

      health_probe = {
        path                = "/"
        protocol            = "Https"
        request_type        = "GET"
        interval_in_seconds = 120
      }

      load_balancing = {
        sample_size                        = 4
        successful_samples_required        = 2
        additional_latency_in_milliseconds = 0
      }
    }
  }

  routes = {
    "web" = {
      endpoint       = "web"
      origin_group   = "multi-initiative"
      patterns       = ["/*"]
      protocols      = ["Http", "Https"]
      forwarding     = "MatchRequest"
      https_redirect = true
      cache_behavior = "IgnoreQueryString"
      custom_domains = [local.public_dns_zone_pari]
      rulesets       = ["MultiIniziativeGlobal"]
      enabled        = true
    }
  }
  rulesets = {
    "MultiIniziativeGlobal" = {
      description = "Global ruleset for multi-initiative CDN"
      rules = merge(
        local.pari_common_rules,
        {
          for name, rule in local.pari_legacy_rules :
          name => rule if !var.enabled_pari_new_routing
        },
        {
          for name, rule in local.pari_new_rules :
          name => rule if var.enabled_pari_new_routing
        }
      )
    }
  }

}

# RBAC ADF -> storage multi-initiative (data plane)
resource "azurerm_role_assignment" "adf_can_access_multi_initiative_storage" {
  count = var.enabled_cdn_multi_initiative ? 1 : 0

  scope                = data.azurerm_storage_account.cdn_multi_initiative_storage_account[0].id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_data_factory.data_factory.identity[0].principal_id

  depends_on = [module.cdn_multi_initiative]
}

# RBAC ADF -> storage multi-initiative (management plane, utile per ListServiceSas)
resource "azurerm_role_assignment" "adf_can_list_service_sas_multi_initiative" {
  count = var.enabled_cdn_multi_initiative ? 1 : 0

  scope                = data.azurerm_storage_account.cdn_multi_initiative_storage_account[0].id
  role_definition_name = "Storage Account Contributor"
  principal_id         = data.azurerm_data_factory.data_factory.identity[0].principal_id

  depends_on = [module.cdn_multi_initiative]
}
