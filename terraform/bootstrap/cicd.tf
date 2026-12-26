# GitHub Actions signs in to AWS with short-lived OIDC tokens, so no access keys
# are stored in GitHub.
#
# Repositories created after 15 July 2026 put the owner and repository IDs in
# the token subject.
locals {
  github_subject = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repo}@${var.github_repo_id}"
  account_id     = data.aws_caller_identity.current.account_id
  environments   = toset(["dev", "prod"])
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "github_assume" {
  for_each = {
    plan       = ["pull_request", "ref:refs/heads/main"]
    apply-dev  = ["environment:dev"]
    apply-prod = ["environment:prod"]
  }

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [for s in each.value : "${local.github_subject}:${s}"]
    }
  }
}

resource "aws_iam_role" "github" {
  for_each = data.aws_iam_policy_document.github_assume

  name               = "taskflow-gha-${each.key}"
  assume_role_policy = each.value.json
}

# What a plan needs: read the resources, read state, take the state lock.
data "aws_iam_policy_document" "read" {
  statement {
    sid = "ReadResources"
    actions = [
      "acm:Describe*", "acm:Get*", "acm:List*",
      "autoscaling:Describe*",
      "cloudwatch:Describe*", "cloudwatch:Get*", "cloudwatch:List*",
      "ec2:Describe*",
      "elasticloadbalancing:Describe*",
      "iam:Get*", "iam:List*",
      "logs:Describe*", "logs:List*",
      "rds:Describe*", "rds:ListTagsForResource",
      "route53:Get*", "route53:List*",
      "secretsmanager:DescribeSecret", "secretsmanager:GetResourcePolicy", "secretsmanager:ListSecretVersionIds",
      "sns:Get*", "sns:List*",
    ]
    resources = ["*"]
  }

  # Terraform reads the database password during a plan (it is not saved).
  statement {
    sid       = "ReadProjectSecrets"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:${var.aws_region}:${local.account_id}:secret:taskflow/*"]
  }

  statement {
    sid       = "ListState"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.state.arn}/three-tier/*"]
  }

  statement {
    sid       = "StateLock"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/three-tier/*.tflock"]
  }
}

resource "aws_iam_role_policy" "plan" {
  name   = "plan"
  role   = aws_iam_role.github["plan"].id
  policy = data.aws_iam_policy_document.read.json
}

# Apply: the same reads, plus changes. IAM, secrets and state are limited to the
# environment. Network and compute permissions are limited to the region only.
data "aws_iam_policy_document" "apply" {
  for_each = local.environments

  source_policy_documents = [data.aws_iam_policy_document.read.json]

  statement {
    sid = "ManageInfrastructure"
    actions = [
      "autoscaling:*", "cloudwatch:*", "ec2:*", "elasticloadbalancing:*",
      "logs:*", "rds:*", "sns:*",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }
  }

  # Route 53 is global, so the region condition above cannot apply to it.
  statement {
    sid       = "ManageAppRecords"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [aws_route53_zone.app.arn]
  }

  statement {
    sid     = "ManageEnvironmentRoles"
    actions = ["iam:*"]
    resources = [
      "arn:aws:iam::${local.account_id}:role/taskflow-${each.key}-*",
      "arn:aws:iam::${local.account_id}:instance-profile/taskflow-${each.key}-*",
    ]
  }

  statement {
    sid       = "ServiceLinkedRoles"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["arn:aws:iam::${local.account_id}:role/aws-service-role/*"]
  }

  statement {
    sid       = "ManageEnvironmentSecrets"
    actions   = ["secretsmanager:*"]
    resources = ["arn:aws:secretsmanager:${var.aws_region}:${local.account_id}:secret:taskflow/${each.key}/*"]
  }

  statement {
    sid       = "WriteEnvironmentState"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/three-tier/${each.key}/*"]
  }
}

resource "aws_iam_role_policy" "apply" {
  for_each = local.environments

  name   = "apply"
  role   = aws_iam_role.github["apply-${each.key}"].id
  policy = data.aws_iam_policy_document.apply[each.key].json
}
