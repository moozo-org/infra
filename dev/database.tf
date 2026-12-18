# Atlas project that holds the dev database.
resource "mongodbatlas_project" "dev" {
  name   = "moozo-dev"
  org_id = var.atlas_org_id
}

# Free M0 cluster. M0 is a shared ("TENANT") cluster hosted on Azure.
# EUROPE_WEST (Netherlands) is the Azure region closest to Belgium that offers M0.
resource "mongodbatlas_advanced_cluster" "dev" {
  project_id   = mongodbatlas_project.dev.id
  name         = "moozo-dev"
  cluster_type = "REPLICASET"

  replication_specs = [
    {
      region_configs = [
        {
          provider_name         = "TENANT"
          backing_provider_name = "AZURE"
          region_name           = "EUROPE_WEST"
          priority              = 7
          electable_specs = {
            instance_size = "M0"
          }
        }
      ]
    }
  ]
}

# Password of the API database user.
# No special characters, so the connection string needs no URL encoding.
resource "random_password" "mongodb_api" {
  length  = 40
  special = false
}

# Database user of the API: read and write on the "moozo" database only, on this cluster only.
resource "mongodbatlas_database_user" "api" {
  project_id         = mongodbatlas_project.dev.id
  username           = "moozo-api-dev"
  password           = random_password.mongodb_api.result
  auth_database_name = "admin"

  roles {
    role_name     = "readWrite"
    database_name = "moozo"
  }

  scopes {
    name = mongodbatlas_advanced_cluster.dev.name
    type = "CLUSTER"
  }
}

# Allows connections from any address.
# Container Apps on the Consumption plan has no fixed outbound address, so it cannot be listed.
# The protection is TLS and the generated password of a user limited to the "moozo" database.
resource "mongodbatlas_project_ip_access_list" "anywhere" {
  project_id = mongodbatlas_project.dev.id
  cidr_block = "0.0.0.0/0"
  comment    = "Container Apps Consumption has no fixed outbound IP"
}

# Connection string of the API user, read by the API container app as MONGODB_URI.
# Built from the cluster's standard SRV connection string (mongodb+srv://<host>).
# depends_on: Terraform needs the Secrets Officer role before it can write the secret.
resource "azurerm_key_vault_secret" "mongodb_uri" {
  name         = "mongodb-uri"
  key_vault_id = azurerm_key_vault.dev.id
  value        = "mongodb+srv://${mongodbatlas_database_user.api.username}:${random_password.mongodb_api.result}@${trimprefix(mongodbatlas_advanced_cluster.dev.connection_strings.standard_srv, "mongodb+srv://")}/moozo?retryWrites=true&w=majority"

  depends_on = [azurerm_role_assignment.kv_secrets_officer_user]
}
