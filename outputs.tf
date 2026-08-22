###############################################################################
# Identity
###############################################################################

output "id" {
  description = "The Resource ID of the association, of the form .../networkSecurityPerimeters/<perimeter>/resourceAssociations/<name>. Note the parent: it hangs off the PERIMETER, even though the resource takes a PROFILE id as its argument."
  value       = azurerm_network_security_perimeter_association.this.id
}

output "name" {
  description = "The association name as configured. Force-new."
  value       = azurerm_network_security_perimeter_association.this.name
}

output "network_security_perimeter_profile_id" {
  description = "The Resource ID of the profile whose access rules govern the associated resource, as supplied. Force-new -- moving a resource to a different profile is a replacement, and the association does not exist in between."
  value       = azurerm_network_security_perimeter_association.this.network_security_perimeter_profile_id
}

output "profile_name" {
  description = "The profile's name, parsed from the END of its Resource ID rather than from a fixed index."
  value       = local.profile_name
}

output "network_security_perimeter_id" {
  description = "The Resource ID of the perimeter above the profile, derived by truncating the profile's ID. The caller supplies one ID rather than two that could disagree."
  value       = local.network_security_perimeter_id
}

output "network_security_perimeter_name" {
  description = "The perimeter's name, parsed from the profile's Resource ID by counting back from the end."
  value       = local.network_security_perimeter_name
}

output "resource_group_name" {
  description = "The resource group holding the perimeter, parsed from the profile's Resource ID. Note this is the PERIMETER's resource group, not the associated resource's -- those are reported separately and need not match."
  value       = local.resource_group_name
}

output "subscription_id" {
  description = "The subscription holding the perimeter, parsed from the profile's Resource ID."
  value       = local.subscription_id
}

###############################################################################
# THE POSTURE -- the only in-place security switch in this family
###############################################################################

output "access_mode" {
  description = "The access mode as configured: \"Enforced\", \"Learning\" or \"Audit\". Case-sensitive, required, and NOT force-new -- the one security-relevant field in the network security perimeter family that changes in place."
  value       = azurerm_network_security_perimeter_association.this.access_mode
}

output "is_enforced" {
  description = "True when the mode is \"Enforced\" -- THE ONLY STATE IN WHICH THE PROFILE'S ACCESS RULES BIND. Assert on this rather than on the association existing, because an association in any other mode leaves the resource governed by its own firewall."
  value       = local.is_enforced
}

output "is_learning" {
  description = "True when the mode is \"Learning\". Traffic is evaluated and logged, and the resource FALLS BACK to its own firewall rules when no perimeter rule permits a connection. Microsoft describes this as a transitional step only, warning that unsecured resources can be exploited to exfiltrate data -- so a long-lived Learning association is a finding, not a configuration."
  value       = local.is_learning
}

output "is_audit" {
  description = "True when the mode is \"Audit\". The provider accepts the value; Microsoft's current public documentation of perimeter access modes describes only Transition (formerly Learning) and Enforced, so this module passes it through and reports it WITHOUT inventing a meaning. Treat it as not-Enforced."
  value       = local.is_audit
}

output "the_profiles_rules_bind_only_in_enforced_mode" {
  description = "Constant true, and the fact that makes this resource the one that matters. A perimeter, its profiles and every access rule in them can be fully configured and enforce nothing: until an association is Enforced, the associated resource is still governed by its own firewall. A successful apply here proves membership, not enforcement."
  value       = true
}

output "secure_by_default_cannot_apply_to_this_resource" {
  description = "Constant true, and stated rather than quietly skipped. This suite's convention is that an empty call produces the safe resource and every relaxation is typed by the caller. The provider makes `access_mode` REQUIRED, so there is no empty call and no default to make safe -- the caller chooses the posture every time. The module compensates by validating the set and naming \"Enforced\" as the restrictive value inside the error message."
  value       = true
}

output "the_access_mode_can_be_loosened_by_an_in_place_update" {
  description = "Constant true, and the cost of the field not being force-new. Tightening from Learning to Enforced is an in-place update with no gap in coverage, which is the benefit. Loosening is equally quiet: a plan shows one attribute changing rather than a replacement, so a review that scans for destroys will not notice a perimeter being switched off."
  value       = true
}

output "microsoft_calls_learning_mode_transition_but_the_provider_does_not" {
  description = "Constant true, and it will cost someone an afternoon otherwise. Microsoft's documentation now calls Learning mode \"Transition\" mode and notes that references to \"Learning\" persist. THE PROVIDER ACCEPTS ONLY \"Learning\" at this version -- writing \"Transition\" is rejected offline by this module with the legal values named."
  value       = true
}

###############################################################################
# THE SILENT NO-OP
###############################################################################

output "the_apply_can_succeed_without_taking_effect" {
  description = "Constant true, and the most dangerous property of this resource. A resource may belong to only ONE network security perimeter at a time. The provider documents that associating a resource already in another perimeter \"may appear to succeed in Terraform but will not be reflected in Azure\" -- the apply completes, state records an association, and Azure has none. There is no error, and subsequent operations may behave unexpectedly."
  value       = true
}

output "the_module_cannot_detect_an_existing_association_elsewhere" {
  description = "Constant true. Whether the target resource already belongs to another perimeter is not visible from anything this module receives -- it has a Resource ID and no way to read the resource. So the silent no-op above cannot be prevented here, only reported. Confirm the target's perimeter membership in the portal or CLI before relying on this association."
  value       = true
}

output "verify_this_association_in_azure_rather_than_in_state" {
  description = "Constant true, and the practical consequence of the two facts above. Terraform state is not evidence that this association exists in Azure. After a first apply, confirm the resource's perimeter membership out of band -- this is the one resource in the family where a green apply genuinely may mean nothing happened."
  value       = true
}

###############################################################################
# The associated resource -- reported, never restricted
###############################################################################

output "resource_id" {
  description = "The Resource ID of the PaaS resource placed inside the perimeter, as supplied."
  value       = azurerm_network_security_perimeter_association.this.resource_id
}

output "associated_resource_name" {
  description = "The associated resource's own name, parsed from the end of its Resource ID."
  value       = local.associated_resource_name
}

output "associated_resource_type" {
  description = "The associated resource's ARM type as <namespace>/<type>, for example \"Microsoft.Storage/storageAccounts\". Rebuilt from the segments after /providers/ rather than from a fixed index. Emitted because the provider accepts ANY well-formed Resource ID and a reviewer's first question is what was actually put inside the perimeter."
  value       = local.associated_type
}

output "the_provider_does_not_check_that_the_target_is_a_supported_service" {
  description = "Constant true. The provider validates `resource_id` only as a well-formed Azure Resource ID -- it does not verify that the type is a service Microsoft has onboarded to network security perimeter. An unsupported resource is accepted at plan, accepted at apply, and protected by nothing."
  value       = true
}

output "this_module_reports_the_target_type_rather_than_restricting_it" {
  description = "Constant true, and a deliberate choice. The set of onboarded services is Microsoft's, it grows, and several entries are documented as preview -- a fixed allow-list here would reject a service the day it became supported, and because a failed validation blocks `terraform destroy`, would strand anyone already using one. The type is emitted instead, so a caller can assert on it."
  value       = true
}

output "associated_resource_group_name" {
  description = "The resource group containing the associated resource, parsed from its Resource ID. It need not match the perimeter's."
  value       = local.associated_resource_group_name
}

output "associated_subscription_id" {
  description = "The subscription containing the associated resource, parsed from its Resource ID."
  value       = local.associated_subscription_id
}

output "associated_is_in_the_perimeters_subscription" {
  description = "Whether the associated resource shares the perimeter's subscription. Not a requirement -- a perimeter routinely governs resources elsewhere within its scope -- but worth seeing, because the permissions to write this association and the ownership of the resource it governs are not the same set."
  value       = local.associated_is_in_the_perimeters_subscription
}

###############################################################################
# What enforcement does that this record does not describe
###############################################################################

output "enforced_mode_bypasses_the_resources_own_firewall" {
  description = "Constant true, and the change most likely to break something on the day this is set to Enforced. Microsoft: the profile's access rules become the top-level network gatekeeper and the resource's own allowed-networks settings are bypassed. Removing the resource from the perimeter hands control back. A perimeter replaces the resource's firewall rather than layering on it."
  value       = true
}

output "enforced_mode_does_not_honour_trusted_service_exceptions" {
  description = "Constant true. In Enforced mode Azure's trusted-service exceptions are not honoured: traffic from an Azure service is blocked even where the resource's own firewall trusts it. Only services onboarded to network security perimeter can be permitted through access rules; for the rest the alternatives are a subscription rule inbound, an FQDN rule outbound, or a private endpoint."
  value       = true
}

output "intra_perimeter_traffic_is_always_permitted" {
  description = "Constant true. Resources inside the same perimeter communicate freely regardless of any profile's rules, so creating this association is itself an access decision -- it permits traffic between this resource and every other member of the perimeter, without a rule being written. Profiles do not separate members from each other."
  value       = true
}

output "private_endpoint_traffic_is_never_subject_to_the_perimeter" {
  description = "Constant true, and not changeable from here. Microsoft: private endpoint traffic is treated as highly secure and is not subject to network security perimeter rules -- connections via private link always succeed, in any access mode."
  value       = true
}

output "the_module_cannot_see_which_rules_the_profile_contains" {
  description = "Constant true, and it is what makes Enforced mode consequential in a way this plan cannot show. The profile's access rules decide what remains reachable, and this module receives only the profile's Resource ID. An Enforced association against an EMPTY profile denies all public traffic to the resource -- and looks identical here to one against a fully configured profile."
  value       = true
}

###############################################################################
# Name length -- reported, never enforced
###############################################################################

output "name_exceeds_the_documented_length_limit" {
  description = "Whether the name is longer than the 80 characters the provider's own error message describes. THE PROVIDER'S PATTERN DOES NOT ENFORCE THAT BOUND for an all-alphanumeric name, because its leading character class is unbounded -- a discrepancy shared with the perimeter's profile and access rule. Reported rather than refused: enforcing a limit the provider does not could reject a name Azure accepts, and a failed validation blocks `terraform destroy`."
  value       = local.name_exceeds_the_documented_length_limit
}

###############################################################################
# The change surface
###############################################################################

output "force_new_fields" {
  description = "The fields whose change destroys and recreates the association -- during which the resource is OUTSIDE the perimeter entirely. Verified in the provider source at the pinned version. Note what is absent: `access_mode` is not here, which is what makes it the family's only in-place security switch."
  value       = ["name", "network_security_perimeter_profile_id", "resource_id"]
}

output "fields_that_can_change_after_creation" {
  description = "Only `access_mode`. The update reads the existing association and rewrites just that field, so tightening or loosening the posture never disturbs the membership itself."
  value       = ["access_mode"]
}

output "fields_azure_returns_on_read" {
  description = "The field the provider populates from the Azure response. The name, profile and resource references are rebuilt from the Resource ID instead -- so a change of access mode made outside Terraform IS detected as drift, while a re-pointed association would appear as a replacement."
  value       = ["access_mode"]
}

output "replacing_this_removes_the_resource_from_the_perimeter_in_between" {
  description = "Constant true, and the reason a force-new change here is not cosmetic. Editing the name, the profile reference or the target destroys the association and creates a new one; between the two the resource is outside the perimeter and governed by its own firewall again. Changing the POSTURE is in-place and has no such gap; changing the MEMBERSHIP does."
  value       = true
}

###############################################################################
# Lifecycle and posture
###############################################################################

output "destroying_this_returns_control_to_the_resources_own_firewall" {
  description = "Constant true, and the opposite of the usual reading of a destroy on a security resource. Removing the association takes the resource out of the perimeter, at which point its own allowed-networks settings govern it again. Whether that is a loosening or a tightening depends entirely on what those settings are -- which this module cannot see."
  value       = true
}

output "the_import_guard_can_be_switched_off_by_the_caller" {
  description = "Constant true, and it is NOT a setting on this module. The provider checks for an existing association of this name and fails with a requires-import error -- UNLESS the caller's provider block enables the feature that skips that check and permits overwriting existing resources. With it enabled, an apply can silently change the access mode of an existing association. That switch lives in the caller's `provider` block."
  value       = true
}

output "lifecycle_prevent_destroy_is_not_available_to_a_module_caller" {
  description = "Constant true. `lifecycle` is not valid inside a module block, so a caller cannot add prevent_destroy or ignore_changes here -- including to pin `access_mode` against out-of-band changes. Where destroy protection matters, apply a CanNotDelete management lock, which prevents deletion and does not prevent the replacement a force-new edit would cause."
  value       = true
}

output "this_is_a_real_azure_resource_not_a_composite" {
  description = "Constant true. The Resource ID is returned by Azure, the delete is a real delete, and the resource can be imported directly -- though see the silent no-op outputs before treating state as evidence it exists."
  value       = true
}

output "the_provider_takes_no_lock_on_the_perimeter_or_the_profile" {
  description = "Constant true. Several associations against one profile are created concurrently and safely, because each is its own ARM record."
  value       = true
}

output "this_resource_supports_no_azure_resource_tags" {
  description = "Constant true, and the reason this module has no tags variable. Neither the association, the profile nor the access rule exposes tags. The PERIMETER above them does, so tag that instead."
  value       = true
}

output "no_secret_is_accepted_or_emitted_by_this_module" {
  description = "Constant true. The resource declares no sensitive field and takes no credential."
  value       = true
}
