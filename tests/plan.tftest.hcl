# Plans the whole stack against a mocked Google provider: no credentials, project, or cost.
# Checks that the defaults are secure and stay in the free tier.
mock_provider "google" {}

variables {
  project_id = "tirth-lab-test"
}

run "defaults_stay_in_free_tier" {
  command = plan

  assert {
    condition     = output.cost_summary.machine_type == "e2-micro"
    error_message = "Default machine type must be the free-tier e2-micro."
  }

  assert {
    condition     = output.cost_summary.boot_disk_gb <= 30 && output.cost_summary.boot_disk_type == "pd-standard"
    error_message = "Default boot disk must be standard and at most 30 GB."
  }
}

run "vm_has_no_external_ip_and_is_hardened" {
  command = plan

  assert {
    condition     = output.security_summary.vm_external_ips == 0
    error_message = "VM must not have an external IP."
  }

  assert {
    condition     = output.security_summary.vm_secure_boot == true
    error_message = "VM must use Shielded VM secure boot."
  }

  assert {
    condition     = output.security_summary.vm_oslogin == true
    error_message = "VM must enforce OS Login."
  }
}

run "bucket_is_private_versioned_and_expires_objects" {
  command = plan

  assert {
    condition     = output.security_summary.bucket_uniform_access == true
    error_message = "Bucket must use uniform bucket-level access."
  }

  assert {
    condition     = output.security_summary.bucket_public_access == "enforced"
    error_message = "Bucket must block public access."
  }

  assert {
    condition     = output.security_summary.bucket_versioning == true
    error_message = "Bucket must keep object versions."
  }

  assert {
    condition     = output.security_summary.bucket_lifecycle_rules == 2
    error_message = "Bucket must expire old objects and old versions."
  }
}

run "network_is_private_and_ssh_only_through_iap" {
  command = plan

  assert {
    condition     = output.security_summary.vpc_auto_subnets == false
    error_message = "VPC must use a custom subnet, not auto-created ones."
  }

  assert {
    condition     = output.security_summary.subnet_private_google_api == true
    error_message = "Subnet needs Private Google Access so the VM can reach Cloud Storage without an external IP."
  }

  assert {
    condition = (
      length(output.security_summary.ssh_allowed_source_ranges) == 1 &&
      contains(output.security_summary.ssh_allowed_source_ranges, "35.235.240.0/20")
    )
    error_message = "SSH must only be allowed from the IAP range."
  }
}

run "vm_identity_is_least_privilege" {
  command = plan

  assert {
    condition     = output.security_summary.vm_service_account_role == "roles/storage.objectCreator"
    error_message = "VM service account must only be able to create objects."
  }
}

run "labels_are_applied" {
  command = plan

  variables {
    environment  = "staging"
    extra_labels = { owner = "tirth" }
  }

  assert {
    condition = (
      output.common_labels["environment"] == "staging" &&
      output.common_labels["managed_by"] == "terraform" &&
      output.common_labels["lab"] == "ie7374-terraform" &&
      output.common_labels["owner"] == "tirth"
    )
    error_message = "Every resource must carry the environment, managed_by, lab, and extra labels."
  }
}

run "ssh_rule_can_be_disabled" {
  command = plan

  variables {
    o_allow_iap_ssh = false
  }

  assert {
    condition     = length(output.security_summary.ssh_allowed_source_ranges) == 0
    error_message = "No SSH rule should exist when o_allow_iap_ssh is false."
  }
}
