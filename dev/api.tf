# Container app that runs the Moozo API, reachable over HTTPS from the internet.
# Single revision mode: each change replaces the running revision.
resource "azurerm_container_app" "api" {
  name                         = "ca-moozo-api-dev"
  container_app_environment_id = azurerm_container_app_environment.dev.id
  resource_group_name          = azurerm_resource_group.dev.name
  revision_mode                = "Single"
  # Serverless Consumption profile of the environment; Azure sets it anyway, declaring it keeps plans clean.
  workload_profile_name = "Consumption"

  # The API runs as its user-assigned identity only (no system identity).
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.api.id]
  }

  # Images are pulled with the identity's AcrPull role, without any registry password.
  registry {
    server   = data.azurerm_container_registry.shared.login_server
    identity = azurerm_user_assigned_identity.api.id
  }

  # MongoDB connection string, read from Key Vault by the identity at each revision start.
  # The versionless id always points to the latest version of the secret.
  secret {
    name                = "mongodb-uri"
    key_vault_secret_id = azurerm_key_vault_secret.mongodb_uri.versionless_id
    identity            = azurerm_user_assigned_identity.api.id
  }

  # Optional Brevo key: this block exists only when var.brevo_api_key is set,
  # because the Key Vault secret it references exists only then (see brevo_api_key below).
  dynamic "secret" {
    for_each = azurerm_key_vault_secret.brevo_api_key[*].versionless_id
    content {
      name                = "brevo-api-key"
      key_vault_secret_id = secret.value
      identity            = azurerm_user_assigned_identity.api.id
    }
  }

  template {
    # Scales to zero when idle (no cost), at most 2 replicas under load.
    min_replicas = 0
    max_replicas = 2

    container {
      name  = "api"
      image = "${data.azurerm_container_registry.shared.login_server}/moozo-api:latest"
      # Smallest CPU and memory pair of the Consumption plan.
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "PORT"
        value = "8080"
      }

      # false keeps the /docs page served.
      env {
        name  = "PRODUCTION"
        value = "false"
      }

      env {
        name        = "MONGODB_URI"
        secret_name = "mongodb-uri"
      }

      env {
        name  = "MONGODB_DATABASE"
        value = "moozo"
      }

      # Optional Brevo settings: these three variables exist only when var.brevo_api_key is set.
      dynamic "env" {
        for_each = azurerm_key_vault_secret.brevo_api_key[*].versionless_id
        content {
          name        = "BREVO_API_KEY"
          secret_name = "brevo-api-key"
        }
      }

      dynamic "env" {
        for_each = azurerm_key_vault_secret.brevo_api_key[*].versionless_id
        content {
          name  = "MAIL_FROM_EMAIL"
          value = var.mail_from_email
        }
      }

      dynamic "env" {
        for_each = azurerm_key_vault_secret.brevo_api_key[*].versionless_id
        content {
          name  = "MAIL_FROM_NAME"
          value = var.mail_from_name
        }
      }
    }
  }

  # Public HTTPS endpoint; plain HTTP is refused. All traffic goes to the latest revision.
  ingress {
    external_enabled           = true
    target_port                = 8080
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }

    # The API sends no CORS header itself, so the ingress answers the browser for the web front only.
    cors {
      allowed_origins = [trimsuffix(azurerm_storage_account.web.primary_web_endpoint, "/")]
      allowed_methods = ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]
      allowed_headers = ["content-type", "authorization"]
    }
  }

  # scripts/deploy-api.sh (and later GitHub Actions) deploys new images,
  # so Terraform does not reset the image to "latest".
  lifecycle {
    ignore_changes = [template[0].container[0].image]
  }

  # The identity needs its roles before the first revision starts:
  # AcrPull to pull the image, Key Vault Secrets User to read the secrets,
  # Storage Blob Data Contributor for the photos and floor plans.
  depends_on = [
    azurerm_role_assignment.api_acr_pull,
    azurerm_role_assignment.api_kv_secrets_user,
    azurerm_role_assignment.api_data_blob_contributor,
  ]

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# Optional Brevo API key, stored in Key Vault for the API.
# count: the secret exists only when var.brevo_api_key is set (empty by default),
# because the API must not get Brevo settings without a key.
# depends_on: Terraform needs the Secrets Officer role before it can write the secret.
resource "azurerm_key_vault_secret" "brevo_api_key" {
  count        = var.brevo_api_key == "" ? 0 : 1
  name         = "brevo-api-key"
  key_vault_id = azurerm_key_vault.dev.id
  value        = var.brevo_api_key

  depends_on = [azurerm_role_assignment.kv_secrets_officer_user]
}
