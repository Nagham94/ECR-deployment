# Phase 2 runtime: SentryTwin host

This is a separate Terraform root and local state from `../`. Its destroy and
state operations do not affect the ECR/KMS resources managed by the parent root.
The backup bucket has `prevent_destroy` enabled.

The runtime stack creates a dedicated VPC and public subnet in `eu-central-1`,
a `t3.large` Ubuntu 24.04 instance, encrypted 50 GB gp3 root volume, Elastic IP,
CloudWatch log group, and security group. Inbound access is limited to ports 80
and 443; SSH is closed. The instance is configured for the production hostnames
`labs.sentry360.io`, `api.labs.sentry360.io`, and `auth.labs.sentry360.io`.
DNS is managed outside Terraform. All three A records should point to the
`elastic_ip` output. The instance is currently tagged as staging.

The instance role can authenticate to ECR and pull both the private lab images
and the SentryTwin images in `controlpoint/cloud-api`, `controlpoint/cloud-web`,
and `controlpoint/cloud-keycloak`. It can sign licence payloads with the
Ed25519 KMS key using `ED25519_SHA_512`/`RAW`, read its public key, access the
private backup bucket, and write SSM command output to
`/controlpoint/cloud-test/deployments`. It no longer has access to the
`/controlpoint/cp039/deploy/` SSM parameters. IMDSv2 is required with hop limit
2. Backup objects expire after 14 days through the S3 lifecycle rule; the role
does not have `s3:DeleteObject`.

The log group `/controlpoint/cloud-test/deployments` has 30-day retention.
The API deploy role can filter its events and send `AWS-RunShellScript` to this
instance. The role trusts only the immutable `main` subject of
`controlpoint-io/sentry360-lab-cloud-api` (repository ID `1470723195`). Its ARN
is `arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-deploy`.

The Cloud Web publishing role trusts only the immutable `main` subject of
`controlpoint-io/sentry360-lab-cloud-web` (repository ID `1470723295`). It can
publish only to `controlpoint/cloud-web` and `controlpoint/cloud-keycloak`.
Its ARN is `arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-web-push`.
Both roles require audience `sts.amazonaws.com`.

The old GitHub deploy keypairs and clone directories were removed from the
instance. Workflows build and publish images to ECR; the server deploys those
images through SSM. Python 3.12.3 and Docker are installed. AWS CLI is not
installed; workflows can use a pinned `amazon/aws-cli` image. Outbound HTTPS to
Docker Hub, ECR, and regional S3 was confirmed.

Essam has shell access through SSM scoped to this instance. The IAM user
`abdelrahman` has the same access plus the `AWS-StartPortForwardingSession`
document for Keycloak on `127.0.0.1:8081`. Abdelrahman's existing IAM
Identity Center user is also assigned the dedicated `ControlPointLabsRuntimeSession`
permission set, with the same instance-scoped shell and port-forwarding access
and permission to manage only sessions started by that SSO identity. Use the
Identity Center assignment for CLI access; no IAM user password or long-lived
access key has been created.

The Cloud API, web app, Keycloak, PostgreSQL, and Caddy containers still need
deployment. The app deployment must configure Caddy for the production
hostnames.

## Deploy

```sh
terraform init
terraform plan
terraform apply
```

State is local to this directory. Back it up securely; do not commit state or
`terraform.tfvars`.
