#
# Incident alerts
#
# Severity is derived from the matrix Impact x Importance:
#
# | Impact \ Importance | ALTA    | MEDIA   | BASSA   |
# |---------------------|---------|---------|---------|
# | ALTO   (> 10%)      | CRITICO | CRITICO | GRAVE   |
# | MEDIO  (> 5%, <=10%)| CRITICO | GRAVE   | MINORE  |
# | BASSO  (<= 5%)      | GRAVE   | MINORE  | MINORE  |
#
# Impact % = impacted users / total active users * 100
#
# Active users come from the ADX table activation_success_rate (daily successful
# activations per PSP, ingested by the srtp_activation_success_rate_daily pipeline):
# - total  = sum(successful_activations) over all PSPs
# - per PSP = sum(successful_activations) by psp
#
# A scheduled query rule has a fixed severity, so each incident type produces
# one rule per severity band of its importance (2 rules per type).
#
locals {
  incident_alert_window = 30 # minutes

  incident_adx_activations = "adx('${data.azurerm_kusto_cluster.kusto_cluster.uri}/${var.domain}').activation_success_rate"

  # Impact thresholds (%)
  incident_impact_thresholds = {
    high   = 10
    medium = 5
  }

  incident_severity = {
    CRITICO = 0
    GRAVE   = 1
    MINORE  = 2
  }

  incident_action_groups = {
    full = compact([
      try(azurerm_monitor_action_group.email[0].id, null),
      try(azurerm_monitor_action_group.slack[0].id, null)
    ])
    email_only = compact([
      try(azurerm_monitor_action_group.email[0].id, null)
    ])
  }

  incident_bands = {
    ALTA = [
      { suffix = "critical", level = "CRITICO", min = local.incident_impact_thresholds.medium, max = null },
      { suffix = "major", level = "GRAVE", min = 0, max = local.incident_impact_thresholds.medium },
    ]
    MEDIA = [
      { suffix = "critical", level = "CRITICO", min = local.incident_impact_thresholds.high, max = null },
      { suffix = "major", level = "GRAVE", min = local.incident_impact_thresholds.medium, max = local.incident_impact_thresholds.high },
      { suffix = "minor", level = "MINORE", min = 0, max = local.incident_impact_thresholds.medium },
    ]
    BASSA = [
      { suffix = "major", level = "GRAVE", min = local.incident_impact_thresholds.high, max = null },
      { suffix = "minor", level = "MINORE", min = 0, max = local.incident_impact_thresholds.high },
    ]
  }

  incident_types = {
    rtp_send = {
      label          = "Invio RTP"
      component      = "RTP-SENDER"
      importance     = "ALTA"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        AppTraces
        | where AppRoleName == "rtp-sender"
        | where SeverityLevel == 3
        | where Message startswith "Error sending Rtp to be sent:"
        | where Message !contains "payer is not activated"
        | summarize ImpactedUsers = count()
      QUERY
    }

    rfc_send = {
      label          = "Invio RFC"
      component      = "RTP-SENDER"
      importance     = "BASSA"
      data_source_id = data.azurerm_log_analytics_workspace.core_log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.core_log_analytics_workspace.location
      impacted_query = <<-QUERY
        AzureDiagnostics
        | where requestUri_s contains "/rtp/rtps"
        | where requestUri_s endswith "/cancel"
        | where toint(httpStatus_d) >= 500
        | summarize ImpactedUsers = count()
      QUERY
    }

    activation = {
      label          = "Attivazione utente"
      component      = "RTP-ACTIVATOR"
      importance     = "ALTA"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        let failed_activations = AppRequests
          | where AppRoleName == "rtp-activator"
          | where Name startswith "POST" and Name contains "activations" and Name !contains "takeover"
          | where Success == false and ResultCode != "409"
          | distinct OperationId;
        let impacted_psps = AppTraces
          | where AppRoleName == "rtp-activator"
          | where OperationId in (failed_activations)
          | extend p = todynamic(Properties)
          | extend psp = replace_regex(coalesce(tostring(p["sub_token"]), tostring(p["mdc.sub_token"])), @"[\r\n]+", "")
          | where isnotempty(psp)
          | distinct psp;
        ${local.incident_adx_activations}
        | where psp in (impacted_psps)
        | summarize ImpactedUsers = sum(successful_activations)
      QUERY
    }

    deactivation = {
      label          = "Disattivazione utente"
      component      = "RTP-ACTIVATOR"
      importance     = "ALTA"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        AppRequests
        | where AppRoleName == "rtp-activator"
        | where Name has "DELETE" and Name contains "activations"
        | where Success == false and ResultCode != "409"
        | extend ActivationId = extract(@"activations/([^/?]+)", 1, Url)
        | summarize ImpactedUsers = dcount(coalesce(ActivationId, OperationId))
      QUERY
    }

    takeover = {
      label          = "Subentro utente"
      component      = "RTP-ACTIVATOR"
      importance     = "ALTA"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        let excluded_takeovers = AppTraces
          | where AppRoleName == "rtp-activator"
          | where Message startswith "OTP expired due to expiration time exceeded"
              or Message startswith "Request rejected due to nonexistent OTP"
          | distinct OperationId;
        AppRequests
        | where AppRoleName == "rtp-activator"
        | where Name startswith "POST" and Name contains "takeover"
        | where Success == false and ResultCode != "409"
        | join kind=leftanti excluded_takeovers on OperationId
        | extend ActivationId = extract(@"activations/([^/?]+)/takeover", 1, Url)
        | summarize ImpactedUsers = dcount(coalesce(ActivationId, OperationId))
      QUERY
    }
  }

  alerts_incidents = merge([
    for type_key, t in local.incident_types : {
      for band in local.incident_bands[t.importance] :
      "rtp_incident_${type_key}_${band.suffix}_alert" => {
        name        = "rtp-incident-${replace(type_key, "_", "-")}-${band.suffix}-alert"
        description = "Incident ${t.label} (importanza ${t.importance}): impatto utenti ${band.max == null ? "> ${band.min}%" : "> ${band.min}% e <= ${band.max}%"} -> gravita' ${band.level}"
        enabled     = var.srtp_incident_alerts_enabled
        severity    = local.incident_severity[band.level]
        frequency   = local.incident_alert_window
        time_window = local.incident_alert_window

        data_source_id = t.data_source_id
        location       = t.location

        query = <<-QUERY
          let TotalActiveUsers = toscalar(${local.incident_adx_activations} | summarize sum(successful_activations));
          ${chomp(t.impacted_query)}
          | extend ImpactPct = iff(TotalActiveUsers > 0, todouble(ImpactedUsers) * 100.0 / TotalActiveUsers, 0.0)
          | where ImpactPct > ${band.min}${band.max == null ? "" : " and ImpactPct <= ${band.max}"}
        QUERY

        trigger = {
          operator  = "GreaterThanOrEqual"
          threshold = 1
        }

        action_groups = band.level == "MINORE" ? local.incident_action_groups.email_only : local.incident_action_groups.full
        email_subject = "[${t.component}][${band.level}] ${t.label} - impatto utenti ${band.max == null ? "> ${band.min}%" : "${band.min}-${band.max}%"}"
      }
    }
  ]...)
}
