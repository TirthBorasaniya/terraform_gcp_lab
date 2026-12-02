# Runs offline: the Google provider is mocked, so no credentials or project are needed.
mock_provider "google" {}

variables {
  project_id = "tirth-lab-test"
}

run "state_bucket_is_versioned_and_private" {
  command = plan

  assert {
    condition     = output.versioning_enabled == true
    error_message = "State bucket must keep versions."
  }

  assert {
    condition     = output.public_access_prevention == "enforced"
    error_message = "State bucket must block public access."
  }

  assert {
    condition     = google_storage_bucket.state.uniform_bucket_level_access == true
    error_message = "State bucket must use uniform bucket-level access."
  }
}

run "rejects_invalid_project_id" {
  command = plan

  variables {
    project_id = "Not_A_Project"
  }

  expect_failures = [var.project_id]
}
