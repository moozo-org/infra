# The logged-in user, read from Entra ID to get the address for the budget alerts
# without writing it in the code.
data "azuread_user" "owner" {
  object_id = data.azurerm_client_config.current.object_id
}

# Monthly budget of 10 USD on the whole subscription, with an e-mail at 50, 80 and 100 % of actual cost.
# start_date is fixed (first day of the month the budget was created) so that plans stay stable.
resource "azurerm_consumption_budget_subscription" "dev" {
  name            = "budget-moozo-dev"
  subscription_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  amount          = 10
  time_grain      = "Monthly"

  time_period {
    start_date = "2026-11-01T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 50
    threshold_type = "Actual"
    operator       = "GreaterThanOrEqualTo"
    contact_emails = [data.azuread_user.owner.user_principal_name]
  }

  notification {
    enabled        = true
    threshold      = 80
    threshold_type = "Actual"
    operator       = "GreaterThanOrEqualTo"
    contact_emails = [data.azuread_user.owner.user_principal_name]
  }

  notification {
    enabled        = true
    threshold      = 100
    threshold_type = "Actual"
    operator       = "GreaterThanOrEqualTo"
    contact_emails = [data.azuread_user.owner.user_principal_name]
  }
}
