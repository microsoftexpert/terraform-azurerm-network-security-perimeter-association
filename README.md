# ☁️ Azure **Network Security Perimeter Association** Terraform Module

> The resource that decides whether a perimeter does anything — and the one where a successful apply can genuinely mean nothing happened. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?style=flat-square&logo=terraform)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?style=flat-square&logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB?style=flat-square)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5?style=flat-square)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32?style=flat-square)](#)
[![Risk](https://img.shields.io/badge/risk-apply%20may%20be%20a%20no--op-004578?style=flat-square)](#)

---

## 🧩 Overview

- 🔀 Places a PaaS resource under a perimeter profile and, through `access_mode`, decides whether that profile's access rules actually bind.
- 🎚️ `access_mode` is **required and not force-new** — the only in-place security switch in the whole network security perimeter family.
- ⚠️ **The apply can succeed without taking effect.** A resource may be in only one perimeter; associating one already held elsewhere is documented as appearing to succeed while not being reflected in Azure.
- 🚫 **Secure-by-default cannot apply** — the provider makes the posture required, so there is no empty call to make safe. Stated explicitly, with `Enforced` named in the error message.
- 📛 Microsoft now calls Learning mode **"Transition"**; the provider still accepts only `Learning`.
- 🔍 Accepts **any** well-formed Resource ID as the target — the type is reported, never restricted.

> 💡 **Why it matters:** everything else in this family is preparation. A perimeter, its profiles and every access rule in them can be fully configured and enforce nothing until an association is `Enforced`. This is the switch — and it is also the one resource here where Terraform state is not evidence that anything exists in Azure.

---

## ❤️ Support this project

If this module saves you time:

- ⭐ **Star the repository** — it helps others find it.
- 💼 **Connect on LinkedIn** — [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee** — [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  NSP["azurerm_network_security_perimeter"]
  PROF["profile<br/>holds the access rules"]
  RULE["access rules<br/>decide what stays reachable"]
  THIS["THIS MODULE<br/>resource association<br/>CARRIES THE ACCESS MODE"]
  PAAS["a PaaS resource<br/>storage, Key Vault, SQL"]
  FW["the resource's OWN firewall<br/>BYPASSED once Enforced"]
  OTHER["another perimeter<br/>if the resource is already in one,<br/>THE APPLY SILENTLY DOES NOTHING"]

  NSP -->|"contains"| PROF
  PROF -->|"profile id"| RULE
  PROF -->|"network_security_perimeter_profile_id"| THIS
  PAAS -->|"resource_id"| THIS
  THIS -->|"Enforced binds the rules"| PAAS
  THIS -.->|"Learning falls back to"| FW
  OTHER -.->|"one perimeter per resource"| PAAS

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff
  classDef keystone fill:#004578,stroke:#002B44,color:#ffffff
  classDef other fill:#F0F3F7,stroke:#B8C4D0,color:#1B1B1B
  class THIS me
  class PROF keystone
  class NSP,RULE,PAAS,FW,OTHER other
```

The node on the right is the one to read twice. One perimeter per resource is a hard rule, and breaking it is
not an error.

---

## 🧬 What this module builds

```mermaid
flowchart TB
  IN1["var.name"]
  IN2["var.network_security_perimeter_profile_id"]
  IN3["var.resource_id<br/>ANY well-formed ARM id"]
  IN4["var.access_mode<br/>REQUIRED and NOT force-new"]
  R["azurerm_network_security_perimeter_association.this"]
  O1["id - under the PERIMETER"]
  O2["is_enforced / is_learning / is_audit"]
  O3["the_apply_can_succeed<br/>_without_taking_effect"]
  O4["associated_resource_type<br/>reported, not restricted"]
  O5["secure_by_default_cannot<br/>_apply_to_this_resource"]

  IN1 --> R
  IN2 --> R
  IN3 --> R
  IN4 --> R
  R --> O1
  IN4 --> O2
  R --> O3
  IN3 --> O4
  IN4 --> O5

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff
  classDef io fill:#F0F3F7,stroke:#B8C4D0,color:#1B1B1B
  class R me
  class IN1,IN2,IN3,IN4,O1,O2,O3,O4,O5 io
```

**Resource inventory**

| Resource | Count | Note |
|---|---|---|
| `azurerm_network_security_perimeter_association` | 1 (`this`) | Four arguments; three force-new, one in-place. |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None in this module** — the caller configures the provider, its authentication, and its mandatory `features {}` block. |

**Schema notes that bite**

- 🔴 **The apply can succeed without taking effect.** A resource may be in only one perimeter; the provider
  documents that associating one already held elsewhere may appear to succeed in Terraform and not be
  reflected in Azure. No error, and this module cannot detect it.
- 🔴 **`access_mode` is required and NOT force-new** — the only in-place security switch in the family, so it
  can be loosened with a plan showing a single attribute change.
- 🔴 **The provider accepts any well-formed Resource ID as the target** and does not check that the type is a
  service onboarded to network security perimeter.
- 🔴 **`Audit` is in the provider's enum** and Microsoft's current public access-mode documentation describes
  only Transition (formerly Learning) and Enforced. The module passes it through without inventing a meaning.
- ⚠️ **Microsoft now calls Learning mode "Transition"; the provider accepts only `Learning`.** Writing
  `Transition` is rejected offline.
- ⚠️ **The Resource ID hangs off the perimeter**, not the profile, despite the argument being a profile ID.
- ⚠️ **The name pattern does not enforce the 80-character limit its message describes** for an
  all-alphanumeric name — the same discrepancy as the profile and access rule, and the opposite of the network
  manager family's genuinely bounded pattern.
- ⚠️ **The import guard is conditional on a caller-side provider feature.**

---

## 🔑 Required Azure RBAC Roles / Permissions

| Permission | Scope | Why |
|---|---|---|
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/write` | the perimeter | Create, and change the access mode. |
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/read` | the perimeter | Refresh and plan. |
| `Microsoft.Network/networkSecurityPerimeters/resourceAssociations/delete` | the perimeter | Destroy — returning the resource to its own firewall. |
| Write on the associated resource | the PaaS resource | Azure links the resource in; the operation touches both sides. |
| `Network Contributor` | the perimeter | The built-in role containing the perimeter-side permissions. |

> 🔒 **This permission turns a perimeter on and off, and the plan for doing so is one attribute change.** A
> review that scans for destroys will not notice a move from `Enforced` to `Learning`. Note also that
> enforcement is not additive: it replaces the resource's own network controls, and that change is made by
> whoever holds perimeter permissions rather than by the resource's owner.

---

## Azure Prerequisites

- `Microsoft.Network` registered.
- An existing perimeter and a profile beneath it — **with the access rules you intend to bind already in
  place**, since an Enforced association against an empty profile denies all public traffic.
- **A PaaS resource Microsoft has onboarded to network security perimeter.** The provider does not check this.
- **The target must not already belong to another perimeter**, or the apply may silently do nothing.
- Diagnostic settings on the perimeter, if you intend to review access logs before enforcing.

---

## 📁 Module Structure

```
terraform-azurerm-network-security-perimeter-association/
├── providers.tf    # required_version + the pinned azurerm; no provider block
├── variables.tf    # five inputs, four validations
├── main.tf         # locals parsing both identities and the posture flags
├── outputs.tf      # 44 outputs, led by the posture and the silent no-op
├── README.md       # this file
├── SCOPE.md        # the cross-module contract
├── LICENSE         # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-perimeter-eastus/providers/Microsoft.Network/networkSecurityPerimeters/nsp-corp/profiles/defaultProfile"
  resource_id                           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-workload-eastus/providers/Microsoft.Storage/storageAccounts/stappdata"
  access_mode                           = "Learning"
}
```

> ⚠️ `access_mode` has no default and never will — the provider makes it required. `Learning` is shown here
> because Microsoft's guidance is to observe before enforcing, **not** because it is the safe choice: it falls
> back to the resource's own firewall.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source |
|---|---|---|
| `network_security_perimeter_profile_id` | `string` | `terraform-azurerm-network-security-perimeter-profile` (`id`) |
| `resource_id` | `string` | any onboarded PaaS resource module (`id`) |
| `access_mode` | `string` | caller — required |
| `name`, `timeouts` | — | caller |

**Emits**

| Output | Description |
|---|---|
| `id` | The association's Resource ID, under the perimeter. |
| `access_mode`, `is_enforced`, `is_learning`, `is_audit` | The posture, and one flag per mode. |
| `associated_resource_type` | What was actually placed inside the perimeter. |
| `the_apply_can_succeed_without_taking_effect` | The fact to read before trusting state. |
| `fields_that_can_change_after_creation` | `access_mode` only. |

---

## 📚 Example Library

<details><summary><strong>1 · Starting in Learning mode</strong></summary>

```hcl
module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = var.profile_id
  resource_id                           = var.storage_account_id
  access_mode                           = "Learning"
}
```

> ⚠️ Learning evaluates and logs while **falling back to the resource's own firewall**. Microsoft describes it
> as a transitional step only, warning that unsecured resources can be exploited to exfiltrate data.

</details>

<details><summary><strong>2 · Enforcing, which is the only mode that binds</strong></summary>

```hcl
module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = var.profile_id
  resource_id                           = var.storage_account_id
  access_mode                           = "Enforced"
}

check "perimeter_actually_binds" {
  assert {
    condition     = module.association.is_enforced
    error_message = "The association is not Enforced, so the profile's access rules do not bind and the resource is still governed by its own firewall."
  }
}
```

> 🔒 Assert on `is_enforced`, not on the association existing. Everything else in the family is preparation.

</details>

<details><summary><strong>3 · Verifying in Azure, not in state</strong></summary>

```hcl
output "read_before_trusting_this" {
  value = {
    may_be_a_no_op   = module.association.the_apply_can_succeed_without_taking_effect
    cannot_detect_it = module.association.the_module_cannot_detect_an_existing_association_elsewhere
    instruction      = module.association.verify_this_association_in_azure_rather_than_in_state
  }
}
```

> 🔒 A resource belongs to one perimeter at a time. If the target is already in another, the apply completes,
> state records an association, and Azure has none. Confirm membership in the portal or CLI after the first
> apply.

</details>

<details><summary><strong>4 · Tightening in place, with no coverage gap</strong></summary>

```hcl
variable "perimeter_access_mode" {
  type        = string
  description = "Set to Enforced once the access logs show nothing legitimate would be denied."
  default     = "Learning"
}

module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = var.profile_id
  resource_id                           = var.storage_account_id
  access_mode                           = var.perimeter_access_mode
}
```

> 💡 `access_mode` is not force-new, so moving from Learning to Enforced is an in-place update. The resource
> never leaves the perimeter in between — which is exactly why the same is true in the other direction.

</details>

<details><summary><strong>5 · The review blind spot</strong></summary>

```hcl
output "why_a_destroy_scan_is_not_enough" {
  value = module.association.the_access_mode_can_be_loosened_by_an_in_place_update
}
```

> ⚠️ Switching a perimeter off shows up as a single attribute change, not a replacement or a destroy. If your
> review process looks for destroys, add an assertion on `is_enforced` instead.

</details>

<details><summary><strong>6 · Transition versus Learning</strong></summary>

```hcl
module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = var.profile_id
  resource_id                           = var.storage_account_id

  # access_mode = "Transition"   # <- REJECTED. Microsoft's documentation uses
  #                                    this name; the provider does not.
  access_mode = "Learning"
}
```

> ℹ️ Microsoft renamed Learning mode to **Transition** in its documentation and notes that references to
> "Learning" persist. The provider accepts only `Learning` at this version, and this module rejects
> `Transition` offline with the legal values named.

</details>

<details><summary><strong>7 · Audit mode, reported without invention</strong></summary>

```hcl
output "audit_is_not_enforced" {
  value = {
    mode     = module.association.access_mode
    audit    = module.association.is_audit
    enforced = module.association.is_enforced
  }
}
```

> ℹ️ `Audit` is accepted by the provider, and Microsoft's current public documentation of perimeter access
> modes describes only Transition and Enforced. This module passes it through and reports it rather than
> claiming a behaviour. Treat it as not-Enforced.

</details>

<details><summary><strong>8 · What actually went inside the perimeter</strong></summary>

```hcl
output "target" {
  value = {
    type          = module.association.associated_resource_type
    name          = module.association.associated_resource_name
    same_sub      = module.association.associated_is_in_the_perimeters_subscription
    unchecked     = module.association.the_provider_does_not_check_that_the_target_is_a_supported_service
  }
}
```

> ⚠️ The provider accepts any well-formed Resource ID. `associated_resource_type` is emitted so a reviewer can
> see what was placed inside without decoding an ID by eye.

</details>

<details><summary><strong>9 · Asserting the target is a supported kind</strong></summary>

```hcl
check "target_is_an_onboarded_service" {
  assert {
    condition = contains(
      ["Microsoft.Storage/storageAccounts", "Microsoft.KeyVault/vaults", "Microsoft.Sql/servers"],
      module.association.associated_resource_type
    )
    error_message = "This target is not in the caller's expected set. The provider accepts any well-formed Resource ID and does not check that the service is onboarded to network security perimeter, so an unsupported resource is protected by nothing."
  }
}
```

> 💡 The allow-list belongs **here**, in the caller, not in the module. Microsoft's onboarded-service list
> grows, and a fixed list inside a `validation {}` would reject a service the day it became supported — and
> block `terraform destroy` for anyone already using one.

</details>

<details><summary><strong>10 · Several resources under one profile</strong></summary>

```hcl
locals {
  protected = {
    storage = var.storage_account_id
    vault   = var.key_vault_id
  }
}

module "associations" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"
  for_each = local.protected

  name                                  = "assoc-${each.key}"
  network_security_perimeter_profile_id = var.profile_id
  resource_id                           = each.value
  access_mode                           = "Enforced"
}

output "not_yet_enforced" {
  value = [for k, m in module.associations : k if !m.is_enforced]
}
```

> 💡 The provider takes no lock on the perimeter or the profile, so these are created concurrently. Note that
> putting both in one perimeter also permits traffic **between** them, with no rule written.

</details>

<details><summary><strong>11 · What enforcement changes for the resource</strong></summary>

```hcl
output "enforcement_consequences" {
  value = {
    replaces_firewall  = module.association.enforced_mode_bypasses_the_resources_own_firewall
    no_trusted_service = module.association.enforced_mode_does_not_honour_trusted_service_exceptions
    intra_perimeter    = module.association.intra_perimeter_traffic_is_always_permitted
    private_link       = module.association.private_endpoint_traffic_is_never_subject_to_the_perimeter
  }
}
```

> ⚠️ The middle one is the usual cause of a service breaking on the day a perimeter is enforced: trusted-service
> exceptions stop being honoured, so an Azure service the resource's own firewall trusted is blocked unless a
> perimeter rule permits it.

</details>

<details><summary><strong>12 · Moving a resource to a different profile</strong></summary>

```hcl
output "change_surface" {
  value = {
    force_new = module.association.force_new_fields                      # name, profile, resource
    in_place  = module.association.fields_that_can_change_after_creation # ["access_mode"]
    gap       = module.association.replacing_this_removes_the_resource_from_the_perimeter_in_between
  }
}
```

> ⚠️ Changing the profile is a **replacement**, and between the destroy and the create the resource is outside
> the perimeter and governed by its own firewall. Changing the posture is in-place and has no such gap.

</details>

<details><summary><strong>13 · Importing an existing association</strong></summary>

```hcl
import {
  to = module.association.azurerm_network_security_perimeter_association.this
  id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-perimeter-eastus/providers/Microsoft.Network/networkSecurityPerimeters/nsp-corp/resourceAssociations/assoc-storage"
}
```

> ⚠️ Note the path: `resourceAssociations` under the **perimeter**, not under the profile. Import rather than
> re-create — a caller whose provider block enables the feature that skips the import check could silently
> change an existing association's access mode.

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

# 1. The perimeter -- the boundary, and the only taggable resource here.
module "perimeter" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter.git?ref=v1.0.0"

  name                = "nsp-corp"
  resource_group_name = "rg-perimeter-eastus"
  location            = "eastus"
  tags                = { owner = "platform-networking" }
}

# 2. The profile -- empty means closed.
module "profile" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-profile.git?ref=v1.0.0"

  name                          = "defaultProfile"
  network_security_perimeter_id = module.perimeter.id
}

# 3. An approval. Every rule WIDENS the perimeter.
module "allow_corp" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-access-rule.git?ref=v1.0.0"

  name                                  = "allow-corp-range"
  network_security_perimeter_profile_id = module.profile.id

  rule = {
    direction        = "Inbound"
    address_prefixes = ["203.0.113.0/24"]
  }
}

# 4. THIS MODULE -- the switch. Nothing above binds until this is Enforced.
module "association" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-network-security-perimeter-association.git?ref=v1.0.0"

  name                                  = "assoc-storage"
  network_security_perimeter_profile_id = module.profile.id
  resource_id                           = var.storage_account_id
  access_mode                           = "Enforced"

  # The rule must exist before enforcement, or legitimate traffic is denied
  # the moment this applies. Nothing in the graph orders them otherwise.
  depends_on = [module.allow_corp]
}

output "perimeter_status" {
  description = "Whether the arrangement is real, and what to verify out of band."
  value = {
    profile        = module.profile.id
    inbound_rule   = module.allow_corp.target_count
    target         = module.association.associated_resource_type
    enforced       = module.association.is_enforced
    verify_in_azure = module.association.verify_this_association_in_azure_rather_than_in_state
  }
}
```

> ⚠️ The `depends_on` is deliberate. The association and the access rule both reference the profile but not
> each other, so nothing orders them — and enforcing before the rule exists denies the traffic it was meant to
> permit. And the last output is a reminder, not a check: confirm in Azure that the association actually took.

</details>

---

## 📥 Inputs

| Input | Type | Required | Note |
|---|---|---|---|
| `name` | `string` | ✅ | Force-new. Pattern mirrored; length reported, not enforced. |
| `network_security_perimeter_profile_id` | `string` | ✅ | Force-new. The **profile**, not the perimeter. |
| `resource_id` | `string` | ✅ | Force-new. Any well-formed ARM ID; type reported. |
| `access_mode` | `string` | ✅ | **Not force-new.** `Enforced` \| `Learning` \| `Audit`, case-sensitive. |
| `timeouts` | `object` | — | Four keys. |

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "name" {
  type = string
  # (^[a-zA-Z0-9]+[a-zA-Z0-9_.-]{0,78}[a-zA-Z0-9_]+$)|(^[a-zA-Z0-9]$)
  # Mirrors the provider -- including that it does NOT cap an all-alphanumeric
  # name at 80 despite its message. Length is REPORTED.
}

variable "network_security_perimeter_profile_id" {
  type = string
  # .../networkSecurityPerimeters/<perimeter>/profiles/<profile>
  # Anchored at both ends: passing the PERIMETER is the likeliest mistake.
}

variable "resource_id" {
  type = string
  # Any well-formed /subscriptions/.../providers/... ID -- exactly what the
  # provider checks. The TYPE is REPORTED via associated_resource_type, never
  # restricted: the onboarded-service list is Microsoft's and grows.
}

variable "access_mode" {
  type = string
  # REQUIRED, NOT force-new, CASE-SENSITIVE.
  #   Enforced  -- the restrictive choice; the profile's rules bind
  #   Learning  -- evaluates and logs, FALLS BACK to the resource's firewall
  #   Audit     -- accepted by the provider; undocumented by Microsoft
  # Microsoft's docs call Learning "Transition"; the provider does not accept
  # that spelling.
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

</details>

---

## 🧾 Outputs

| Output | Description | Note |
|---|---|---|
| `id` | The association's Resource ID, under the perimeter. | first |
| `name` | The association name. | |
| `network_security_perimeter_profile_id` / `profile_name` | The governing profile. | |
| `network_security_perimeter_id` / `network_security_perimeter_name` | Derived by truncation. | |
| `resource_group_name` / `subscription_id` | The perimeter's location in ARM. | |
| `access_mode` | The posture as configured. | |
| `is_enforced` / `is_learning` / `is_audit` | One flag per mode. | derived |
| `the_profiles_rules_bind_only_in_enforced_mode` | Why this resource matters. | constant |
| `secure_by_default_cannot_apply_to_this_resource` | Stated, not skipped. | constant |
| `the_access_mode_can_be_loosened_by_an_in_place_update` | The review blind spot. | constant |
| `microsoft_calls_learning_mode_transition_but_the_provider_does_not` | The naming divergence. | constant |
| `the_apply_can_succeed_without_taking_effect` | **The silent no-op.** | constant |
| `the_module_cannot_detect_an_existing_association_elsewhere` | Why it cannot be prevented. | constant |
| `verify_this_association_in_azure_rather_than_in_state` | The operational instruction. | constant |
| `resource_id` / `associated_resource_name` / `associated_resource_type` | What went inside. | derived |
| `the_provider_does_not_check_that_the_target_is_a_supported_service` | The unchecked target. | constant |
| `this_module_reports_the_target_type_rather_than_restricting_it` | The design decision. | constant |
| `associated_resource_group_name` / `associated_subscription_id` / `associated_is_in_the_perimeters_subscription` | Where it lives. | derived |
| `enforced_mode_bypasses_the_resources_own_firewall` | Replaces, not layers. | constant |
| `enforced_mode_does_not_honour_trusted_service_exceptions` | The day-one breakage. | constant |
| `intra_perimeter_traffic_is_always_permitted` | Membership is an access decision. | constant |
| `private_endpoint_traffic_is_never_subject_to_the_perimeter` | Outside the perimeter's reach. | constant |
| `the_module_cannot_see_which_rules_the_profile_contains` | Why Enforced is consequential. | constant |
| `name_exceeds_the_documented_length_limit` | The pattern-versus-message discrepancy. | derived |
| `force_new_fields` | Everything but `access_mode`. | list |
| `fields_that_can_change_after_creation` | `access_mode` only. | list |
| `fields_azure_returns_on_read` | `access_mode` — so an out-of-band change **is** detected as drift. | list |
| `replacing_this_removes_the_resource_from_the_perimeter_in_between` | The membership gap. | constant |
| `destroying_this_returns_control_to_the_resources_own_firewall` | Whether that loosens depends on those settings. | constant |
| `the_import_guard_can_be_switched_off_by_the_caller` | A provider `features {}` flag. | constant |
| `lifecycle_prevent_destroy_is_not_available_to_a_module_caller` | Use a management lock. | constant |
| `this_is_a_real_azure_resource_not_a_composite` | Real ID, real delete. | constant |
| `the_provider_takes_no_lock_on_the_perimeter_or_the_profile` | Concurrent associations are safe. | constant |
| `this_resource_supports_no_azure_resource_tags` | Tag the perimeter instead. | constant |
| `no_secret_is_accepted_or_emitted_by_this_module` | Nothing sensitive here. | constant |

No output is sensitive.

---

## 🧠 Architecture Notes

**This is the switch, and everything else in the family is preparation.** A perimeter, its profiles and every
access rule inside them can be complete and correct while enforcing nothing. Only an association in `Enforced`
mode makes the profile's rules bind; in any other mode the resource is still governed by its own firewall.
That is why the module emits one flag per access mode rather than expecting callers to compare strings, and
why the `check` block in example 2 asserts on `is_enforced` rather than on the association existing.

**Secure-by-default genuinely cannot apply here, so the module says so.** This suite's convention is that an
empty call produces the safe resource and every relaxation is typed by the caller. The provider makes
`access_mode` required, so there is no empty call and no default to make safe — the posture is chosen every
time. The compensations this suite prescribes for that case are all present: the value set is validated, the
restrictive value is named inside the error message, and the situation is emitted as a constant rather than
left as a missing hardening table.

**The apply can succeed without doing anything, and no module can fix that.** A resource may belong to only
one perimeter at a time. The provider documents that associating one already held by another perimeter may
appear to succeed in Terraform while not being reflected in Azure — the apply completes, state records an
association, and Azure has none. This module receives a Resource ID and cannot read the target, so it cannot
detect the condition. It emits three outputs instead, the last of which is an instruction: verify membership
in Azure rather than trusting state. This is the one resource in the family where a green apply may genuinely
mean nothing happened.

**The one in-place security switch cuts both ways.** Because `access_mode` is not force-new, tightening from
Learning to Enforced is an in-place update with no gap in coverage — the resource never leaves the perimeter.
The same property makes loosening quiet: a plan shows one attribute changing rather than a replacement or a
destroy, so a review process that scans for destructive operations will not see a perimeter being switched
off. `fields_azure_returns_on_read` contains `access_mode`, which at least means an out-of-band change is
detected as drift.

**The target's type is reported rather than restricted, and the allow-list belongs to the caller.** The
provider validates `resource_id` only as a well-formed Azure Resource ID; it does not check that the type is a
service Microsoft has onboarded to network security perimeter. Enforcing a list here would reject a service
the day it became supported, and because a failed `validation {}` blocks `terraform destroy`, would strand
anyone already using one. The module emits `associated_resource_type` so a caller can assert on it in a
`check` block, where the list can be maintained without a module release.

---

## 🧱 Design Principles

| Concern | This module's position | Opt-out |
|---|---|---|
| Secure by default | **Cannot apply** — `access_mode` is required and security-relevant. Declared explicitly; the set is validated and `Enforced` is named in the error message. | — |
| Undetectable failures | The silent no-op is emitted in three outputs, one of them an instruction to verify in Azure. | — |
| Rejecting legal input | The target's type is reported; the allow-list belongs in a caller `check` block. | — |
| Undocumented enum values | `Audit` is passed through and reported without a claimed meaning. | — |
| Naming divergence | `Transition` is rejected with the legal values named, because the provider does not accept it. | — |
| Secrets | None accepted, none emitted. | — |
| Destroy protection | `lifecycle` is unavailable to a module caller; a `CanNotDelete` lock prevents deletion, not replacement. | — |
| Resource IDs | Anchored at both ends for the profile; the target is checked only as the provider checks it. | — |

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the source at `?ref=v1.0.0`, never a branch. This module is plan-only; a human applies from CI.

---

## 🧪 Testing

`terraform validate` and `terraform fmt -check` cover the module's structure. **The three stages are
not interchangeable**, and this module's checks sit in two of them:

- **The provider's own `ValidateFunc`s fire at `terraform validate`** where values are literals: the
  name pattern, `azure.ValidateResourceID` on `resource_id`, `ValidateProfileID` on the profile, and
  the closed access-mode set.
- **This module's eleven `validation {}` blocks fire at `plan`** when the module is called from a
  configuration — not at `validate`. Neither needs credentials.

The eleven mirror the four provider rules and add six the provider does not have: that `resource_id`
is not the profile it is being associated *to*, that it is not a perimeter, that the profile ID is the
profile itself rather than one of its children, and that `name`, `access_mode` and `resource_id` carry
no padding. Plus a Go-duration check on every `timeouts` value.

`terraform console` against a root module is the harness that actually exercises them, because `validate` on a
*calling* configuration does not fire them. Terraform also skips a validation whose referenced variable has
already failed, so a short error list is not evidence a check is missing.

Several things are worth testing in the **accepting** direction, and three of them were verified against
the provider directly rather than reasoned about:

- **An 81-character all-alphanumeric name is ACCEPTED**, despite the provider's own error message saying
  1–80. Confirmed by driving a literal through `terraform validate`. This module reports the length
  rather than refusing it, so a later "tightening" to match the message would refuse names Azure allows.
- **`Audit` is a real member of the access-mode set.** `PossibleValuesForAssociationAccessMode()`
  returns `Audit`, `Enforced` and `Learning`; confirmed by literal. (A grep of the constant
  declarations alone finds only two of the three — the `PossibleValuesFor…` function is the authority.)
- **A well-formed Resource ID of a service that is not onboarded is accepted** by both the provider and
  this module — if it is ever refused, the module has become stricter than the provider.

Rejecting `Transition` is worth its own case, since it is the mistake Microsoft's own documentation
invites. And `resource_id` set to the association's own profile ID must be **refused here** — the
provider accepts it, verified by literal, so this check is doing work nothing else does.

What no offline check can reach: whether the perimeter, profile or target exist, whether the target is already
in another perimeter, and whether the access mode has taken effect. The last two are the reason this module
tells you to verify in Azure.

---

## 💬 Example Output

```
id                       = "/subscriptions/00000000-.../networkSecurityPerimeters/nsp-corp/resourceAssociations/assoc-storage"
name                     = "assoc-storage"
profile_name             = "defaultProfile"
network_security_perimeter_name = "nsp-corp"
access_mode              = "Enforced"
is_enforced              = true
is_learning              = false
is_audit                 = false
associated_resource_type = "Microsoft.Storage/storageAccounts"
associated_resource_name = "stappdata"
associated_is_in_the_perimeters_subscription = true
force_new_fields         = ["name", "network_security_perimeter_profile_id", "resource_id"]
fields_that_can_change_after_creation = ["access_mode"]
the_apply_can_succeed_without_taking_effect = true
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| The apply succeeded but Azure shows no association | The target already belongs to another perimeter — a documented silent no-op. | Remove it from the other perimeter first, then recreate. Verify membership in the portal or CLI. |
| The perimeter's rules are configured but nothing is blocked | The access mode is not `Enforced`. | Set `access_mode = "Enforced"`. Learning falls back to the resource's own firewall. |
| `access_mode = "Transition"` fails validation | Microsoft's documentation uses that name; the provider accepts only `Learning`. | Use `Learning`. |
| `access_mode = "enforced"` fails | The value is compared case-sensitively. | Use `Enforced`. |
| An Azure service stopped working the moment this was enforced | Trusted-service exceptions are not honoured in Enforced mode. | Add a perimeter access rule — a subscription rule inbound, an FQDN rule outbound — or use a private endpoint. |
| The resource's own firewall rules appear ignored | In Enforced mode the perimeter bypasses them. | Expected. Express the intent as perimeter access rules, or remove the association. |
| Everything is denied immediately after enforcing | The profile has no access rules, and an empty profile denies all public traffic. | Add the rules first, then enforce — see the `depends_on` in example 14. |
| Nobody noticed the perimeter being switched off | `access_mode` is not force-new, so loosening is an in-place update rather than a destroy. | Assert on `is_enforced` in a `check` block rather than reviewing for destroys. |
| An unsupported resource was associated and is protected by nothing | The provider accepts any well-formed Resource ID. | Assert on `associated_resource_type` against your own list, as in example 9. |
| Changing the profile plans a destroy and create | The profile reference is force-new. | Expected — and note the resource is outside the perimeter in between. |

---

## 🔗 Related Docs

- [`azurerm_network_security_perimeter_association`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_perimeter_association)
- [What is a network security perimeter?](https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts)
- [Transition to a network security perimeter in Azure](https://learn.microsoft.com/azure/private-link/network-security-perimeter-transition)
- [Diagnostic logs for Network Security Perimeter](https://learn.microsoft.com/azure/private-link/network-security-perimeter-diagnostic-logs)
- Sibling modules: `terraform-azurerm-network-security-perimeter`,
  `terraform-azurerm-network-security-perimeter-profile`,
  `terraform-azurerm-network-security-perimeter-access-rule`
- This module's [`SCOPE.md`](./SCOPE.md)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
