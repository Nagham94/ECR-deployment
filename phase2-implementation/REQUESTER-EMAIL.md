Subject: Keycloak port forwarding access fixed

Hi Abdelrahman,

I found and corrected the cause of the Session Manager port-forwarding denial.
The permission set had the AWS-owned Session Manager document ARNs formatted
with an account ID. AWS-owned documents require an empty account field in the
ARN, so the policy now uses:

- `arn:aws:ssm:eu-central-1::document/AWS-StartPortForwardingSession`
- `arn:aws:ssm:eu-central-1::document/SSM-SessionManagerRunShell`

I updated the `ControlPointLabsRuntimeSession` permission set and successfully
reprovisioned it to account `770182232609`. Shell and port-forward access remain
limited to instance `i-01670b940de33cdef`, and session management is limited to
sessions started by your own SSO identity.

Please refresh your AWS CLI SSO session, then retry the port forward:

```sh
aws sso login --profile labs-runtime
aws ssm start-session --profile labs-runtime --target i-01670b940de33cdef --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["8081"],"localPortNumber":["8081"]}' --region eu-central-1
```

With the session connected, open `http://localhost:8081` to reach Keycloak on
the server's loopback interface. No password or long-lived access key is
needed. Please let me know if the retry still returns an authorization error.

Regards,

Nagham
