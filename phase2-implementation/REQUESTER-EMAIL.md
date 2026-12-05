Subject: SentryTwin deployment infrastructure update

Dear DevOps team,

The requested SentryTwin deployment infrastructure changes have been applied
in AWS account `770182232609`, region `eu-central-1`.

**ECR repositories and deployment logs**

These private ECR repositories are ready. Each has immutable tags, scan on
push, and a lifecycle policy retaining the 10 most recent images:

| Repository | URI |
|---|---|
| `controlpoint/cloud-api` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-api` |
| `controlpoint/cloud-web` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-web` |
| `controlpoint/cloud-keycloak` | `770182232609.dkr.ecr.eu-central-1.amazonaws.com/controlpoint/cloud-keycloak` |

The CloudWatch log group `/controlpoint/cloud-test/deployments` is configured
with 30-day retention. The instance role can write SSM command output to it,
and the API deployment role can filter its events.

**GitHub Actions roles**

The API deployment role is:

`arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-deploy`

It trusts only the immutable GitHub OIDC subject for
`controlpoint-io/sentry360-lab-cloud-api` (organization ID `290781711`,
repository ID `1470723195`), on `refs/heads/main`, with audience
`sts.amazonaws.com`. It can publish to `controlpoint/cloud-api`, inspect
images in the Cloud Web and Keycloak repositories, read deployment logs, and
send SSM deployment commands to instance `i-01670b940de33cdef`. Its SSM
parameter write and delete permissions have been removed.

The Cloud Web publishing role is:

`arn:aws:iam::770182232609:role/controlpoint-ci-lab-cloud-web-push`

It trusts only the immutable GitHub OIDC subject for
`controlpoint-io/sentry360-lab-cloud-web` (organization ID `290781711`,
repository ID `1470723295`), on `refs/heads/main`, with audience
`sts.amazonaws.com`. It can publish to `controlpoint/cloud-web` and
`controlpoint/cloud-keycloak`; it has no access to `controlpoint/cloud-api`.

Both roles use the existing GitHub OIDC provider. Configure the corresponding
workflows to request `id-token: write` only for the trusted deploy job and to
assume the role above. Use immutable, unique image tags. The deploy workflows
should send SSM command output to the configured CloudWatch log group.

**Runtime instance**

Instance `i-01670b940de33cdef` uses role
`arn:aws:iam::770182232609:role/controlpoint-labs-runtime-instance`. It can
authenticate to ECR and pull images from the three SentryTwin repositories.
Its CloudWatch permissions allow the SSM agent to create log streams and
publish command output. Existing backup bucket access is unchanged, and its
one-time SSM parameter permissions have been removed.

The two GitHub deploy keypairs and their server-side clone folders have been
removed. The server will use images from ECR and no longer needs to clone the
application repositories.

We confirmed the instance has Python `3.12.3` and outbound HTTPS connectivity
to Docker Hub, ECR in `eu-central-1`, and regional S3, including the S3 endpoint
used to serve ECR image layers. The AWS CLI is not installed on the host; the
workflow can use the pinned `amazon/aws-cli` container if it needs the CLI.

**Still required**

- Update and run the GitHub Actions workflows using the role ARNs above.
- Deploy the API, web, and Keycloak images and configure the application
  services on the instance.
- Add the production DNS A records for `labs.sentry360.io`,
  `api.labs.sentry360.io`, and `auth.labs.sentry360.io`, all pointing to
  `63.188.9.140`. DNS is managed outside Terraform; Caddy can obtain the
  certificates after the records resolve and the application is configured.

Regards,

DevOps
