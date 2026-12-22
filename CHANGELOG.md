# Changelog

Phase-by-phase history of this repo and the decisions behind it. The
README is the reference; this is the "why it looks like this" log.

## Phase 0 — Repo consolidation

- Started as `eks-httpbin-alb` (Terraform + GitOps + Karpenter + Kyverno on
  EKS) and renamed to `eks-gate-forecast-dr` as it grew into a broader
  platform-engineering piece. The old name survives in a few identifiers
  (Terraform state key, tags, the Argo CD AppProject) on purpose: renaming
  a state key moves state, and that's not worth doing for cosmetics.
- Absorbed the **security-gate concept** (gitleaks, Semgrep, Checkov,
  `npm audit`, blocking vs. soft-fail) from a separate
  `aws-devsecops-pipeline` project. Its CodePipeline / CodeBuild /
  CodeDeploy / EC2 delivery stack was deliberately **not** brought over: it
  would have competed with Argo CD for the CD role. The old repo is
  archived, not deleted.

## Phase 1 — Baseline verification

- The baseline platform — modular Terraform (`network` / `eks` /
  `platform`), `dev` and `prod` environments with separate state, Argo CD
  app-of-apps, Karpenter, Kyverno, kube-prometheus-stack — was deployed and
  tested end to end on real AWS before anything was added.

## Phase 2 — DevSecOps gate

- `.github/workflows/terraform.yml`: four independent scanners in a
  blocking `security-gate` job, then `validate` (fmt, validate for dev,
  prod and bootstrap, tflint, unit tests), then an optional OIDC `plan`.
- **Its first runs blocked this repo.** The workflow landed before the
  Terraform hardening, and Checkov failed the gate with 17 findings
  (gitleaks and Semgrep were clean). Those findings were then fixed where
  cheap (state-bucket multipart abort, security-group descriptions,
  explicit KMS key policy, locked default security group, no public IPs on
  public subnets); the rest became inline, per-resource skips with a
  reason and a documented production fix (README, "Security summary").

## Phase 3 — Predictive scaling (proof of concept)

- KEDA (GitOps) + a forecasting CronJob (GitOps) + IRSA roles for both
  (Terraform).
- The first forecaster was a 60-minute weighted moving average blended
  with "same time yesterday". Replaying the k6 ramp through it showed it
  lagged demand — peaking at 3–6 replicas when 20 were needed, *after*
  the load had gone — so it was replaced with a level / trend / seasonal
  look-ahead and unit tests that replay the ramp.
- The CronJob was reworked to pass the repo's own Kyverno policies
  (read-only root filesystem, CPU limits); Argo CD now ignores
  `spec.replicas` on the httpbin Deployment so it doesn't undo scaling.

## Phase 4 — Disaster recovery (proof of concept)

- DynamoDB Global Tables, a Lambda + API Gateway endpoint in two regions,
  Route 53 health checks and failover records, all behind
  `enable_dr_poc = false` by default.
- The failover name is an API Gateway custom domain (with an ACM
  certificate) in each region; a bare CNAME to `execute-api` would be
  rejected by API Gateway and fail TLS.

## Fixes found in review

- Karpenter nodes could launch into public subnets (the discovery tag was
  on them) and only received the 443-only additional security group; the
  tag is now on private subnets and the EKS-managed cluster security group
  only.
- GitOps `repoURL`s pointed at the pre-rename repo and placeholders, and the
  AppProject didn't permit the KEDA chart or namespace; all fixed.
