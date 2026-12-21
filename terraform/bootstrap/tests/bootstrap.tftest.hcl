mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  bucket_name = "example-tf-state-bucket"
}

run "versioning_enabled" {
  command = plan

  assert {
    condition     = aws_s3_bucket_versioning.state.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be Enabled."
  }
}

run "sse_s3_by_default" {
  command = plan

  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "AES256"
    error_message = "Default encryption must be AES256."
  }
}

run "sse_kms_when_key_given" {
  command = plan

  variables {
    kms_key_arn = "arn:aws:kms:ap-southeast-2:111122223333:key/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "aws:kms"
    error_message = "Encryption must be aws:kms when kms_key_arn is set."
  }
}

run "public_access_fully_blocked" {
  command = plan

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.state.block_public_acls,
      aws_s3_bucket_public_access_block.state.block_public_policy,
      aws_s3_bucket_public_access_block.state.ignore_public_acls,
      aws_s3_bucket_public_access_block.state.restrict_public_buckets,
    ])
    error_message = "All four public access block settings must be true."
  }
}

run "lifecycle_rule_configured" {
  command = plan

  variables {
    noncurrent_version_expiration_days = 30
    noncurrent_versions_to_keep        = 5
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.state.rule).status == "Enabled"
    error_message = "Lifecycle rule must be Enabled."
  }

  assert {
    condition     = one(one(aws_s3_bucket_lifecycle_configuration.state.rule).noncurrent_version_expiration).noncurrent_days == 30
    error_message = "Noncurrent expiration days not applied."
  }
}

run "backend_config_uses_lockfile_not_dynamodb" {
  command = apply # mocked provider: nothing is created

  assert {
    condition     = strcontains(output.backend_config, "use_lockfile = true")
    error_message = "Backend snippet must enable use_lockfile."
  }

  assert {
    condition     = !strcontains(output.backend_config, "dynamodb")
    error_message = "DynamoDB must not be referenced."
  }
}

run "rejects_invalid_bucket_name" {
  command = plan

  variables {
    bucket_name = "Bad_Name"
  }

  expect_failures = [var.bucket_name]
}
