# Checks that invalid or costly configurations fail at plan time, before anything is created.
mock_provider "google" {}

variables {
  project_id = "tirth-lab-test"
}

run "rejects_invalid_project_id" {
  command = plan

  variables {
    project_id = "My_Project"
  }

  expect_failures = [var.project_id]
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}

run "rejects_invalid_cidr" {
  command = plan

  variables {
    subnet_cidr = "10.10.0.0/40"
  }

  expect_failures = [var.subnet_cidr]
}

run "rejects_invalid_labels" {
  command = plan

  variables {
    extra_labels = { Owner = "Tirth B" }
  }

  expect_failures = [var.extra_labels]
}

run "rejects_zone_outside_region" {
  command = plan

  variables {
    region = "us-central1"
    zone   = "us-east1-b"
  }

  expect_failures = [terraform_data.location_guardrail]
}

run "rejects_paid_machine_type" {
  command = plan

  variables {
    machine_type = "e2-standard-4"
  }

  expect_failures = [terraform_data.cost_guardrail]
}

run "rejects_region_outside_free_tier" {
  command = plan

  variables {
    region = "europe-west1"
    zone   = "europe-west1-b"
  }

  expect_failures = [terraform_data.cost_guardrail]
}

run "rejects_large_or_ssd_disk" {
  command = plan

  variables {
    boot_disk_size_gb = 50
    boot_disk_type    = "pd-ssd"
  }

  expect_failures = [terraform_data.cost_guardrail]
}

run "allows_paid_setup_when_opted_out" {
  command = plan

  variables {
    machine_type        = "e2-small"
    o_enforce_free_tier = false
  }

  assert {
    condition     = output.cost_summary.machine_type == "e2-small"
    error_message = "Opting out of the free-tier guard must allow other machine types."
  }
}
