# Phase 2 runtime: Labs platform EC2

This is a separate Terraform root and local state from `../`. Its destroy or
state operations are independent from the Phase 2 ECR repositories and KMS
keys. The backup bucket has `prevent_destroy` enabled so a normal destroy will
not remove backup data.

The stack creates a dedicated VPC (`10.80.0.0/16`), one public subnet, internet
gateway, route table, security group, `t3.large` Ubuntu 24.04 instance, 50 GB
encrypted gp3 root volume, and Elastic IP. The account currently has only the
default VPC in `eu-central-1` (`172.31.0.0/16`), so this CIDR does not overlap
with its existing VPC. No SSH ingress is configured; inbound traffic is limited
to ports 80 and 443. Session Manager uses the instance profile and outbound
HTTPS connectivity.

Bootstrap installs Docker Engine and the Docker Compose plugin. It does not
clone or run the application repositories because their deployment workflows,
compose files, and secrets are maintained by the application team.

The instance role can pull from private `controlpoint/sentry360-lab-*` ECR
repositories, sign licence payloads with the existing Ed25519 KMS key (restricted
to `ED25519_SHA_512`/`RAW`), read its public key, access objects in the private
backup bucket using `PutObject`/`GetObject`/`ListBucket`, and register with SSM.
Pending Terraform changes add licence public-key reads and one-time build-token
parameter access. The role has no long-lived AWS credentials.

The server is tagged as staging and is configured for the production hostnames
`labs.sentry360.io`, `api.labs.sentry360.io`, and `auth.labs.sentry360.io`.
Terraform does not create DNS records because DNS is managed outside this
stack. Create A records for all three names pointing to the `elastic_ip`
output. The app deployment must configure Caddy and the app containers for
those hostnames. These production DNS names will point to the staging-tagged
instance until a separate production host is provisioned.

The Terraform configuration extends the runtime instance role to read and
immediately delete one-time build tokens stored as SecureString parameters under
`/controlpoint/cp039/deploy/`. GitHub deployment can create and delete those
parameters. The default AWS managed `aws/ssm` key is used. The instance role
can also read the licence key's public key. IMDSv2 is required, with hop limit
2 so containers can obtain the instance role credentials.

S3 backup objects will expire after 14 days through the bucket lifecycle rule
once the pending Terraform change is applied. The instance role does not need
`s3:DeleteObject`.

The Terraform configuration creates a GitHub deployment role that trusts only
the immutable `main` branch subject for
`controlpoint-io/sentry360-lab-cloud-api` (repository ID `1470723195`) and has
the SSM permissions needed to store one-time package tokens and run deployment
commands on this instance. The API workflow deploys both API and web app.

Essam has instance-scoped shell access. The Terraform configuration defines a
dedicated IAM user `abdelrahman` with the same shell access plus the
`AWS-StartPortForwardingSession` document to reach Keycloak at
`127.0.0.1:8081`. The user must receive AWS sign-in credentials through the
account's approved credential process; no password or access key is created
by this stack.

The GitHub deploy role definition uses the immutable `main` branch subject of
`sentry360-lab-cloud-api` (repository ID `1470723195`). It grants scoped
permissions to create and delete one-time build-token parameters under
`/controlpoint/cp039/deploy/`, run `AWS-RunShellScript` on this instance, and
read command results. Do not grant `id-token: write` to pull-request jobs;
configure deploy jobs to run only on `workflow_dispatch`.

## Deploy

```sh
terraform init
terraform plan
terraform apply
```

State is local to this directory. Back it up securely; do not commit state or
`terraform.tfvars`.
