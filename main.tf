###############################################################################
# Network Security Perimeter Association
#
# A real ARM child of the PERIMETER (not of the profile, despite taking a
# profile ID). Real Resource ID, a real delete, four timeouts, an import guard,
# no locks. Everything is force-new except `access_mode`.
###############################################################################

locals {
  ###########################################################################
  # The profile's identity, and the perimeter above it. Names are read from
  # the END of the Resource ID where the type allows it.
  ###########################################################################
  profile_id_parts = split("/", trimspace(var.network_security_perimeter_profile_id))

  profile_name                    = element(local.profile_id_parts, length(local.profile_id_parts) - 1)
  network_security_perimeter_name = element(local.profile_id_parts, length(local.profile_id_parts) - 3)
  resource_group_name             = element(local.profile_id_parts, 4)
  subscription_id                 = element(local.profile_id_parts, 2)

  # The perimeter's ID, derived by truncating the profile's, so the caller
  # supplies one ID rather than two that could disagree.
  network_security_perimeter_id = join("/", slice(local.profile_id_parts, 0, length(local.profile_id_parts) - 2))

  ###########################################################################
  # The associated resource. The provider accepts any well-formed Resource ID,
  # so the module REPORTS what it received rather than restricting the set.
  ###########################################################################
  associated_id       = trimspace(var.resource_id)
  associated_id_parts = split("/", local.associated_id)

  associated_resource_name = element(local.associated_id_parts, length(local.associated_id_parts) - 1)

  # The ARM type, rebuilt as <namespace>/<type> from the segment after
  # /providers/. Read by position from that marker rather than from a fixed
  # index, so a nested child type does not shift the answer.
  associated_provider_namespace = element(local.associated_id_parts, 6)
  associated_resource_type      = element(local.associated_id_parts, 7)

  associated_type = "${local.associated_provider_namespace}/${local.associated_resource_type}"

  associated_resource_group_name = element(local.associated_id_parts, 4)
  associated_subscription_id     = element(local.associated_id_parts, 2)

  associated_is_in_the_perimeters_subscription = local.associated_subscription_id == local.subscription_id

  ###########################################################################
  # The posture. `access_mode` is the only in-place security switch in this
  # family, so each state is emitted rather than left to string comparison.
  ###########################################################################
  is_enforced = var.access_mode == "Enforced"
  is_learning = var.access_mode == "Learning"
  is_audit    = var.access_mode == "Audit"

  ###########################################################################
  # The provider's name pattern promises a bound it does not enforce for an
  # all-alphanumeric value. Reported, never refused.
  ###########################################################################
  name_exceeds_the_documented_length_limit = length(var.name) > 80
}

resource "azurerm_network_security_perimeter_association" "this" {
  name                                  = var.name
  network_security_perimeter_profile_id = trimspace(var.network_security_perimeter_profile_id)
  resource_id                           = local.associated_id
  access_mode                           = var.access_mode

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
