Subject: Phase 2 update: production hostnames and deployment access

Dear A. Shaaban,

The Phase 2 ECR repositories and GitHub Actions publishing role have been
provisioned in AWS account `770182232609`, region `eu-central-1`. Your Phase 1
`ControlPointEcrTest` permission set and `controlpoint-test-ecr-pull` role have
also been updated with read-only access to the Phase 2 repositories.

We corrected the GitHub OIDC trust policy after the first publish attempt. It
now matches GitHub's immutable organization and repository IDs and the `release`
Environment subject, with audience `sts.amazonaws.com`. Please re-run only the
failed publish job. We also added the missing `ecr:GetDownloadUrlForLayer`
permission to the CI role, scoped to `controlpoint/sentry360-lab-*`, so Cosign
can download signature layers from ECR. No other permissions changed.

**GitHub Actions role ARN**

`arn:aws:iam::770182232609:role/controlpoint-ci-lab-image-push`

**Repository destinations**

| GitHub repository | ECR repository |
|---|---|
| `sentry360-lab-plc` | `controlpoint/sentry360-lab-plc` |
| `sentry360-lab-hmi` | `controlpoint/sentry360-lab-hmi` |
| `sentry360-lab-ids` | `controlpoint/sentry360-lab-ids` |
| `sentry360-lab-ids` | `controlpoint/sentry360-lab-suricata` |
| `sentry360-lab-collector` | `controlpoint/sentry360-lab-collector` |
| `sentry360-lab-router` | `controlpoint/sentry360-lab-router` |
| `sentry360-lab-pentest` | `controlpoint/sentry360-lab-pentest` |

Suricata is built from `sentry360-lab-ids`; there is no separate Suricata
GitHub repository. The IDS workflow can push to both the IDS and Suricata ECR
destinations, so add a second push target for
`controlpoint/sentry360-lab-suricata` when publishing that image.

**GitHub workflow authentication and test**

The role trusts OIDC tokens from the six listed repositories using GitHub's
immutable organization and repository IDs. It requires the `release` GitHub
Environment. The job needs
`id-token: write` and `contents: read`, then should use
`aws-actions/configure-aws-credentials` with the role ARN above and region
`eu-central-1`. No AWS access keys or GitHub secrets are needed. Grant
`id-token: write` only to trusted workflow jobs because the role can publish
images. The existing GitHub OIDC provider in the AWS account is reused.

For example, a publishing job can use this outline; adjust the build context
and image targets to each repository:

```yaml
permissions:
  id-token: write
  contents: read

on: push

jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::770182232609:role/controlpoint-ci-lab-image-push
          aws-region: eu-central-1
      - id: ecr
        uses: aws-actions/amazon-ecr-login@v2
      - uses: docker/setup-buildx-action@v3
      - uses: docker/build-push-action@v6
        with:
          context: .
          platforms: linux/amd64,linux/arm64
          push: true
          tags: ${{ steps.ecr.outputs.registry }}/controlpoint/${{ github.event.repository.name }}:${{ github.sha }}
```

For a first test, publish a small image with a unique tag, such as the commit
SHA. Repository tags are immutable, so do not reuse an existing tag or push
`latest`. Confirm the workflow succeeds and the image appears in the matching
ECR repository. Please send the repository, tag, workflow run, and any error
text if a push fails.

The CI role can push to the seven Phase 2 ECR repositories, read image
metadata needed for multi-architecture publishing, and download image layers
needed by `cosign verify`. It cannot delete images or
repositories, create repositories, or change repository policies. All seven
repositories have immutable tags and basic scan-on-push enabled. No lifecycle
policy deletes untagged manifests or signatures.

Your Phase 1 permission set and test-pull role now allow these six read-only
actions on `controlpoint/sentry360-lab-*`:

- `ecr:BatchGetImage`
- `ecr:GetDownloadUrlForLayer`
- `ecr:BatchCheckLayerAvailability`
- `ecr:DescribeImages`
- `ecr:DescribeRepositories`
- `ecr:GetLifecyclePolicy`

Refresh your AWS SSO session before testing. A `LifecyclePolicyNotFoundException`
for a repository is expected because no lifecycle policies are configured; it
is different from `AccessDenied`.

The budget alerts are configured with limits of USD 30 monthly ECR cost, 300 GB
monthly data transfer, and 50 GB-month storage. The cost budget filters on the
ECR service. Usage budgets filter on usage type because AWS Budgets rejected a
Service filter for usage budgets; matching usage types may also include other
services in this shared account.

**Local Platform (Portal) public image**

The Portal image is managed in Amazon ECR Public in `us-east-1`, separately
from the private lab repositories. The repository has been created and is
ready for its first push:

- Repository URI: `public.ecr.aws/y1q4x0o4/sentry360-lab-portal`
- Current registry alias: `y1q4x0o4` (AWS-generated default alias)
- Dedicated GitHub Actions role ARN: `arn:aws:iam::770182232609:role/controlpoint-ci-local-portal-push`
- GitHub source: `controlpoint-io/sentry360-lab-local`

The repository is currently empty. The GitHub workflow should assume the
Portal role, not the private lab publishing role.
The role trusts only this immutable OIDC subject:
`repo:controlpoint-io@290781711/sentry360-lab-local@1470723090:environment:release`.

The Portal role can push and inspect this repository and sign images with the
existing image-signing KMS key. It has no delete permissions, access to private
lab repositories, or licence-key access. The `ControlPointEcrTest` permission
set can inspect the public repository, images, and tags.
Refresh the AWS SSO session before checking the repository.

ECR Public does not expose tag immutability for public repositories, so please
continue using unique version tags and do not reuse tags or publish `latest`.
The monthly ECR Public transfer usage alert is set to 500 GB, with notifications
at 80% and 100%; it is a warning and does not cap transfer. The account had no
registry alias before the first public repository. AWS assigns a default alias
when the repository is created. To use `public.ecr.aws/controlpoint/`, request
`controlpoint` under ECR Public > Registries > Edit; AWS approval is required.
Until then, use the active URI returned in the Terraform output.

**Labs application runtime**

The runtime stack is provisioned in `eu-central-1`:

- Instance: `i-01670b940de33cdef` (`t3.large`, Ubuntu 24.04 LTS)
- Elastic IP: `63.188.9.140`
- Backup bucket: `controlpoint-labs-backups-770182232609-eu-central-1`
- Instance role: `arn:aws:iam::770182232609:role/controlpoint-labs-runtime-instance`
- Hostnames: `labs.sentry360.io`, `api.labs.sentry360.io`, and
  `auth.labs.sentry360.io`

The encrypted 50 GB root volume is online, and Docker, Docker Compose, and the
SSM agent are active. Inbound access is limited to ports 80 and 443; SSH is
closed. IMDSv2 is required with hop limit 2. The instance role can pull the
private lab images, sign licences with the Ed25519 key using
`ED25519_SHA_512`/`RAW`, read the licence public key, and access the private
backup bucket. It can also read and immediately delete one-time SecureString
build tokens under `/controlpoint/cp039/deploy/`, encrypted with the AWS
managed `aws/ssm` key. Backup objects expire after 14 days through an S3
lifecycle rule; the instance role does not have `s3:DeleteObject`.

**Production DNS**

Please create these three A records pointing to `63.188.9.140`:

| Name | Value |
|---|---|
| `labs.sentry360.io` | `63.188.9.140` |
| `api.labs.sentry360.io` | `63.188.9.140` |
| `auth.labs.sentry360.io` | `63.188.9.140` |

Terraform does not manage DNS. A public DNS lookup currently returns no A
records for these names. Please ask Islam to add them; we will verify resolution
and confirm once they are live. The current instance is still tagged as
staging. Caddy can issue certificates after all three records resolve and the
application is configured for these hostnames.

**GitHub deployment role**

The role is provisioned at
`arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-deploy`. It trusts
only the immutable subject for
`controlpoint-io/sentry360-lab-cloud-api` (organization ID `290781711`,
repository ID `1470723195`), branch `main`, with audience `sts.amazonaws.com`.
The web repository does not need trust because the API repository workflow
deploys both services.

The role can create and delete one-time SecureString npm-token parameters under
`/controlpoint/cp039/deploy/`, send `AWS-RunShellScript` commands only to
instance `i-01670b940de33cdef`, and read Run Command results. Configure the
workflow for manual `workflow_dispatch` runs and grant `id-token: write` only
to the deploy job.

**Repository deploy keys**

Two separate Ed25519 deploy keys have been generated on the instance. The
private keys remain there with owner-only permissions. Please add each public
key as a read-only deploy key to its matching GitHub repository:

`controlpoint-io/sentry360-lab-cloud-api`:

```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxik6mYmhb6vERs9KfuamLNwLFkJFIm6GFHJQj0S3i4 controlpoint-cloud-api-readonly-deploy
```

`controlpoint-io/sentry360-lab-cloud-web`:

```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEtO8qMoOo2cqH5HBiCvwRe95E0uHsJYEH5+L7L1PeFS controlpoint-cloud-web-readonly-deploy
```

The clone paths are `/opt/controlpoint/labs/cloud-api` and
`/opt/controlpoint/labs/cloud-web`; both directories are ready. The repositories
will be cloned after the public keys are registered. Git is installed, but the
AWS CLI is not. Use the pinned `amazon/aws-cli` image for the one-time token
read; outbound egress permits pulling it from Docker Hub.

**Session Manager access**

Essam's IAM user has shell access scoped to this instance:
`arn:aws:iam::770182232609:user/developers/Essam`.

The new IAM user `abdelrahman` has the same instance-scoped shell access plus
the `AWS-StartPortForwardingSession` document for Keycloak. His ARN is
`arn:aws:iam::770182232609:user/developers/abdelrahman`. To forward local port
8081 to Keycloak on the instance, run:

```sh
aws ssm start-session --target i-01670b940de33cdef --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["8081"],"localPortNumber":["8081"]}' --region eu-central-1
```

The IAM user has no console password or access key yet; please arrange sign-in
credentials through your approved account process.

The Cloud API, web app, Keycloak, PostgreSQL, and Caddy containers have not
been deployed. Application deployment and DNS configuration are still needed
before the hostnames serve the application.

**KMS signing keys**

Both requested keys have been created in `eu-central-1`:

| Purpose | Alias | Key ARN | Specification |
|---|---|---|---|
| Cosign image signing | `alias/controlpoint-lab-image-signing` | `arn:aws:kms:eu-central-1:770182232609:key/9b8b82cb-3782-4d49-b7ab-647101b7e157` | `ECC_NIST_P256`, `SIGN_VERIFY` |
| Licence signing | `alias/controlpoint-lab-licence-signing` | `arn:aws:kms:eu-central-1:770182232609:key/7ec3804c-9cb5-4c81-a2bd-82bd752c9a67` | `ECC_NIST_EDWARDS25519`, `SIGN_VERIFY` |

The CI role has `kms:Sign`, `kms:GetPublicKey`, and `kms:DescribeKey` on the
image-signing key only, restricted to `ECDSA_SHA_256`. The licence key policy
explicitly denies the CI role all KMS actions. Your `ControlPointEcrTest` permission set can read the
public keys for both. It also has temporary `kms:Sign` on the licence key for
qualification, restricted to `ED25519_SHA_512` and `MessageType=RAW`. Please
let us know when qualification is complete so we can remove this temporary
signing permission. The new runtime instance role has `kms:Sign` on the
licence key, restricted to `ED25519_SHA_512` and `MessageType=RAW`, for licence
issuance by the Cloud API.

For the Ed25519 key, AWS requires `MessageType=RAW` with
`ED25519_SHA_512`. [AWS KMS Sign API](https://docs.aws.amazon.com/kms/latest/APIReference/API_Sign.html)

Regards,

DevOps
