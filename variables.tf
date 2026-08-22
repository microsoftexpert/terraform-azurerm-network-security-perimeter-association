###############################################################################
# Network Security Perimeter Association
#
# THE RESOURCE THAT DECIDES WHETHER A PERIMETER DOES ANYTHING. A perimeter,
# its profiles and their access rules can all be fully configured and enforce
# nothing; this record places a PaaS resource under a profile and, through
# `access_mode`, chooses whether that profile's rules are actually applied.
#
# Two things make it unlike the rest of the family:
#
#   1. `access_mode` IS REQUIRED AND NOT FORCE-NEW -- the only in-place
#      security switch in the whole network security perimeter family. Every
#      other security-relevant field here is force-new.
#
#   2. THE APPLY CAN SUCCEED WITHOUT TAKING EFFECT. A resource may belong to
#      only one perimeter at a time, and associating one that is already in
#      another is documented as appearing to succeed in Terraform while not
#      being reflected in Azure. That is a silent no-op, not an error.
###############################################################################

variable "name" {
  type        = string
  description = <<-EOT
    REQUIRED. The name of the association. FORCE-NEW.

    The provider's pattern here is shared with the perimeter's profile and
    access rule, and it carries the same discrepancy: its error message says
    "between 1 and 80 characters" while the pattern does NOT enforce that upper
    bound for a name made only of letters and numbers, because its leading
    character class is unbounded. A name containing a period or hyphen IS
    capped at 80.

    This module mirrors the pattern exactly and REPORTS an over-long name
    rather than enforcing a bound the provider does not -- enforcing it could
    reject a name Azure accepts, and a failed validation blocks
    `terraform destroy` as well as apply.
  EOT

  validation {
    condition     = can(regex("(^[a-zA-Z0-9]+[a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_]+$)|(^[a-zA-Z0-9]$)", var.name))
    error_message = "name must start with a letter or number, end with a letter, number or underscore, and contain only letters, numbers, underscores (_), periods (.) and hyphens (-). A single letter or number is also valid. This mirrors the provider's pattern exactly -- including that it does NOT cap an all-alphanumeric name at 80 characters despite its own message saying 1-80. Length is reported by this module rather than refused."
  }
  validation {
    condition     = var.name == trimspace(var.name)
    error_message = "name must carry no leading or trailing whitespace. main.tf sends this value raw - unlike the two Resource IDs, which it trims - so padding here reaches Azure and creates an association under a name you cannot address by the one you typed."
  }
}

variable "network_security_perimeter_profile_id" {
  type        = string
  description = <<-EOT
    REQUIRED. The Resource ID of the PROFILE whose access rules will govern the
    associated resource. FORCE-NEW.

    Of the form:
      /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Network/networkSecurityPerimeters/<perimeter>/profiles/<profile>

    THE PROFILE CHOOSES THE RULES; `access_mode` CHOOSES WHETHER THEY BIND. A
    profile with no access rules denies all public traffic once this
    association is in Enforced mode, so pointing at the wrong profile is not a
    cosmetic mistake.

    Moving a resource to a different profile is a REPLACEMENT, since this field
    is force-new -- and the association does not exist in between.
  EOT

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/networkSecurityPerimeters/[^/]+/profiles/[^/]+$", trimspace(var.network_security_perimeter_profile_id)))
    error_message = "network_security_perimeter_profile_id must be a PROFILE Resource ID of the form /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Network/networkSecurityPerimeters/<perimeter>/profiles/<profile>. The pattern is anchored at both ends, so passing the PERIMETER instead of one of its profiles -- the likeliest mistake -- is rejected."
  }
  validation {
    condition     = !can(regex("(?i)/providers/Microsoft[.]Network/networkSecurityPerimeters/[^/]+/profiles/[^/]+/", trimspace(var.network_security_perimeter_profile_id)))
    error_message = "network_security_perimeter_profile_id must be the PROFILE itself, not one of its children. A profile's access rules and link references extend the same path, and an anchored pattern already refuses them - this check names the mistake specifically so the message says which level you overshot."
  }
}

variable "resource_id" {
  type        = string
  description = <<-EOT
    REQUIRED, and FORCE-NEW. The Resource ID of the PaaS resource being placed
    inside the perimeter -- a storage account, a Key Vault, a SQL server, and
    so on.

    THE PROVIDER ACCEPTS ANY WELL-FORMED AZURE RESOURCE ID. Its check is a
    generic one: it does not verify that the target is a service Microsoft has
    onboarded to network security perimeter, or that the type is supported at
    all. So an unsupported resource is accepted at plan, accepted at apply, and
    protects nothing.

    THIS MODULE REPORTS THE TARGET'S TYPE RATHER THAN RESTRICTING IT. The set
    of onboarded services is Microsoft's, it grows, and several entries are
    documented as preview -- a fixed allow-list here would reject a service the
    day it becomes supported, and because a failed validation blocks
    `terraform destroy`, would strand anyone already using one.

    A RESOURCE MAY BELONG TO ONLY ONE PERIMETER AT A TIME. If the target is
    already associated with another perimeter, the provider documents that
    creation "may appear to succeed in Terraform but will not be reflected in
    Azure" -- a silent no-op with no error to find. This module cannot detect
    it; it reports that the possibility exists.
  EOT

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/[^/]+/[^/]+/[^/]+", trimspace(var.resource_id)))
    error_message = "resource_id must be a well-formed Azure Resource ID beginning /subscriptions/<sub>/resourceGroups/<rg>/providers/... -- which is all the provider itself checks. A bare resource name, a subscription ID or a resource group ID is rejected here; note that a well-formed ID of a service NOT onboarded to network security perimeter is accepted by both the provider and this module, and reported rather than refused."
  }
  validation {
    condition     = trimspace(var.resource_id) != trimspace(var.network_security_perimeter_profile_id)
    error_message = "resource_id must be the resource being ASSOCIATED with the perimeter, not the profile it is associated to. Those are different arguments and the profile ID is the one other Resource ID in scope in every call of this module. The provider validates resource_id with azure.ValidateResourceID, which asserts only that the string parses as SOME Azure Resource ID - so it accepts the profile ID here, and the mistake surfaces at apply against a resource that cannot be protected."
  }

  validation {
    condition     = !can(regex("(?i)/providers/Microsoft[.]Network/networkSecurityPerimeters/[^/]+$", trimspace(var.resource_id)))
    error_message = "resource_id must be the resource being associated, not a network security perimeter. A perimeter cannot be associated with itself; the perimeter is identified by the profile ID in network_security_perimeter_profile_id."
  }

  validation {
    condition     = var.resource_id == trimspace(var.resource_id)
    error_message = "resource_id must carry no leading or trailing whitespace. This module trims the value before sending it, so the padding is tolerated rather than fatal - but a padded ID in the configuration is almost always a copy-paste artefact worth removing at source."
  }
}

variable "access_mode" {
  type        = string
  description = <<-EOT
    REQUIRED, and NOT force-new. THE SECURITY SWITCH FOR THIS ASSOCIATION, and
    the only one in the whole network security perimeter family that can be
    changed in place.

    SECURE-BY-DEFAULT CANNOT APPLY HERE, and that is worth stating plainly.
    This suite's convention is that an empty call produces the safe resource
    and every relaxation is typed by the caller. The provider makes this field
    REQUIRED, so there is no empty call and no default to make safe -- the
    caller chooses the posture every time. The module compensates by validating
    the set and naming the restrictive value in the error message.

    THE VALUES, exactly as the provider accepts them (CASE-SENSITIVE):

      "Enforced"  THE RESTRICTIVE CHOICE. The profile's access rules bind, all
                  public traffic not permitted by them is denied, the
                  resource's own firewall is bypassed, and Azure's
                  trusted-service exceptions stop being honoured.

      "Learning"  Traffic is evaluated and logged, and the resource FALLS BACK
                  to its own firewall rules when no perimeter rule permits a
                  connection. Microsoft describes this as a transitional step
                  only, warning that unsecured resources can be exploited to
                  exfiltrate data.

      "Audit"     Accepted by the provider. Microsoft's current public
                  documentation of perimeter access modes describes only the
                  two above, so this module does not invent a meaning for it --
                  it is passed through and reported.

    A NAMING DIVERGENCE WORTH KNOWING: Microsoft's documentation now calls
    Learning mode "TRANSITION" mode, and says so explicitly while noting that
    references to "Learning" persist. THE PROVIDER STILL ACCEPTS ONLY
    "Learning" at this version -- writing "Transition" is rejected. The module
    reports which name the provider took.

    IT IS NOT FORCE-NEW, which cuts both ways: a perimeter can be tightened
    from Learning to Enforced with an in-place update and no gap in coverage --
    and it can be loosened just as quietly, with a plan that shows a single
    attribute change rather than a replacement.
  EOT

  validation {
    condition     = contains(["Enforced", "Learning", "Audit"], var.access_mode)
    error_message = "access_mode must be exactly \"Enforced\", \"Learning\" or \"Audit\" -- compared CASE-SENSITIVELY, so \"enforced\" is rejected. \"Enforced\" IS THE RESTRICTIVE CHOICE: it makes the profile's access rules binding. \"Learning\" evaluates and logs while falling back to the resource's own firewall, which Microsoft describes as a transitional step only. Note that Microsoft's documentation now calls Learning mode \"Transition\", but the provider accepts only \"Learning\" at this version."
  }
  validation {
    condition     = var.access_mode == trimspace(var.access_mode)
    error_message = "access_mode must carry no leading or trailing whitespace. The provider matches the value set exactly and main.tf sends it raw, so a padded Enforced is refused there rather than trimmed here."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-EOT
    Optional create/read/update/delete timeouts, for example "30m". All four keys exist - there is a real
    update function, and it is what changes `access_mode` in place. Provider defaults: create 30m, update
    30m, read 5m, delete 30m.

    That update path is the whole reason `access_mode` is worth treating as a dial rather than a
    commitment: `name`, `resource_id` and `network_security_perimeter_profile_id` are all force-new, so the
    association's identity is fixed at creation and its ENFORCEMENT POSTURE is the one thing that moves.

    **NOTHING HERE BOUNDS THE PROPAGATION OF AN ACCESS MODE CHANGE** to the associated resource's data
    plane. The update returns when Azure has accepted the change, which is not the same as traffic being
    evaluated differently - so an apply that moves a resource from `Learning` to `Enforced` completes
    before the enforcement it describes is in effect, and no timeout here waits for that.

    Which matters in the direction people do not expect. Going to `Enforced` too early is visible: things
    break. Going to `Learning` during an incident and assuming the block has lifted the moment the apply
    returns is the quiet one.

    Terraform SILENTLY DISCARDS an undeclared key in an object type, so a typo such as `delete_timeout` is
    dropped without any error - not at validate, not at plan, not in state.
  EOT
  validation {
    condition = var.timeouts == null ? true : alltrue([
      for t in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      t == null ? true : can(regex("^[0-9]+(ns|us|ms|s|m|h)$", t))
    ])
    error_message = "each timeouts value must be a Go duration such as 30m, 90s or 1h. A bare number is not accepted, and neither is a form with a space."
  }
}
