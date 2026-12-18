# Deployment runbook: PrestaShop on AWS Free Tier

If you are new to the tools, follow [BEGINNER_GUIDE.md](BEGINNER_GUIDE.md) instead; it explains every click and command. This document is the technical version. How to use it: do the parts in order. Each part says **what** to do and **why** you are doing it, so you can explain it in your write-up and in an interview. Items marked **[SCREENSHOT]** are evidence for your submission.

Time needed: about 90 minutes of work, plus about 25 minutes of waiting (RDS creation, then the PrestaShop install).

---

## 0. Understand the assignment

> Create a new server instance and install PrestaShop on it. It must have a publicly accessible URL (AWS default). Submit (1) the working URL and (2) step-by-step documentation of your implementation, with AWS Console screenshots and the configuration decisions you took. **The database must not be on the same server as the application. Use only AWS Free Tier.**

| Requirement in the brief | How this project meets it | Evidence to submit |
|---|---|---|
| New server instance | EC2 `t3.micro`, created by Terraform | EC2 console screenshot |
| PrestaShop installed **on the instance** | Boot script installs Apache + PHP and unpacks PrestaShop 9.0.3 on the instance, then runs the official installer | `user_data.sh.tftpl`, storefront screenshot |
| Publicly accessible URL, AWS default | Elastic IP + AWS default DNS name `ec2-...compute.amazonaws.com` | The URL itself |
| Database on a different server | Amazon RDS MySQL, private subnets, not publicly accessible | RDS + security group screenshots |
| Free Tier only | `t3.micro`, `db.t3.micro`, 20 GB storage, no NAT gateway, no load balancer, Single-AZ | Billing/Free Tier screenshot |
| Step-by-step documentation | This runbook, adapted into your write-up | Your submitted document |

**Why Terraform, CI/CD and ADRs when the brief only says "install PrestaShop"?** The brief tests whether you can build and explain infrastructure. Doing it as code (repeatable, reviewable) with a pipeline and written decisions is what a cloud/DevOps team does day to day, so it shows the skills for the role. Clicking through the console would also satisfy the brief, but it would be hard to repeat and hard to explain.

---

## 1. Prepare the AWS account

**Why:** it is easy to overspend or get compromised by accident. These steps protect you and show cost awareness.

1. Sign in as the **root user** once, only for these tasks, then stop using root:
   - Enable **MFA** on root (Security credentials).
   - **Billing > Budgets > Create budget** > "Zero spend" template, with your email. **[SCREENSHOT: budget]**
   - **Billing > Free Tier**: note which plan you are on. **[SCREENSHOT: Free Tier page]**
     - Account activated on or after 15 July 2025: Free plan (credits, up to 6 months).
     - Older account: legacy 12-month Free Tier.
2. **IAM > Users > Create user** `terraform-admin`, attach `AdministratorAccess`, enable MFA, and create one **access key** (use case: CLI). You will delete it in part 4.
3. Choose a region. The defaults use `eu-west-1` (Ireland). Use the same region everywhere.

## 2. Install tools and set up the repo

**Why:** Terraform, the AWS CLI and Git are the standard toolchain. The GitHub repo is your portfolio and the trigger for the pipeline.

| Tool | Check |
|---|---|
| Git | `git --version` |
| AWS CLI v2 | `aws --version` |
| Terraform 1.10 or newer | `terraform version` |
| Session Manager plugin (for a server shell) | `session-manager-plugin` |

```bash
aws configure                    # key, secret, region eu-west-1, output json
aws sts get-caller-identity      # should show your terraform-admin user
```

### Pre-flight check (do not skip)

The boot script downloads PrestaShop from GitHub. Confirm the file exists **before** deploying, otherwise the server will build but the shop will not install:

```bash
curl -sIL https://github.com/PrestaShop/PrestaShop/releases/download/9.0.3/prestashop_9.0.3.zip | grep -iE "^(HTTP|content-length)"
```

You want a final `HTTP/2 200` and a file size of tens of megabytes. If you get 404, open <https://github.com/PrestaShop/PrestaShop/releases>, find the latest 9.x release, copy the `.zip` asset link and set `ps_download_url` in `terraform/terraform.tfvars`.

### Create the repo

1. On GitHub create a **public** repo `prestashop-aws` (empty).
2. In the project folder:

```bash
git init -b main
git add . && git commit -m "Initial commit: PrestaShop on AWS with Terraform"
git remote add origin https://github.com/YOUR-USERNAME/prestashop-aws.git
```

3. Check the code before the first push:

```bash
(cd terraform && terraform init -backend=false && terraform fmt -recursive && terraform validate)
(cd bootstrap && terraform init -backend=false && terraform fmt -recursive && terraform validate)
git add . && git commit -m "fmt and provider lock files"
git push -u origin main
```

`validate` must say "Success". If it prints errors, fix them first (paste them to me if you get stuck). The first push will start the pipeline, which fails at the AWS login step. That is expected: AWS does not trust GitHub yet.

## 3. Bootstrap: state bucket and GitHub-to-AWS trust (run once, locally)

**Why:** Terraform must record what it built (the *state*). If that file lives only on your laptop it is easy to lose, and the pipeline could not see it. So we create an S3 bucket for it first. We also let GitHub Actions log in to AWS using **OIDC**, a short-lived token proven by GitHub, instead of storing a permanent access key that could leak.

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # set github_org and github_repo
terraform init
terraform plan        # read it: it lists what will be created
terraform apply       # type yes
```

Save the outputs: `state_bucket`, `github_actions_role_arn`, `region`.

If apply fails with `EntityAlreadyExists` on the OIDC provider, set `create_oidc_provider = false` and apply again.

**[SCREENSHOT: S3 bucket and its Properties (versioning on)]**
**[SCREENSHOT: IAM > Identity providers > token.actions.githubusercontent.com]**
**[SCREENSHOT: IAM > Roles > prestashop-github-actions > Trust relationships]**

## 4. Remove your temporary key and connect GitHub

**Why:** the only long-lived credential you created was the temporary key. Deleting it means nothing permanent can leak, and it is the security story for your write-up: "no stored AWS keys anywhere".

1. IAM > Users > `terraform-admin` > Security credentials > **Deactivate and delete** the access key.
2. GitHub repo > **Settings > Secrets and variables > Actions > Variables > New repository variable**. Add three (they are not secrets):

| Name | Value |
|---|---|
| `AWS_ROLE_ARN` | `github_actions_role_arn` output |
| `AWS_REGION` | `eu-west-1` |
| `TF_STATE_BUCKET` | `state_bucket` output |

3. **Settings > Environments > New environment** named exactly `production`. Tick **Required reviewers** and add yourself: every deployment will then wait for your approval. **[SCREENSHOT: variables and environment]**

## 5. Deploy through the pipeline

**Why:** the pull-request flow shows you review infrastructure changes (the plan) before they happen, then apply on merge. This is standard team practice, and the run history is your proof.

```bash
git checkout -b first-deploy
# Edit terraform/terraform.tfvars: set admin_email to an address you control.
# (The pipeline only runs on changes under terraform/.)
git add . && git commit -m "Set admin email" && git push -u origin first-deploy
```

1. Open a **pull request** into `main`. The `Check and plan` job runs format check, Checkov, validate and plan. Open the run and read the **Summary**: it lists what will be created. **[SCREENSHOT: green checks and the plan summary]**
2. **Merge** the PR. The `Apply` job waits for your approval, then builds everything. It takes 10-15 minutes, mostly RDS. **[SCREENSHOT: successful Apply run]**
3. The run summary prints the **Shop** and **Admin** URLs. Open the shop URL only after the next part's wait.

## 6. Wait, watch the install, and verify

**Why:** after Terraform finishes, the server is still configuring itself (installing Apache and PHP, downloading PrestaShop, running its installer against the database). This takes about 5-10 minutes. Knowing how to watch it is also how you debug.

Open a shell on the server (no SSH needed):

```bash
aws ssm start-session --target <instance_id> --region eu-west-1
sudo tail -f /var/log/user-data.log
```

(No local credentials any more? Use the console instead: EC2 > select the instance > **Connect > Session Manager**.)

The log ends with `user-data complete: shop should be live at http://ec2-...`. Then:

1. Open the **shop URL** in a browser: the default PrestaShop storefront appears. **[SCREENSHOT: storefront with the URL bar visible]**
2. Open the **admin URL** (`/admin-portal`). Log in with your admin email. The password was generated: console > **Systems Manager > Parameter Store > `/prestashop/admin/password` > Show decrypted value**. **[SCREENSHOT: back office dashboard]**
3. Prove the **database is separate**: the RDS console shows `prestashop-db`, a different machine from the EC2 instance.

## 7. Take the AWS Console screenshots

**Why:** the brief asks for screenshots of the AWS Console and your configuration decisions. Screenshots show the real resources exist and are configured as you claim. For each screenshot, write one sentence on *why* that setting matters.

| # | Console page | What to show | Why it matters |
|---|---|---|---|
| 1 | Billing > Free Tier, Budgets | Plan type, budget alert | You stayed in Free Tier and control cost |
| 2 | VPC > Your VPCs, Subnets, Route tables, Internet gateways | 1 public + 2 private subnets; public route to the internet gateway, private has none | Network isolation |
| 3 | EC2 > Security Groups | `prestashop-app-sg` inbound: 80 from anywhere. `prestashop-db-sg` inbound: 3306 from the app SG only | Least privilege; DB unreachable from the internet |
| 4 | EC2 > Instances | `t3.micro`, public IPv4 DNS, IAM role, "IMDSv2: Required" | The application server |
| 5 | EC2 > Elastic IPs | Address associated with the instance | Stable URL (PrestaShop stores its domain at install) |
| 6 | RDS > Databases > `prestashop-db` | Engine MySQL, `db.t3.micro`, **Publicly accessible: No**, Connectivity tab with private subnets | Requirement: DB not on the app server |
| 7 | Systems Manager > Parameter Store | Two SecureString parameters (do not reveal values in the shot) | Secrets are not in code |
| 8 | IAM > Roles | `prestashop-ec2-role` (read two secrets only) | Least privilege for the server |
| 9 | S3 | State bucket | Remote state |
| 10 | GitHub > Actions | PR checks and the merged Apply run | CI/CD evidence |
| 11 | Browser | Storefront and admin dashboard | It works |

Save them in `docs/screenshots/` with names like `01-free-tier.png`. Hide account IDs if you share the repo publicly.

## 8. Write the documentation (what you submit)

**Why:** this is the second thing they grade. They want to see that you can explain *what* you built, *how*, and *why*. A good document is clear enough that someone else could repeat your work.

Create a Word or PDF document with this structure (use the content of this runbook as raw material, in your own words):

1. **Overview**: one paragraph on what you built, plus the architecture diagram (the Mermaid diagram in the README, or a drawing).
2. **Prerequisites and approach**: tools used and why you chose Terraform and a pipeline.
3. **Implementation steps**: numbered, each with its screenshot and one or two sentences (use parts 1-6 here).
4. **Configuration decisions** (the table below).
5. **How to verify**: shop URL, admin URL, how to see the DB is separate.
6. **Security and cost notes**: no stored keys, secrets in Parameter Store, DB private, no NAT, teardown plan.
7. **Limitations and next steps**: HTTP only, single instance, no backups to speak of. Honest limitations score well.
8. **Links**: GitHub repo, live URL.

### Configuration decisions to explain

| Decision | Reason |
|---|---|
| Native install on EC2 (Apache + PHP), not Docker | The brief says install PrestaShop on the instance; it also shows server administration skills |
| PrestaShop 9.0.3 with PHP 8.3 | 9.0.x supports PHP 8.1-8.4; 8.3 is available on Amazon Linux 2023 |
| RDS MySQL 8.4 on private subnets | DB must be on a different server; 8.0 is Extended Support only (paid), 8.4 is the LTS |
| App SG: only port 80 open; DB SG: 3306 only from app SG | Least privilege |
| No NAT gateway | About $32/month and not Free Tier. App is in the public subnet instead |
| Elastic IP | Address must not change after install |
| 2 GB swap file | `t3.micro` has 1 GB RAM; the installer needs more |
| Session Manager instead of SSH | No port 22 open, no key pairs to lose |
| Secrets generated by Terraform, stored in Parameter Store | No passwords in code; free tier |
| GitHub OIDC | No long-lived AWS keys |
| S3 remote state | Shared state for the pipeline; versioned for recovery |
| Custom admin path, installer folder removed | Standard PrestaShop hardening |

ADRs (in `docs/adr/`) are the longer form of this table: context, decision, alternatives, consequences. Send me your template and I will draft them.

## 9. Submit and keep it running

1. **Submit** the shop URL and your document.
2. **Do not destroy** the environment until you have confirmation that it has been reviewed. They will open the URL.
3. Check it works on your phone or another network, and that the page loads without a security warning from your browser. (Browsers mark plain HTTP as "Not secure". That is expected here and is listed under limitations.)

## 10. Tear down

**Why:** an idle environment uses up credits. Cleaning up is part of good cloud practice.

1. GitHub > **Actions > terraform > Run workflow > action: destroy**.
2. In the console, confirm EC2, RDS and the Elastic IP are gone. An unattached Elastic IP is billed.
3. Optional: empty the state bucket in S3, then `cd bootstrap && terraform destroy`.

---

## If something goes wrong

### Pipeline failures

| Symptom | Likely cause and fix |
|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | `github_org`/`github_repo` in bootstrap do not match your repo exactly (case-sensitive), or the job is not in the `production` environment. Fix, re-apply bootstrap. |
| `Credentials could not be loaded` | Repo variables `AWS_ROLE_ARN` or `AWS_REGION` are missing or misspelled. |
| `terraform init` cannot find the bucket | `TF_STATE_BUCKET` is wrong. Copy the exact bootstrap output. |
| `Cannot find version 8.4 for mysql` | Not offered in your region. Run `aws rds describe-db-engine-versions --engine mysql --query "DBEngineVersions[].EngineVersion"` and set `db_engine_version`. |
| `FreeTierRestrictionError` | Keep `db.t3.micro`, 20 GB, no Multi-AZ, backup retention 1. |
| Instance type not eligible | Set `instance_type` to a type your Free Tier page lists (for example `t2.micro`). |
| Bootstrap: bucket name taken | Change `project` in both tfvars files. |

### Server failures (shell in, then read the logs)

```bash
sudo tail -100 /var/log/user-data.log     # the boot script, step by step
sudo cloud-init status --long
sudo tail -50 /var/log/httpd/error_log
sudo systemctl status httpd php-fpm
```

| Symptom | Likely cause and fix |
|---|---|
| Log says `ERROR: missing PHP modules: ...` | An Amazon Linux package name differs. Install the missing module with `sudo dnf search php8.3 \| grep <name>`, then fix the package list in the script. |
| `curl: (22) ... 404` while downloading | Wrong PrestaShop URL. Do the pre-flight check in part 2 and set `ps_download_url`. |
| Installer reports it cannot connect to the database | Check RDS is `available` and the DB SG allows 3306 from the app SG. |
| Installer fails with an authentication or SSL error | MySQL 8.4 and this PrestaShop disagree. Set `db_engine_version` to a 8.x minor your region offers, or switch the engine to `mariadb` 10.11 in `database.tf`. |
| Browser shows the Apache test page or downloads a `.php` file | PHP is not wired to Apache. Check `/etc/httpd/conf.d/` for a PHP handler and that `php-fpm` is running. |
| Shop loads but links go to the wrong address | Installed under a different domain. Re-run the install (below). |
| Back office URL gives 404 | Check `ls /var/www/html` for the renamed folder: it should be `admin-portal`. |
| Installer says tables already exist | Handled: the script uses `--db_clear=1`, which wipes the shop tables on re-install. |

### Re-running the install after fixing the script

Edit `terraform/user_data.sh.tftpl` (even adding a comment line), commit, open a PR and merge. Terraform **replaces the instance** with the new script, the Elastic IP re-attaches, and the URL stays the same. This is faster than debugging by hand on the server.

## Cost watch

Free Tier depends on your account type, so verify under Billing > Free Tier. Even on the credit-based plan, an idle environment consumes credits, so destroy it after the review. Public IPv4 addresses (including the Elastic IP) are billed hourly outside of free allowances.
