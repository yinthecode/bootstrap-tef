# bootstrap-tef

`terraform/bootstrap` creates the S3 bucket that holds Terraform state for other stacks
(versioning, encryption, public access block, lifecycle, TLS-only policy). Locking uses
S3 native lockfiles (`use_lockfile = true`), so no DynamoDB table is needed.

Requires Terraform >= 1.11 and AWS provider `~> 6.0`. Default region: `us-east-1`.
Architecture: `doc/architecture.drawio`.

## Tests (no AWS needed)

```sh
cd terraform/bootstrap
terraform init -backend=false
terraform fmt -check && terraform validate && terraform test
```

## First apply (local state)

The bucket does not exist yet, so the first apply uses local state.

```sh
cd terraform/bootstrap
terraform init
terraform plan  -var bucket_name=<globally-unique-name> -out=tfplan
terraform apply tfplan
terraform output -raw backend_config   # backend block for other stacks
```

## Migrate the bootstrap stack's own state into the bucket

After the first apply, move `terraform.tfstate` into the bucket it created.

1. Add a backend block to `terraform/bootstrap/versions.tf` (inside `terraform {}`),
   using the same bucket name:

   ```hcl
   backend "s3" {
     bucket       = "<globally-unique-name>"
     key          = "bootstrap/terraform.tfstate"
     region       = "us-east-1"
     encrypt      = true
     use_lockfile = true
   }
   ```

2. Migrate:

   ```sh
   terraform init -migrate-state   # answer "yes" to copy local state to S3
   terraform plan                  # expect: No changes
   ```

3. Once the plan is clean, delete the local `terraform.tfstate*` files.

Other stacks: paste the `backend_config` output into them and run `terraform init`
(add `-migrate-state` if they already have local state).

## Decision: no S3 access logging on the state bucket

Server access logging is deliberately **not** enabled in this stack.

- It needs a separate log bucket, which would itself need hardening, lifecycle and
  (by convention) its own logging target. That is a chain this bootstrap is meant to avoid.
- Log-bucket ownership and retention are usually a central or org-level concern
  (e.g. a shared log-archive account), not something a state bucket should own.
- Object-level auditing of state reads/writes is better covered by CloudTrail S3 data
  events, which also provide reliable, structured records (server access logs are
  best-effort delivery).

Revisit if compliance requires access logs: add an `aws_s3_bucket_logging` resource
pointing at an existing central log bucket (a `logging_target_bucket` variable), rather
than creating a log bucket here.
