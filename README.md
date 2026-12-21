# bootstrap-tef

`terraform/bootstrap` creates the S3 bucket that holds Terraform state for other stacks
(versioning, encryption, public access block, lifecycle, TLS-only policy). Locking uses
S3 native lockfiles (`use_lockfile = true`), so no DynamoDB table is needed.

```sh
cd terraform/bootstrap
terraform init
terraform test                       # mock-provider tests, no AWS needed
terraform plan -var bucket_name=<globally-unique-name>
```

Architecture: `doc/architecture.drawio`.
