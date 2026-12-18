# Id of the MongoDB Atlas organization that holds the project.
# Set with TF_VAR_atlas_org_id (see the comment at the top of providers.tf).
variable "atlas_org_id" {
  type        = string
  description = "MongoDB Atlas organization id."
}

# Optional Brevo e-mail settings of the API. Empty by default: the API then gets no Brevo setting.
# Set the key with TF_VAR_brevo_api_key only; it is stored in Key Vault, never in a file.
variable "brevo_api_key" {
  type        = string
  description = "Brevo API key of the API; empty disables e-mail sending."
  sensitive   = true
  default     = ""
}

variable "mail_from_email" {
  type        = string
  description = "Sender e-mail address of the API e-mails (used only with a Brevo key)."
  default     = ""
}

variable "mail_from_name" {
  type        = string
  description = "Sender name of the API e-mails (used only with a Brevo key)."
  default     = ""
}
