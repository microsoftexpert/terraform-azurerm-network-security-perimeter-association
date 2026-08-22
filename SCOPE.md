# SCOPE — `terraform-azurerm-network-security-perimeter-association`

## Design intent

This is the resource that decides whether a network security perimeter does anything at all. A perimeter, its
profiles and every access rule inside them can be fully configured and enforce nothing; an association places
a PaaS resource under a profile and, through `access_mode`, chooses whether that profile's rules actually
bind.

Two properties set it apart from the rest of the family. `access_mode` is **required and not force-new** — the
only in-place security switch anywhere in the perimeter family, which means a posture can be tightened
without a coverage gap and loosened without a replacement appearing in the plan. And a resource may belong to
only one perimeter at a time: the provider documents that associating one already held by another perimeter
**may appear to succeed in Terraform while not being reflected in Azure**. That is a silent no-op with no
error, and this module cannot detect it — only report that it is possible.

Because `access_mode` is required and security-relevant, this suite's secure-by-default convention cannot
apply: there is no empty call to make safe. The module says so explicitly, validates the value set, and names
`Enforced` as the restrictive choice inside the error message.

## In scope

| Resource | Cardinality |
|---|---|
| `azurerm_network_security_perimeter_association` | single (`this`) |

## Out of scope / consumed by id

| Resource | Why |
|---|---|
| `azurerm_network_security_perimeter_profile` | Consumed by `id`. Its access rules decide what remains reachable; this module cannot read them. |
| `azurerm_network_security_perimeter` | Reached by truncating the profile's Resource ID. |
| `azurerm_network_security_perimeter_access_rule` | The rules that bind once this association is Enforced. Owned elsewhere. |
| The associated PaaS resource | Consumed by `id`. Never read or modified — which is why the module cannot tell whether it is already in another perimeter. |

## Consumes

| Input | Type | Source module |
|---|---|---|
| `network_security_perimeter_profile_id` | `string` | `terraform-azurerm-network-security-perimeter-profile` (`id`) |
| `resource_id` | `string` | any onboarded PaaS resource module (`id`) |
| `access_mode` | `string` | caller — **required, no default** |
| `name` | `string` | caller |
| `timeouts` | `object` (four keys) | caller |

No `tags`, no `location`. Neither this resource nor the profile nor the access rule exposes tags; the
perimeter does.

## 🔑 Required Azure RBAC Roles / Permissions

| Permission | Scope | Why |
|---|---|---|
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/write` | the perimeter | Create the association and change its access mode. |
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/read` | the perimeter | Refresh and plan. |
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/delete` | the perimeter | Destroy — returning the resource to its own firewall. |
| Write on the associated resource | the PaaS resource | Azure links the resource into the perimeter; the operation touches both sides. |
| `Network Contributor` | the perimeter | The built-in role containing the perimeter-side permissions. |

**Write on this resource is the switch that turns a perimeter on and off**, and the plan for doing so is a
single attribute change rather than a replacement. A review that scans for destroys will not see a perimeter
being moved from `Enforced` to `Learning`.

**Enforcement is not additive to the resource's own controls — it replaces them.** Once Enforced, the
profile's rules become the top-level gatekeeper, the resource's allowed-networks settings are bypassed, and
Azure's trusted-service exceptions are no longer honoured. That is a change to how an existing resource is
reached, made by whoever holds perimeter permissions rather than by the resource's owner.

## Azure Prerequisites

- The `Microsoft.Network` resource provider registered.
- An existing perimeter and a profile beneath it — **with the access rules you intend to bind already in
  place**, since an Enforced association against an empty profile denies all public traffic.
- **A PaaS resource that Microsoft has onboarded to network security perimeter.** The provider does not check
  this; the list is Microsoft's, it grows, and several entries are preview.
- **The target must not already belong to another perimeter.** If it does, the apply may silently do nothing.
- Diagnostic settings on the perimeter if you intend to review access logs before enforcing.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The association's Resource ID — under the **perimeter**, though the argument is a profile ID. | imports |
| `name` | The association name. | reporting |
| `network_security_perimeter_profile_id`, `profile_name` | The governing profile. | compositions |
| `network_security_perimeter_id`, `network_security_perimeter_name` | Derived by truncating the profile's ID. | compositions |
| `resource_group_name`, `subscription_id` | The perimeter's location in ARM. | reporting |
| `access_mode` | The posture as configured. | assertions |
| `is_enforced`, `is_learning`, `is_audit` | One flag per mode. | assertions |
| `the_profiles_rules_bind_only_in_enforced_mode` | Constant. **The fact that makes this resource matter.** | review |
| `secure_by_default_cannot_apply_to_this_resource` | Constant. Stated, not skipped. | review |
| `the_access_mode_can_be_loosened_by_an_in_place_update` | Constant. The review blind spot. | review |
| `microsoft_calls_learning_mode_transition_but_the_provider_does_not` | Constant. The naming divergence. | review |
| `the_apply_can_succeed_without_taking_effect` | Constant. **The silent no-op.** | review |
| `the_module_cannot_detect_an_existing_association_elsewhere` | Constant. Why it cannot be prevented here. | review |
| `verify_this_association_in_azure_rather_than_in_state` | Constant. The operational instruction. | operations |
| `resource_id`, `associated_resource_name`, `associated_resource_type` | What was actually placed inside. | assertions |
| `the_provider_does_not_check_that_the_target_is_a_supported_service` | Constant. | review |
| `this_module_reports_the_target_type_rather_than_restricting_it` | Constant. The design decision. | review |
| `associated_resource_group_name`, `associated_subscription_id`, `associated_is_in_the_perimeters_subscription` | Where the target lives. | review |
| `enforced_mode_bypasses_the_resources_own_firewall` | Constant. | review |
| `enforced_mode_does_not_honour_trusted_service_exceptions` | Constant. The day-one breakage. | review |
| `intra_perimeter_traffic_is_always_permitted` | Constant. Membership is itself an access decision. | review |
| `private_endpoint_traffic_is_never_subject_to_the_perimeter` | Constant. | review |
| `the_module_cannot_see_which_rules_the_profile_contains` | Constant. Why Enforced is consequential. | review |
| `name_exceeds_the_documented_length_limit` | The pattern-versus-message discrepancy. | review |
| `force_new_fields`, `fields_that_can_change_after_creation`, `fields_azure_returns_on_read` | The change surface. | review |
| `replacing_this_removes_the_resource_from_the_perimeter_in_between` | Constant. | operations |
| `destroying_this_returns_control_to_the_resources_own_firewall` | Constant. | operations |

No secret is accepted or emitted.

## Provider gotchas

Verified in the provider source at the pinned version, not inferred from the schema.

- 🔴 **The apply can succeed without taking effect.** A resource may be in only one perimeter; associating one
  already held elsewhere is documented as appearing to succeed in Terraform while not being reflected in
  Azure. No error, and this module cannot detect it.
- 🔴 **`access_mode` is required and NOT force-new** — the only in-place security switch in the family. It can
  be loosened with a plan showing a single attribute change.
- 🔴 **The provider accepts any well-formed Resource ID as the target.** It does not check that the type is a
  service onboarded to network security perimeter. Reported, not restricted.
- 🔴 **`Audit` is in the provider's enum and Microsoft's current public access-mode documentation describes
  only Transition (formerly Learning) and Enforced.** The module passes it through without inventing a
  meaning.
- ⚠️ **Microsoft now calls Learning mode "Transition"; the provider accepts only `Learning`.** Writing
  `Transition` is rejected offline, with the legal values named.
- ⚠️ **The Resource ID hangs off the perimeter**, not the profile, despite the argument being a profile ID.
- ⚠️ **The name pattern does not enforce the 80-character limit its message describes** for an
  all-alphanumeric name — the same discrepancy as the profile and access rule, and the opposite of the network
  manager family's genuinely bounded pattern. Both verified offline against the same string.
- ⚠️ **The import guard is conditional on a caller-side provider feature** — with it enabled, an apply can
  silently change the access mode of an existing association.

## Design decisions

- **Secure-by-default is declared inapplicable rather than silently omitted.** `access_mode` is required, so
  there is no empty call to make safe. The module validates the set and names `Enforced` in the error message,
  which is this suite's stated compensation when the provider forces the choice on the caller.
- **The silent no-op is emitted in three outputs, one of which is an instruction.** It cannot be prevented
  here, so the module tells the reader to verify membership in Azure rather than trusting state — the one
  resource in this family where a green apply may genuinely mean nothing happened.
- **The target's type is reported, never restricted.** The onboarded-service list is Microsoft's and grows; a
  fixed allow-list would reject a service the day it became supported and, because a failed validation blocks
  destroy, would strand existing users.
- **One flag per access mode**, so a caller asserts on the posture rather than comparing strings — and so
  `Audit`, whose meaning is undocumented, is visible rather than lumped in with the others.
- **Identity is parsed by counting back from the end of the Resource ID**, and the perimeter's ID is derived
  by truncating the profile's, so the caller supplies one ID rather than two that could disagree.
