# Beginner's step-by-step guide

This guide assumes you have never used Terraform, GitHub Actions or the command line for AWS. Follow it top to bottom, do not skip steps, and tick each one off as you go. The shorter, more technical version is `DEPLOYMENT.md`, which explains the design decisions.

**The big picture in one paragraph.** You will describe your servers in text files (Terraform code). You will upload those files to GitHub. GitHub will then build the servers in AWS for you automatically (the pipeline). You never click "Create instance" in the AWS console: you only use the console to *look at* what was built and take screenshots.

**How long:** about 2 hours the first time, plus waiting.

---

## Words you will see

| Word | Plain meaning |
|---|---|
| **Terminal** | A window where you type commands instead of clicking. Inside VS Code you can open one. |
| **Command** | A line you type in the terminal and run with Enter. |
| **Terraform** | A tool that reads your text files and creates AWS resources from them. |
| **Repository (repo)** | A project folder stored on GitHub. |
| **Commit** | A saved snapshot of your files. |
| **Push** | Upload your commits to GitHub. |
| **Branch** | A separate copy of the project to try changes safely. `main` is the official one. |
| **Pull request (PR)** | A request to merge your branch into `main`. Review happens here. |
| **Pipeline / GitHub Actions** | Robots on GitHub that run steps for you whenever you push or merge. |
| **Plan** | Terraform's preview of what it *would* build. Builds nothing. |
| **Apply** | Terraform actually builds it. |
| **State** | Terraform's notebook of what it has built. |
| **Region** | Which AWS data centre. We use **Ireland (`eu-west-1`)**. |

---

## Part A. Set up your computer

### A1. Install VS Code

1. Go to <https://code.visualstudio.com> and click **Download**. Run the installer. Accept the defaults.
2. Open **Visual Studio Code**.

### A2. Install the tools (Windows)

These instructions are for **Windows 10 or 11**. (Mac users: see the box below.)

1. Press the **Windows key**, type `PowerShell`, right-click **Windows PowerShell**, choose **Run as administrator**, and click Yes.
2. Copy and paste these four lines **one at a time**, pressing Enter after each. Wait for each to finish. If it asks to agree to terms, type `Y` and press Enter.

```powershell
winget install --id Git.Git -e
winget install --id Amazon.AWSCLI -e
winget install --id Hashicorp.Terraform -e
winget install --id Microsoft.VisualStudioCode -e
```

3. **Close PowerShell and close VS Code completely.** This is important: your computer only notices the new tools after a restart of the program.

> **Mac users:** open the Terminal app and run `brew install git awscli` and then `brew tap hashicorp/tap && brew install hashicorp/tap/terraform`. If you do not have Homebrew, install it first from <https://brew.sh>.
>
> **If `winget` is not recognised:** install each tool from its website instead: <https://git-scm.com/downloads>, <https://aws.amazon.com/cli/>, and <https://developer.hashicorp.com/terraform/install> (choose Windows, AMD64, download the zip, and ask me how to add it to PATH).

### A3. Open the terminal inside VS Code and choose "Git Bash"

All commands in this guide are written for **Git Bash**, a terminal installed with Git. Using it everywhere means every command works the same on any computer.

1. Open VS Code.
2. In the top menu click **Terminal > New Terminal**. A panel opens at the bottom.
3. On the right side of that panel, click the small **down arrow** next to the `+` icon and pick **Git Bash**. (If you do not see it, close and reopen VS Code.)
4. To make it the default: click the same arrow > **Select Default Profile** > **Git Bash**.

**Tip:** the shortcut to open or hide the terminal is `Ctrl` + `` ` `` (the key above Tab).

### A4. Check the tools are installed

In the VS Code terminal, run these three commands, one at a time:

```bash
git --version
aws --version
terraform version
```

**You should see** version numbers, like `git version 2.4x`, `aws-cli/2.x`, and `Terraform v1.1x` (it must be **1.10 or higher**). If any says "command not found", restart VS Code. If it still fails, redo A2 for that tool.

### A5. Install two helpful VS Code extensions

1. On the left side click the **Extensions** icon (four squares).
2. Search for **HashiCorp Terraform**, click **Install**.
3. Search for **YAML** (by Red Hat), click **Install**.

They colour the code and underline mistakes.

### A6. Put the project on your computer

1. Download `prestashop-aws.zip` from our chat.
2. Create a folder for your work, for example `C:\Users\YourName\projects`.
3. **Right-click the zip > Extract All...** into that folder. You get a folder named `prestashop-aws`.
4. In VS Code: **File > Open Folder...**, select the `prestashop-aws` folder, click **Select Folder**. If it asks "Do you trust the authors?", click **Yes**.
5. Open a new terminal (**Terminal > New Terminal**). Run:

```bash
pwd
ls
```

`pwd` shows where you are and should end with `prestashop-aws`. `ls` lists the files: you should see `bootstrap`, `terraform`, `docs`, `README.md`.

**Every command in this guide is run from here unless it says to `cd` somewhere else.** `cd folder` goes into a folder, `cd ..` goes back up one.

6. Look at the left sidebar (the Explorer). Click around: `bootstrap/` is the one-time setup, `terraform/` is the shop, `.github/workflows/` is the pipeline. You do not need to understand every line yet.

### A7. Make sure files use the right line endings

Linux servers need "LF" line endings. At the bottom right of VS Code, when you open a file such as `terraform/user_data.sh.tftpl`, you should see **LF**. If you see **CRLF**, click it and choose **LF**, then save. (The project also contains a `.gitattributes` file that protects you from this.)

---

## Part B. Set up AWS

### B1. Create the account and switch to the right region

1. Sign in at <https://console.aws.amazon.com> (create an account first if needed; you need a card and a phone number).
2. **Top right corner** shows a region name. Click it and choose **Europe (Ireland) eu-west-1**.

> **The most common beginner mistake:** the console only shows resources from the region selected at the top right. If you cannot find your server later, check you are on **Ireland**.

### B2. Turn on MFA for the root user (the email you signed up with)

1. Click your **account name** (top right) > **Security credentials**.
2. Under **Multi-factor authentication (MFA)** click **Assign MFA device**.
3. Name it, choose **Authenticator app**, click Next, and scan the QR code with Google Authenticator or Microsoft Authenticator. Type two consecutive codes. Click **Add MFA**.

### B3. Create a zero-spend budget alert

1. In the search bar at the top type **Budgets** and open **Billing and Cost Management > Budgets**.
2. Click **Create budget**. Choose **Use a template (simplified)** > **Zero spend budget**.
3. Enter a name and your email. Click **Create budget**.

**[SCREENSHOT 1: the budget page]**

4. Search **Free Tier** in the top bar, open it. **[SCREENSHOT 2: your Free Tier page]**

### B4. Create a temporary admin user for your computer

**Why:** your laptop needs permission to run the one-time setup. You will delete this key later.

1. Search for **IAM** and open it. Click **Users** > **Create user**.
2. User name: `terraform-admin`. Click **Next**.
3. Choose **Attach policies directly**. In the search box type `AdministratorAccess`, tick it. Click **Next** > **Create user**.
4. Click the user name `terraform-admin` in the list.
5. Open the **Security credentials** tab. Click **Assign MFA device** and repeat the MFA steps from B2.
6. Still on that tab, scroll to **Access keys** > **Create access key**.
7. Choose **Command Line Interface (CLI)**, tick the confirmation box at the bottom, click **Next** > **Create access key**.
8. You now see an **Access key ID** and a **Secret access key**. Click **Download .csv file** (you cannot see the secret again later). Keep this page open for the next step.

### B5. Tell your computer about the key

In the VS Code terminal:

```bash
aws configure
```

It asks four questions. Type each answer and press Enter:

| Question | What to type |
|---|---|
| AWS Access Key ID | paste the Access key ID |
| AWS Secret Access Key | paste the Secret access key (nothing shows while you paste: that is normal) |
| Default region name | `eu-west-1` |
| Default output format | `json` |

Now test it:

```bash
aws sts get-caller-identity
```

**You should see** a block of text containing `"Arn": "arn:aws:iam::123456789012:user/terraform-admin"`. If you see an error about credentials, run `aws configure` again and re-paste carefully (no spaces at the start or end).

---

## Part C. Set up GitHub

### C1. Create an account and the repository

1. Create a free account at <https://github.com> if you do not have one. Remember your **exact username** (capital letters matter later).
2. Click the **+** icon (top right) > **New repository**.
3. Repository name: `prestashop-aws`. Choose **Public**.
4. **Do not** tick "Add a README", "gitignore" or "license" (the project already has them). Click **Create repository**.
5. Leave this page open: it shows your repository address, like `https://github.com/YOURNAME/prestashop-aws.git`.

### C2. Tell Git who you are (once per computer)

```bash
git config --global user.name "Your Name"
git config --global user.email "the-email-you-used-on-github@example.com"
```

### C3. Check the PrestaShop download exists (pre-flight)

The server will download PrestaShop from GitHub when it starts. Make sure the file exists now:

```bash
curl -sIL https://github.com/PrestaShop/PrestaShop/releases/download/9.0.3/prestashop_9.0.3.zip | grep -iE "^(HTTP|content-length)"
```

**You should see** lines ending with `HTTP/2 200` and a `content-length` of tens of millions (the file size in bytes).

**If you see `404`:** the file name is different. Open <https://github.com/PrestaShop/PrestaShop/releases> in your browser, find the newest **9.x** release, and under **Assets** right-click the `.zip` file > **Copy link address**. Then open `terraform/terraform.tfvars` in VS Code and add this line at the bottom (paste your link):

```
ps_download_url = "PASTE-THE-LINK-HERE"
```

Save with `Ctrl + S`.

### C4. Check the code for mistakes before uploading

Run these one by one. Each one is explained:

```bash
cd terraform
terraform init -backend=false
```

*(Downloads the AWS "plug-in" Terraform needs. `-backend=false` means "do not connect to the state bucket yet; it does not exist.")* You should see `Terraform has been successfully initialized!`.

```bash
terraform fmt -recursive
terraform validate
```

*(`fmt` tidies the spacing of the code. `validate` checks the code is correct.)* You should see **`Success! The configuration is valid.`**

Now the same for the bootstrap folder:

```bash
cd ../bootstrap
terraform init -backend=false
terraform fmt -recursive
terraform validate
cd ..
```

`cd ..` brings you back to the main folder. Run `pwd` to confirm it ends with `prestashop-aws`.

**If `validate` shows an error:** do not continue. Copy the *whole red message* and paste it to me.

### C5. Upload the project to GitHub

Replace `YOURNAME` with your GitHub username:

```bash
git init -b main
git add .
git commit -m "Initial commit: PrestaShop on AWS with Terraform"
git remote add origin https://github.com/YOURNAME/prestashop-aws.git
git push -u origin main
```

What each line does: `git init` starts tracking the folder; `git add .` selects all files; `git commit` saves the snapshot; `git remote add` links to your GitHub repo; `git push` uploads.

**Signing in:** on Windows a browser window opens asking you to sign in to GitHub. Do so and approve. If instead the terminal asks for a **password**, GitHub does not accept your normal password there. Create a token: GitHub > your profile picture > **Settings** > **Developer settings** > **Personal access tokens** > **Tokens (classic)** > **Generate new token (classic)**, tick **repo** and **workflow**, generate, and paste the token as the password.

Refresh your GitHub repo page: your files are there. Click the **Actions** tab: a run named *terraform* probably started and **will fail (red)**. That is expected, because AWS does not trust GitHub yet. We fix that in Part D.

---

## Part D. Build the one-time foundation (the "bootstrap")

**What "run the bootstrap once" means:** the pipeline needs two things to exist *before* it can work: a storage bucket for Terraform's notebook (state) and a permission that lets GitHub log in to AWS. Those cannot be created by the pipeline itself (chicken and egg), so you create them once from your own computer, using the temporary key from B4. That is all "bootstrap" means.

### D1. Fill in your details

1. In the VS Code sidebar open the `bootstrap` folder. You will see `terraform.tfvars.example`.
2. In the terminal:

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars
```

3. In the sidebar click the new file **`terraform.tfvars`** and edit it:

```
region      = "eu-west-1"
project     = "prestashop"
github_org  = "YOURNAME"        <- your GitHub username, exactly as on GitHub
github_repo = "prestashop-aws"  <- the repository name

create_oidc_provider = true
```

Save with `Ctrl + S`.

### D2. Run it

```bash
terraform init
```

*(Connects Terraform to AWS. Expect "Terraform has been successfully initialized!")*

```bash
terraform plan
```

*(Preview. Scroll through: it should say about `Plan: 10 to add, 0 to change, 0 to destroy`. Nothing is built yet.)*

```bash
terraform apply
```

It shows the plan again and asks **`Do you want to perform these actions?`**. Type `yes` and press Enter. It takes under a minute.

**You should see:** `Apply complete!` followed by three outputs:

```
github_actions_role_arn = "arn:aws:iam::123456789012:role/prestashop-github-actions"
region = "eu-west-1"
state_bucket = "prestashop-tfstate-123456789012"
```

**Copy these three values into a notepad.** You can show them again any time with `terraform output`.

**If you see `EntityAlreadyExists` about the OpenID provider:** your account already has one. Change `create_oidc_provider` to `false` in `terraform.tfvars`, save, and run `terraform apply` again.

**If you see `BucketAlreadyExists`:** change `project` to something unique like `prestashop-yourname` and run again.

Go back to the main folder:

```bash
cd ..
```

**[SCREENSHOT 3: AWS console > S3 > your bucket, then the Properties tab showing Versioning: Enabled]**
**[SCREENSHOT 4: IAM > Identity providers > token.actions.githubusercontent.com]**
**[SCREENSHOT 5: IAM > Roles > prestashop-github-actions > Trust relationships tab]**

### D3. Delete the temporary key

You no longer need it. In the AWS console: **IAM > Users > terraform-admin > Security credentials > Access keys > Actions > Deactivate**, then **Delete**.

From now on everything is built by GitHub, with no passwords stored anywhere.

---

## Part E. Connect GitHub to AWS

### E1. Add three variables

1. On your GitHub repo page click **Settings** (top row of tabs).
2. Left menu: **Secrets and variables > Actions**.
3. Click the **Variables** tab (not Secrets) > **New repository variable**. Add these three, one at a time (Name, then Value, then **Add variable**):

| Name (type exactly) | Value |
|---|---|
| `AWS_ROLE_ARN` | the `github_actions_role_arn` value |
| `AWS_REGION` | `eu-west-1` |
| `TF_STATE_BUCKET` | the `state_bucket` value |

### E2. Create the approval gate

1. Left menu: **Environments** > **New environment**.
2. Name it exactly `production`. Click **Configure environment**.
3. Tick **Required reviewers**, type your own GitHub username, select yourself, click **Save protection rules**.

This makes GitHub wait for your approval before building anything in AWS.

**[SCREENSHOT 6: the Variables page and the production environment]**

---

## Part F. Deploy the shop

### F1. Make a change on a new branch

1. Back in the VS Code terminal (in the main folder):

```bash
git checkout -b first-deploy
```

*(Creates a branch called `first-deploy` and moves you onto it.)*

2. In the sidebar open `terraform/terraform.tfvars`. Change the `admin_email` line to **an email you can read**:

```
admin_email = "yourname@gmail.com"
```

Save with `Ctrl + S`. *(The pipeline only reacts to changes inside the `terraform/` folder, which is why we change this file.)*

3. Save and upload:

```bash
git add .
git commit -m "Set admin email"
git push -u origin first-deploy
```

### F2. Open a pull request and read the plan

1. Go to your repo page on GitHub. A yellow banner says **"first-deploy had recent pushes"** with a button **Compare & pull request**. Click it, then click **Create pull request**.
2. Scroll down: you see checks running with yellow circles. Wait 2-3 minutes until they turn into green ticks. Click **Details** next to *Check and plan*.
3. On the left click **Summary**. Scroll to **Terraform plan**. It lists everything that will be created (a VPC, subnets, security groups, an RDS database, an EC2 instance, and so on) and ends with about `Plan: 25 to add, 0 to change, 0 to destroy`.

**[SCREENSHOT 7: the PR with green checks and the plan summary]**

**If a check is red:** click it, find the red step, copy its error message, and send it to me. The common causes are listed in `DEPLOYMENT.md` under "Pipeline failures". The Checkov security scan may list warnings; those do not block anything.

### F3. Merge and approve

1. Back on the pull request page click **Merge pull request** > **Confirm merge**.
2. Click the **Actions** tab. A new run starts on `main`. Click it.
3. It shows **"Waiting for approval"**. Click **Review deployments**, tick **production**, click **Approve and deploy**.
4. Wait about 10-15 minutes. The RDS database is the slow part. When the **Apply** job is green, click the run's **Summary**: it prints the **Shop** and **Admin** web addresses.

**[SCREENSHOT 8: the successful Apply run]**

**Write the Shop URL down.** It looks like `http://ec2-34-xx-xx-xx.eu-west-1.compute.amazonaws.com`.

---

## Part G. Wait for the install and check it works

The server is now installing PrestaShop by itself (Apache, PHP, downloading the shop, running its installer). It needs **5-10 more minutes**. Meanwhile you can watch it.

### G1. Open a shell on the server (no passwords or keys needed)

1. AWS console, region **Ireland**. Search **EC2** > **Instances**.
2. Tick the instance named **`prestashop-app`**. Click **Connect** (top right).
3. Choose the **Session Manager** tab > **Connect**.
   - If the Connect button is greyed out or it says the agent is not available, wait 3 minutes and refresh the page.
4. A black terminal opens in your browser, on the server. Type:

```bash
sudo tail -f /var/log/user-data.log
```

You see the install progress scroll by. When you see **`user-data complete: shop should be live at http://ec2-...`**, press `Ctrl + C` to stop watching.

**If you see `ERROR:` in the log:** copy the last 30 lines and send them to me. `DEPLOYMENT.md` has a table of known errors.

### G2. Open the shop

Paste the **Shop URL** into your browser. You should see the default PrestaShop shop with demo-style pages. The browser will say **"Not secure"**: expected, because we use plain HTTP.

**[SCREENSHOT 9: the storefront with the whole URL bar visible]**

### G3. Log in to the back office

1. Open the **Admin URL** (the shop URL followed by `/admin-portal`).
2. **Email:** the one you set in F1.
3. **Password:** it was generated and stored safely. In the AWS console search **Systems Manager** > left menu **Parameter Store** > click `/prestashop/admin/password` > click **Show** next to *Value*. Copy it.

**[SCREENSHOT 10: the back office dashboard]**

---

## Part H. Take your AWS Console screenshots

**How to take a screenshot:** Windows: `Windows key + Shift + S`, drag a box, then paste into Paint or save from the notification. Mac: `Cmd + Shift + 4`. Save them in the folder `docs/screenshots` with clear names such as `11-security-groups.png`.

For every screenshot make sure the **region (Ireland) at the top right** and the **page title** are visible. Hide your account ID if you will make the repo public.

| # | Where to click | What to show |
|---|---|---|
| 11 | **VPC > Your VPCs** | `prestashop-vpc` |
| 12 | **VPC > Subnets** | 1 public + 2 private subnets |
| 13 | **VPC > Route tables** > select `prestashop-public-rt` > **Routes** tab | `0.0.0.0/0` goes to an internet gateway |
| 14 | **EC2 > Security Groups** > `prestashop-app-sg` > **Inbound rules** | Port 80 open to the internet |
| 15 | **EC2 > Security Groups** > `prestashop-db-sg` > **Inbound rules** | Port 3306 only from the app security group |
| 16 | **EC2 > Instances** > select the instance | Type `t3.micro`, public DNS, IAM role |
| 17 | **EC2 > Elastic IPs** | The IP attached to your instance |
| 18 | **RDS > Databases** > `prestashop-db` > **Connectivity & security** tab | **Publicly accessible: No**, in private subnets |
| 19 | **Systems Manager > Parameter Store** | The two parameters (do not click Show) |
| 20 | **IAM > Roles** > `prestashop-ec2-role` | Permissions: SSM and read of two secrets |
| 21 | **GitHub > Actions** | The PR run and the Apply run |

For each one, write a sentence in your notes about what it proves (the "why it matters" column in `DEPLOYMENT.md`, part 7, gives you the wording).

---

## Part I. Write the documentation you submit

Open Word (or Google Docs, then download as PDF). Use these headings and write in your own words. Aim for 6-10 pages.

1. **Overview.** What you built, in one paragraph. Paste the architecture diagram.
2. **Tools used and why.** AWS Free Tier, Terraform, GitHub Actions, and a sentence each on the reason.
3. **Implementation, step by step.** Follow Parts B to G of this guide. For each step: what you did, a screenshot, and one sentence on why.
4. **Configuration decisions.** Copy the table from `DEPLOYMENT.md` (part 8) and rewrite it in your words.
5. **How to verify.** Shop URL, admin URL, how the screenshots show the database is separate.
6. **Security and cost.** No stored keys, secrets in Parameter Store, database private, no NAT gateway, plan to destroy afterwards.
7. **Limitations.** HTTP only, one server, no high availability. Honesty here looks professional.
8. **Links.** Your GitHub repo and the live URL.

### Draw the architecture diagram

The README on GitHub already renders one automatically: open the repo's **README.md** on github.com and take a screenshot. Or ask me and I will make you a cleaner drawing.

---

## Part J. Submit, then clean up

1. **Submit** the shop URL and your document.
2. **Leave it running** until you are told it has been reviewed. The assessors will visit the URL.
3. **Check it from another device** (your phone on mobile data) before you send it.
4. **When reviewed, shut it down to stop using credits:** GitHub > **Actions** tab > left side **terraform** > **Run workflow** > choose **destroy** > **Run workflow** > approve the deployment as in F3. Then in AWS, check EC2, RDS and Elastic IPs are empty.

---

## When you are stuck

1. **Read the last red message.** Almost every problem is one clear sentence in red.
2. **Copy the text, do not describe it.** Paste the exact error to me, plus which step you were on.
3. **Common beginner problems:**

| Problem | Fix |
|---|---|
| "command not found" | Close VS Code fully and reopen. Or the install did not finish: redo it. |
| Cannot find the server in the console | Check the region at the top right says **Ireland**. |
| Terminal asks for a password when you push | Use a personal access token (see C5). |
| Pipeline red at "Configure AWS credentials" | A variable name is misspelled in E1, or `github_org` in bootstrap does not match your GitHub username exactly. Fix and re-run. |
| Shop page does not load right after "Apply" is green | Normal: wait 5-10 minutes and watch the log (G1). |
| You pasted something wrong and want to start over | Tell me which part. Nothing here is permanent: `destroy` removes it all. |
