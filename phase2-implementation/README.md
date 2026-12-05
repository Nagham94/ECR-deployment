# Phase 2: ECR repositories and GitHub Actions publishing

This stack provisions seven lab-image ECR repositories plus three SentryTwin
application repositories, OIDC publishing roles, and ECR budget alerts. It does not
provision the custom-domain endpoint, ALB, or gateway host; those are deferred.
It also provisions separate asymmetric KMS keys for image and licence signing,
plus the public ECR Portal repository and its separate GitHub Actions role.

The AWS trust checks the `sts.amazonaws.com` audience and the immutable GitHub
organization/repository IDs. It permits only the `release` Environment in the
six listed repositories. GitHub workflows must declare that Environment and
request `id-token: write` to assume the role.

## Apply

1. Confirm the account is `770182232609`, region is `eu-central-1`, the target
   repository names are unused, and registry scanning is already BASIC.
2. Check whether the GitHub Actions OIDC provider exists. If it does, set
   `create_github_oidc_provider = false` in `terraform.tfvars`.
3. Confirm the service and usage-type labels for ECR budgets in Cost Explorer.
4. Run `terraform init`, `terraform plan`, and review all changes. Apply only
   after confirming the plan is for the intended Phase 2 resources.

State is local to this directory in `terraform.tfstate`; keep it backed up and
do not commit it. Phase 1 uses its own state and is not destroyed by this stack.
Phase 1 grants the tester the six ECR read actions on
`controlpoint/sentry360-lab-*` both through the `ControlPointEcrTest` permission
set and the `controlpoint-test-ecr-pull` role. The permission-set update
provisions the change to its assigned account; the role policy supports tools
that explicitly assume the test-pull role.

The two usage budgets filter by usage type because AWS Budgets does not support
the `Service` dimension on usage budgets. Verify both usage types in Cost
Explorer; matching usage types may include usage from other services in this
shared account. The cost budget still filters on the ECR service.

## Public Local Platform (Portal) image

The `sentry360-lab-portal` ECR Public repository is managed through the
`aws.ecr_public` provider in `us-east-1`. Its separate role is
`controlpoint-ci-local-portal-push` and trusts only the immutable OIDC subject
for `controlpoint-io/sentry360-lab-local`'s `release` Environment. It can push
and inspect this public repository and sign with the image-signing KMS key. It
has no delete action, private lab ECR access, or licence-key access.

The ControlPoint tester permission set can describe the Portal repository,
images, and tags. A monthly 500 GB usage budget filters on
`Internet-ECRPublic-Out-Bytes` and alerts at 80% and 100%; it is a notification,
not a transfer cap. AWS currently includes 500 GB/month of anonymous Internet
transfer and 5 TB/month for authenticated pulls from public repositories, plus
unlimited transfer to AWS compute. Charges for public-repository downloads over
those limits are billed to the downloader. The budget observes the ECR Public
transfer usage type in Cost Explorer.

ECR Public's repository API does not expose image tag mutability, so Terraform
cannot enforce immutable tags for this repository. Use unique release tags and
never reuse tags or publish `latest`.

The account had no ECR Public registry alias before this repository. ECR Public
will assign a default alias after the first public repository is created. The
custom `controlpoint` alias must be requested in the ECR Public registry
settings and approved by AWS; Terraform does not manage custom alias requests.
Until approval, use the repository URI in the `portal_ecr_public_repository_uri`
output, which contains the active alias.

The separate EC2 application runtime stack is in [`runtime/`](runtime/README.md)
with its own local Terraform state. It does not share the ECR stack's lifecycle.

## SentryTwin application images

The following `eu-central-1` ECR repositories use immutable tags, scan on push,
and retain the most recent 10 images:

| Repository | URI |
|---|---|
| `controlpoint/cloud-api` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-api` |
| `controlpoint/cloud-web` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-web` |
| `controlpoint/cloud-keycloak` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-keycloak` |

The API deployment role is `controlpoint-ci-lab-cloud-deploy`; it trusts only
the immutable `main` subject for `sentry360-lab-cloud-api` (repository ID
`1470723195`). It can publish `cloud-api`, inspect images in `cloud-web` and
`cloud-keycloak`, filter deployment logs, and send SSM commands to the runtime
instance. Its ARN is
`arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-deploy`.

The Cloud Web publishing role is
`arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-web-push`. It trusts
only the immutable `main` subject for `sentry360-lab-cloud-web` (repository ID
`1470723295`) and can publish only to `cloud-web` and `cloud-keycloak`.

The runtime stack creates `/controlpoint/cloud-test/deployments` in CloudWatch
Logs with 30-day retention. The instance role can write SSM command output;
the API role can read matching events. Deploy workflows should use manual
`workflow_dispatch` runs and grant `id-token: write` only to their trusted
jobs. The runtime host pulls the ECR images; it no longer stores GitHub deploy
keys or clones the application repositories.

## KMS signing keys

- Image signing: `alias/controlpoint-lab-image-signing`, `ECC_NIST_P256`,
  `SIGN_VERIFY`. The CI role can sign with `ECDSA_SHA_256` and read its public
  key. The tester can read the public key.
- Licence signing: `alias/controlpoint-lab-licence-signing`,
  `ECC_NIST_EDWARDS25519`, `SIGN_VERIFY`. Its key policy explicitly denies
  all KMS actions to the CI role. The tester can read its public key and has temporary `kms:Sign` access
  restricted to `ED25519_SHA_512` with `MessageType=RAW` for qualification.
  Remove this statement after the requester confirms testing is complete.
- The separate runtime instance role grants `kms:Sign` on the licence key only,
  conditioned on Ed25519 `RAW` signing. See `runtime/` for its full scope.

Both keys have Terraform `prevent_destroy` enabled to protect existing image
signatures and issued licences from accidental deletion.

## ECR repository names

| GitHub repository | ECR repository |
|---|---|
| `sentry360-lab-plc` | `controlpoint/sentry360-lab-plc` |
| `sentry360-lab-hmi` | `controlpoint/sentry360-lab-hmi` |
| `sentry360-lab-ids` | `controlpoint/sentry360-lab-ids` |
| `sentry360-lab-ids` | `controlpoint/sentry360-lab-suricata` |
| `sentry360-lab-collector` | `controlpoint/sentry360-lab-collector` |
| `sentry360-lab-router` | `controlpoint/sentry360-lab-router` |
| `sentry360-lab-pentest` | `controlpoint/sentry360-lab-pentest` |

The seven private repositories have immutable tags. Publish unique version or
commit tags; do not reuse a tag or push `latest`. There is intentionally no lifecycle policy deleting untagged
images, so multi-architecture manifests and signatures are retained.
