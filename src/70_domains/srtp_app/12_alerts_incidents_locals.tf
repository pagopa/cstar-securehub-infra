locals {
  incident_alert_window         = 30 # minutes
  incident_active_users_max_age = "7d"
  incident_active_users         = "${local.active_users_table} | where TimeGenerated > ago(${local.incident_active_users_max_age}) | where PipelineRunId == toscalar(${local.active_users_table} | where TimeGenerated > ago(${local.incident_active_users_max_age}) | summarize arg_max(TimeGenerated, PipelineRunId) | project PipelineRunId)"

  # Impact thresholds (%)
  incident_impact_thresholds = {
    high   = 10
    medium = 5
  }

  incident_action_groups = {
    slack_only = compact([try(azurerm_monitor_action_group.slack[0].id, null)])
    full = compact([
      try(azurerm_monitor_action_group.email[0].id, null),
      try(azurerm_monitor_action_group.slack[0].id, null)
    ])
  }

  # Only the critical band is routed to JSM
  incident_bands = [
    { name = "warning", label = "WARNING", severity = 2, min = 0, max = local.incident_impact_thresholds.medium, action_groups = local.incident_action_groups.slack_only, jsm = false },
    { name = "error", label = "ERROR", severity = 1, min = local.incident_impact_thresholds.medium, max = local.incident_impact_thresholds.high, action_groups = local.incident_action_groups.full, jsm = false },
    { name = "critical-incident", label = "CRITICAL", severity = 0, min = local.incident_impact_thresholds.high, max = null, action_groups = local.incident_action_groups.full, jsm = true },
  ]

  incident_types = {
    rtp_send = {
      label          = "Invio RTP"
      component      = "RTP-SENDER"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        AppTraces
        | where AppRoleName == "rtp-sender"
        | where SeverityLevel == 3
        | where Message startswith "Error sending Rtp to be sent:"
        | where Message !contains "payer is not activated"
        | where isnotempty(tostring(Properties.message_id))
        | summarize Errors = count(), ImpactedMessages = dcount(tostring(Properties.message_id))
        | extend ImpactedUsers = ImpactedMessages
      QUERY
    }

    rfc_send = {
      label     = "Invio RFC"
      component = "RTP-SENDER"
      # Exception: a single warning alert above the high threshold, no error/critical alerts
      bands = [
        { name = "warning", label = "WARNING", severity = 2, min = local.incident_impact_thresholds.high, max = null, action_groups = local.incident_action_groups.slack_only, jsm = false },
      ]
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        AppTraces
        | where AppRoleName == "rtp-sender"
        | where SeverityLevel == 3
        | where Message startswith "Error cancel RTP:"
        | where Message !contains "Cannot transition RTP"
        | where isnotempty(tostring(Properties.message_id))
        | summarize Errors = count(), ImpactedMessages = dcount(tostring(Properties.message_id))
        | extend ImpactedUsers = ImpactedMessages
      QUERY
    }

    activation = {
      label          = "Attivazione utente"
      component      = "RTP-ACTIVATOR"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        let failed_activations = materialize(AppRequests
          | where AppRoleName == "rtp-activator"
          | where Name startswith "POST " and Name endswith "/activations"
          | where ResultCode == "0" or (toint(ResultCode) >= 400 and ResultCode != "409")
          | distinct OperationId);
        let op_psp = AppTraces
          | where AppRoleName == "rtp-activator"
          | where OperationId in (failed_activations)
          | extend p = todynamic(Properties)
          | extend psp = replace_regex(coalesce(tostring(p["sub_token"]), tostring(p["mdc.sub_token"])), @"\s+", "")
          | where isnotempty(psp)
          | summarize psp = take_any(psp) by OperationId;
        let failed_with_psp = failed_activations
          | join kind=leftouter op_psp on OperationId
          | project OperationId, psp;
        let impacted_psps = failed_with_psp
          | where isnotempty(psp)
          | distinct psp;
        let exposed_users = ${local.incident_active_users}
          | where Psp in (impacted_psps)
          | summarize sum(ActiveUsers);
        failed_with_psp
        | summarize
            FailedRequests   = count(),
            ImpactedPsps     = dcountif(psp, isnotempty(psp)),
            FailedWithoutPsp = countif(isempty(psp))
        | extend ImpactedUsers = toscalar(exposed_users)
      QUERY
    }

    deactivation = {
      label          = "Disattivazione utente"
      component      = "RTP-ACTIVATOR"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        let deletes = AppRequests
          | where AppRoleName == "rtp-activator"
          | where Name startswith "DELETE " and Name contains "/activations/"
          | extend ActivationId = extract(@"activations/([^/?]+)", 1, Url)
          | extend Key = coalesce(ActivationId, OperationId);
        let failed = deletes
          | where ResultCode == "0" or toint(ResultCode) >= 400;
        let recovered = deletes
          | where ResultCode == "204"
          | join kind=inner (failed | summarize FirstFailure = min(TimeGenerated) by Key) on Key
          | where TimeGenerated > FirstFailure
          | distinct Key;
        failed
        | summarize
            FailedRequests = count(),
            ImpactedUsers  = dcount(Key)
        | extend StillImpactedUsers = ImpactedUsers - toscalar(recovered | count)
      QUERY
    }

    takeover = {
      label          = "Subentro utente"
      component      = "RTP-ACTIVATOR"
      data_source_id = data.azurerm_log_analytics_workspace.log_analytics_workspace.id
      location       = data.azurerm_log_analytics_workspace.log_analytics_workspace.location
      impacted_query = <<-QUERY
        let takeovers = AppRequests
          | where AppRoleName == "rtp-activator"
          | where Name startswith "POST " and Name contains "/activations/takeover/"
          | extend Otp = extract(@"activations/takeover/([^/?]+)", 1, Url)
          | extend Key = coalesce(Otp, OperationId);
        let failed = takeovers
          | where ResultCode == "0" or toint(ResultCode) >= 400;
        let recovered = takeovers
          | where ResultCode == "201"
          | join kind=inner (failed | summarize FirstFailure = min(TimeGenerated) by Key) on Key
          | where TimeGenerated > FirstFailure
          | distinct Key;
        failed
        | summarize
            FailedRequests = count(),
            ImpactedUsers  = dcount(Key)
        | extend StillImpactedUsers = ImpactedUsers - toscalar(recovered | count)
      QUERY
    }
  }

  alerts_incidents = merge([
    for type_key, t in local.incident_types : {
      for band in lookup(t, "bands", local.incident_bands) :
      "rtp_${trimprefix(type_key, "rtp_")}_${replace(band.name, "-", "_")}_alert" => {
        name        = "rtp-${replace(trimprefix(type_key, "rtp_"), "_", "-")}-${band.name}-alert"
        description = "Incident ${t.label}: impatto utenti ${band.max == null ? "> ${band.min}%" : "> ${band.min}% e <= ${band.max}%"} -> ${band.label}"
        enabled     = var.srtp_incident_alerts_enabled
        severity    = band.severity
        frequency   = local.incident_alert_window
        time_window = local.incident_alert_window

        data_source_id = t.data_source_id
        location       = t.location

        query = <<-QUERY
          let TotalActiveUsers = toscalar(${local.incident_active_users} | summarize sum(ActiveUsers));
          ${chomp(t.impacted_query)}
          | extend ImpactPct = iff(TotalActiveUsers > 0, todouble(ImpactedUsers) * 100.0 / TotalActiveUsers, 0.0)
          | where ImpactPct > ${band.min}${band.max == null ? "" : " and ImpactPct <= ${band.max}"}
        QUERY

        trigger = {
          operator  = "GreaterThanOrEqual"
          threshold = 1
        }

        action_groups = band.action_groups
        include_jsm   = band.jsm
        email_subject = "[${t.component}][${band.label}] ${t.label} - impatto utenti ${band.max == null ? "> ${band.min}%" : "${band.min}-${band.max}%"}"
      }
    }
  ]...)
}
