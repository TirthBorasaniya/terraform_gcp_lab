# Terraform Lab: Secure, Tested, Free-Tier Infrastructure on GCP

Author: Tirth Borasaniya, IE-7374 MLOps

Based on `Labs/Terraform_Labs/GCP/Lab1_Beginner` from the IE-7374 MLOps course repository. The original lab is a single `main.tf` that creates a VM and a bucket with hard-coded values, a service account key file with the Editor role, and local state. This version keeps the same idea, a VM and a bucket managed as code, and rebuilds how the infrastructure is written, secured, stored, checked, and tested: reusable modules, validated variables, remote state, least-privilege access, free-tier guardrails, and tests that run without a cloud account.

Original lab: https://github.com/raminmohammadi/MLOps/tree/main/Labs/Terraform_Labs/GCP/Lab1_Beginner

**Contents:** [Summary](#summary-original-vs-this-version) · [Changes to the core concept](#changes-to-the-core-concept) · [Bugs fixed](#bugs-fixed-from-the-original-lab) · [Cost](#cost) · [Prerequisites](#prerequisites) · [Run the checks locally](#run-the-checks-locally-no-gcp-needed) · [Deploy to GCP](#deploy-to-gcp) · [What a successful run looks like](#what-a-successful-run-looks-like) · [Tear down](#tear-down) · [Troubleshooting](#troubleshooting) · [Results](#results) · [Project structure](#project-structure)

## Summary: original vs this version

| Area | Original lab | This version |
| --- | --- | --- |
| Structure | One `main.tf` with hard-coded project, zone, and bucket name | Root stack composed of `network`, `storage_bucket`, and `compute_vm` modules, with validated variables and outputs |
| Versions | No `terraform` block; any provider version | Terraform and provider versions pinned |
| State | Local `terraform.tfstate`, nothing keeping it out of git | Remote state in a versioned GCS bucket created by a separate bootstrap stack, with locking |
| Credentials | Downloaded service account key with the Editor role | Your own login through Application Default Credentials; no key files |
| VM | `f1-micro` (not free tier), default service account, default network | `e2-micro` (free tier), dedicated service account, own VPC, no external IP, Shielded VM, OS Login, SSH only through IAP |
| Bucket | Name collides globally; no access controls | Random suffix, public access blocked, IAM-only access, versioning, lifecycle expiry |
| Cost control | Claims `f1-micro` is free | Plans fail if the VM or its location would leave the free tier, unless explicitly allowed |
| Proof it works | Look in the console | The VM writes a heartbeat to the bucket at boot; `scripts/verify.sh` checks it and every security setting |
| Testing | None | `terraform test` with a mocked Google provider, plus `fmt`, `validate`, `tflint`, and `shellcheck`, in CI with no credentials |
| Teardown | `terraform destroy` | Ordered teardown and `scripts/check_clean.sh` to confirm nothing billable is left |

## How it works

```mermaid
flowchart TB
    subgraph bootstrap[bootstrap stack, local state]
        SB[(State bucket: versioned, private)]
    end
    subgraph root[root stack, state in the state bucket]
        API[Enable compute, iam, storage APIs]
        NET[network module: VPC, subnet with Private Google Access, IAP-only SSH rule]
        BKT[storage_bucket module: private, versioned, lifecycle rules]
        SA[VM service account]
        IAM[objectCreator on the data bucket only]
        VM[compute_vm module: e2-micro, no external IP, Shielded VM]
        GR[Guardrails: zone in region, free tier]
    end
    SB -. stores state of .-> root
    API --> NET & BKT & SA
    SA --> IAM --> VM
    NET --> VM
    BKT --> IAM
    VM -- startup script writes heartbeat through Private Google Access --> BKT
```

## Changes to the core concept

The lab's core concept is managing infrastructure as code with Terraform. Every change below is in the Terraform code or in how it is run.

### 1. Reusable modules with validated inputs (`modules/`, `variables.tf`, `outputs.tf`)
- Three modules, each with its own variables, outputs, and version constraints: `network`, `storage_bucket`, and `compute_vm`. The root stack composes them.
- Every setting is a variable with a description and a type, and most have validation: the project ID format, the environment (`dev`, `staging`, `prod`), the name prefix, the CIDR range, disk size and type, lifecycle days, and label format.
- Outputs give everything needed after deployment: names, the internal IP, the bucket URL, an IAP SSH command, and summaries of the security and cost settings.
- Common labels (`environment`, `managed_by`, `lab`, plus any extras) are applied to every resource through the provider's `default_labels`.

### 2. Remote state with a bootstrap stack (`bootstrap/`, `versions.tf`)
- A small bootstrap stack creates a versioned, private GCS bucket for state. It keeps its own state locally, since it cannot store its state in a bucket it has not created yet.
- The root stack stores its state in that bucket through the `gcs` backend, configured at `terraform init` with `backend.hcl`. The backend locks state during plan and apply, and versioning keeps every earlier state for recovery.
- State files, variable files, and backend settings are excluded from git.

### 3. Least-privilege, private-by-default infrastructure (`main.tf`, `modules/`)
- **Credentials:** Terraform uses your own login through Application Default Credentials; no service account key is created or downloaded.
- **VM identity:** a dedicated service account with exactly one permission, creating objects in the lab bucket, instead of the default compute service account.
- **Network:** a custom VPC instead of the default network (which allows SSH and RDP from anywhere). The VM has no external IP; the only inbound rule allows SSH from Google's Identity-Aware Proxy range.
- **VM hardening:** Shielded VM (secure boot, vTPM, integrity monitoring), OS Login enforced, project-wide SSH keys blocked.
- **Bucket:** public access prevention enforced, uniform bucket-level access (IAM only), versioning, and lifecycle rules that delete objects after 30 days and keep at most 3 older versions.

### 4. Guardrails that fail the plan, not the bill (`main.tf`, `locals.tf`)
- A precondition checks that the zone belongs to the region.
- A cost guardrail fails the plan unless the VM is an `e2-micro` with a standard disk of at most 30 GB in `us-west1`, `us-central1`, or `us-east1`: the GCP free tier. Setting `o_enforce_free_tier = false` allows other sizes on purpose.
- Both run during `terraform plan`, before anything is created.

### 5. An end-to-end check that the wiring works (`templates/startup.sh.tftpl`, `scripts/verify.sh`)
- At every boot, the VM's startup script writes a small JSON heartbeat to the bucket. With no external IP, the upload goes through Private Google Access, authenticated as the VM's service account. It only succeeds if the network, the service account, and the IAM binding are all correct.
- `scripts/verify.sh` reads the Terraform outputs and checks the live resources: the VM is running, is an `e2-micro`, has no external IP, has secure boot, and runs as the dedicated service account; the bucket blocks public access and uses uniform access; and a heartbeat arrives.

### 6. Tests that need no cloud account (`tests/`, `bootstrap/tests/`, `.github/workflows/ci.yml`)
- `terraform test` plans the whole stack against a mocked Google provider. Tests assert the secure defaults (no external IP, secure boot, OS Login, private bucket, IAP-only SSH, least-privilege role, labels) and that invalid or costly inputs fail (bad project ID, unknown environment, invalid CIDR, invalid labels, zone outside the region, paid machine type, non-free region, large SSD disk), while opting out of the cost guard works.
- CI runs `terraform fmt`, `validate`, `tflint`, both test suites, and `shellcheck` on every push, with no GCP credentials.

### Also changed
- `scripts/check_clean.sh` confirms after teardown that no VM, disk, network, firewall rule, bucket, or service account from the lab remains.
- Debian 12 instead of Debian 11.

## Bugs fixed from the original lab

| Problem in the original | Fix |
| --- | --- |
| `f1-micro` is described as free tier; the free tier is `e2-micro` | `e2-micro`, enforced by the cost guardrail |
| No `terraform` block or provider version pins | Terraform `>= 1.7`, Google provider `~> 6.0`, random provider `~> 3.6` |
| The README's Part 3 code is missing a closing quote (`zone = "us-central1-a`), so copying it fails | All configuration lives in files checked by `terraform fmt`, `validate`, and tests |
| The README's code and `main.tf` disagree (machine type, labels, disk size) | One source of truth: the repository |
| Service account key file with the Editor role | Application Default Credentials; the VM's service account has one narrow role |
| Hard-coded bucket name `terraform-lab-bucket-unique-12345` collides across projects | Name built from the project, environment, and a random suffix |
| Local state, with nothing stopping it from being committed | Remote, versioned, locked state; state and variable files excluded from git |
| VM uses the default network, which allows SSH and RDP from the internet | Custom VPC; SSH only from the IAP range; no external IP |
| Bucket has no public access prevention, versioning, or lifecycle rules | All three, verified by tests |
| Debian 11 | Debian 12 |

## Cost

Everything stays within the GCP free tier when used as described: one `e2-micro` VM with a 10 GB standard disk in `us-central1`, a VPC and firewall rule (free), two small buckets (well under the 5 GB free storage), and IAP SSH (free). The cost guardrail prevents larger machines by accident. The free tier allows one free `e2-micro` per billing account, so a second running `e2-micro` elsewhere would be billed at a few dollars a month. Run the teardown when you are done.

## Prerequisites

| Software | Version | How to get it |
| --- | --- | --- |
| Terraform | **1.7 or newer** (tested with 1.17.3 locally and 1.9.8 in CI); 1.7 is needed for mocked providers in tests | macOS: `brew tap hashicorp/tap && brew install hashicorp/tap/terraform`; others: https://developer.hashicorp.com/terraform/install |
| TFLint | Any recent version (optional, for linting locally) | macOS: `brew install tflint`; others: https://github.com/terraform-linters/tflint |
| Google Cloud CLI | Any recent version (only for deploying) | https://cloud.google.com/sdk/docs/install |
| GCP project | With billing enabled (only for deploying) | https://console.cloud.google.com |

Check the installs:

```bash
terraform version
tflint --version
gcloud version
```

## Run the checks locally (no GCP needed)

```bash
git clone https://github.com/TirthBorasaniya/terraform_gcp_lab.git
cd terraform_gcp_lab

terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test

terraform -chdir=bootstrap init
terraform -chdir=bootstrap validate
terraform -chdir=bootstrap test

tflint --init && tflint --recursive
```

`terraform test` should end with `Success! 16 passed, 0 failed.` and the bootstrap tests with `Success! 2 passed, 0 failed.`

## Deploy to GCP

**1. Log in** (this replaces the original lab's key file):

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project YOUR_PROJECT_ID
```

**2. Create the state bucket** with the bootstrap stack:

```bash
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars   # set project_id
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply
terraform -chdir=bootstrap output -raw backend_config > backend.hcl
```

**3. Deploy the lab:**

```bash
cp terraform.tfvars.example terraform.tfvars    # set project_id
terraform init -reconfigure -backend-config=backend.hcl
terraform plan -out=lab.tfplan
terraform apply lab.tfplan
```

`init -reconfigure` switches from the test setup (no backend) to the GCS backend. The first apply takes 2 to 4 minutes, mostly enabling APIs and creating the VM.

**4. Verify:**

```bash
./scripts/verify.sh
```

It waits up to 5 minutes for the VM's first heartbeat.

**5. Optional: SSH in through IAP and change something:**

```bash
$(terraform output -raw ssh_command)
```

To see Terraform manage a change, edit `terraform.tfvars` (for example add `extra_labels = { owner = "your-name" }`) and run `terraform plan` and `terraform apply` again; only the labels change.

## What a successful run looks like

**`terraform test`:**

```
tests/guardrails.tftest.hcl... pass
  run "rejects_invalid_project_id"... pass
  run "rejects_paid_machine_type"... pass
  ...
tests/plan.tftest.hcl... pass
  run "defaults_stay_in_free_tier"... pass
  run "vm_has_no_external_ip_and_is_hardened"... pass
  ...
Success! 16 passed, 0 failed.
```

**`terraform apply`** ends with the outputs, including:

```
bucket_name        = "your-project-tf-lab-dev-data-a1b2c3"
vm_name            = "tf-lab-dev-vm"
vm_internal_ip     = "10.10.0.2"
security_summary   = { vm_external_ips = 0, bucket_public_access = "enforced", ... }
cost_summary       = { machine_type = "e2-micro", boot_disk_gb = 10, ... }
```

**`scripts/verify.sh`:**

```
PASS  VM is running
PASS  VM is e2-micro (free tier)
PASS  VM has no external IP
PASS  Shielded VM secure boot is on
PASS  VM runs as its dedicated service account
PASS  bucket blocks public access
PASS  bucket uses uniform access
PASS  heartbeat found: gs://.../heartbeat/tf-lab-dev-vm-20261129T150000Z.json
{"host": "tf-lab-dev-vm", "zone": "us-central1-a", "machine_type": "e2-micro", ...}
all checks passed
```

A costly change fails at plan time, for example `terraform plan -var machine_type=e2-standard-4`:

```
Error: Resource precondition failed
  This configuration leaves the GCP free tier (allowed: e2-micro, ...). Set o_enforce_free_tier = false to accept the cost.
```

## Tear down

Destroy the lab first, then the state bucket, then confirm nothing is left:

```bash
terraform destroy
terraform -chdir=bootstrap destroy
./scripts/check_clean.sh
```

`check_clean.sh` should end with `nothing from the lab is left in this project`. The APIs stay enabled, which costs nothing.

## Troubleshooting

| Problem | Cause and fix |
| --- | --- |
| `Unsupported block type "mock_provider"` | Terraform is older than 1.7. Upgrade (`brew upgrade hashicorp/tap/terraform`). |
| `Backend initialization required` when running tests | Run `terraform init -backend=false` first. After deploying, `terraform init -reconfigure -backend-config=backend.hcl` switches back. |
| `could not find default credentials` | Run `gcloud auth application-default login`. |
| `Error 403: ... API has not been used in project` | The stack enables the APIs itself; wait a minute and apply again, since enabling can take a moment to propagate. |
| `Resource precondition failed ... leaves the GCP free tier` | Working as intended. Use the defaults, or set `o_enforce_free_tier = false` if you accept the cost. |
| `verify.sh` finds no heartbeat | Check the VM's boot log: `gcloud compute instances get-serial-port-output tf-lab-dev-vm --zone us-central1-a \| grep heartbeat`. |
| `Error acquiring the state lock` | Another run holds the lock, or one crashed. Wait, or run `terraform force-unlock LOCK_ID` with the ID from the message. |
| Bucket name already exists | Bucket names are global; run apply again, or change `name_prefix`. |

## Results

Screenshots from deploying the lab to GCP project tirth-mlops-labs:

1. `terraform test` passing: `docs/screenshots/01_tests.png`
2. `terraform apply` outputs: `docs/screenshots/02_apply.png`
3. `scripts/verify.sh` with all checks passing: `docs/screenshots/03_verify.png`
4. The cost guardrail rejecting a paid machine type: `docs/screenshots/04_guardrail.png`
5. `scripts/check_clean.sh` after teardown: `docs/screenshots/05_clean.png`

![terraform test](docs/screenshots/01_tests.png)
![terraform apply](docs/screenshots/02_apply.png)
![verify.sh](docs/screenshots/03_verify.png)
![Cost guardrail](docs/screenshots/04_guardrail.png)
![check_clean.sh](docs/screenshots/05_clean.png)

## Project structure

```
.
├── .github/workflows/ci.yml       # fmt, validate, tflint, tests, shellcheck; no credentials
├── bootstrap/                     # creates the versioned remote-state bucket
│   ├── main.tf, variables.tf, outputs.tf, versions.tf
│   └── tests/bootstrap.tftest.hcl
├── modules/
│   ├── network/                   # VPC, subnet with Private Google Access, IAP SSH rule
│   ├── storage_bucket/            # private, versioned bucket with lifecycle rules
│   └── compute_vm/                # hardened VM without an external IP
├── templates/startup.sh.tftpl     # writes the heartbeat at boot
├── scripts/
│   ├── verify.sh                  # checks the deployed resources and the heartbeat
│   └── check_clean.sh             # confirms nothing is left after teardown
├── tests/
│   ├── plan.tftest.hcl            # secure, free-tier defaults
│   └── guardrails.tftest.hcl      # invalid and costly inputs fail
├── main.tf, variables.tf, outputs.tf, locals.tf, providers.tf, versions.tf
├── terraform.tfvars.example
├── backend.hcl.example
└── .tflint.hcl
```
