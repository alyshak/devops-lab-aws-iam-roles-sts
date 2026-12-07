<p align="center"><img src="assets/banner.svg" alt="AWS IAM: The Keys in the Code" width="100%"></p>

| | |
|-|-|
| **Time** | 60-75 min |
| **Cost** | free |
| **You need** | An AWS administrator user (the IAM lab), the AWS CLI v2 configured for it, Python 3 and a terminal |

## How this lab works

1. **Fork** this repository to your own GitHub account (button at the top right).
2. Clone **your fork** in your Ubuntu environment (WSL on Windows, your OrbStack machine on Mac).
3. Read the lab below (the same text is in [`LAB.md`](LAB.md)) and follow the mission. A word in angle brackets in a command, like `<handle>` or `<id>`, is a placeholder: replace it, brackets included, with your own value.
4. Answer the questions in [`SUBMISSION.md`](SUBMISSION.md). Where a question asks for output, paste it in a code block. No screenshots needed.
5. Commit and push. Open the **Actions** tab of your fork (click *I understand my workflows, go ahead and enable them* the first time). The **Lab check** shows what is still missing.
6. When the check is green, **submit the URL of your fork** in the course platform.

> [!NOTE]
> The check only looks at your answers and any files the lab asks you to commit. Your instructor reads your work and may ask you to explain any line.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

**In short:** a program uses a password-like access key that leaked a year ago. You switch the key off, then give the program a role instead: AWS hands it short-lived credentials that can do only one thing.

| You start with | You finish with |
|----------------|-----------------|
| an IAM user whose access key sits in a config file anyone can read | the key deactivated, a role `clippy-export-writer-<handle>` that works through STS, and a clean teardown |

## 🎬 The situation

<p align="center"><img src="assets/gifs/situation.gif?v=d1e83742" width="300" alt="A long-lived key replaced by a temporary credential that expires"></p>

Clippy has an export job that writes customer data to an S3 bucket. It logs in with an IAM user's access key, created a year ago and committed to the repository, so everyone who cloned the code can read the customer list. A scan flagged it this morning. Your two answers: first **stop the bleeding** (the key must stop working), then **fix the design** (the job gets temporary credentials from a role and never holds a long-lived key again).

> [!IMPORTANT]
> **Your mission**
> - See, with your own eyes, what the leaked key can do
> - Deactivate it, the way you would in the first ten minutes of an incident
> - Create the role `clippy-export-writer-<handle>`: a **trust policy** (who may become it) and a **permission policy** (what it may do)
> - Assume it with STS and prove what the temporary credentials can and cannot do
> - Tear everything down and prove it

**Time:** 60-75 min | **Cost:** free | **You need:** an AWS administrator user, the AWS CLI v2 configured for it, Python 3 and a terminal.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Words you will meet

| Word | In plain words |
|------|----------------|
| **access key** | a long-lived ID and secret that a program uses to log in. It never expires by itself |
| **role** | an identity with **no password and no key** that something trusted can temporarily *become* |
| **STS** | the AWS service that hands out short-lived credentials (`aws sts assume-role`) |
| **trust policy** | the document on the role that answers "**who** may become me?" |
| **permission policy** | the document on the role that answers "**what** may I do once someone is me?" |
| **session token** | the third part of temporary credentials, next to the key ID and the secret. Without it they do not work |
| **implicit deny** | in AWS everything is forbidden unless something allows it |

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 0 - Set the scene

1. **Fork** this repository, clone it, and create the scene:

```bash
./setup.sh
```

Run it **without** `sudo`.

Everyone on the course shares one AWS account, so every name carries **your handle** (your IAM user name, shortened; `setup.sh` prints it, or run `bash .lab/handle.sh`). Wherever this page says `<handle>`, use that word. Never touch something that carries someone else's. It creates the bucket `clippy-iamlab-<handle>-<your account id>` (with a private customer list in `private/` and nothing in `exports/`), the IAM user `clippy-export-legacy-<handle>`, and writes that user's access key to `.legacy-key.env` (gitignored; in the story, this is the file that was committed).

2. Look at the user and its policy in the **IAM console**: **IAM → Users →** `clippy-export-legacy-<handle>`, tab **Permissions** (click the policy to read its JSON) and tab **Security credentials** (the access key, status **Active**). What can it do? Which resources does it name?

> [!TIP]
> **Keep one terminal for the whole lab.** The commands below use two variables, `B` (the bucket) and `A` (your account id), that you set once in Part 1. If you open a new terminal, paste the two `A=` / `B=` lines again.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 1 - What the leak allows

<p align="center"><img src="assets/gifs/recon.gif?v=73d1f9f7" width="640" alt="Terminal: the leaked key still lists the bucket and reads the private customer list"></p>

Use the leaked key from a shell that does **not** have your own credentials (the subshell below loads only the old key):

```bash
A=$(aws sts get-caller-identity --query Account --output text)
B=clippy-iamlab-$(bash .lab/handle.sh)-$A
( set -a; . ./.legacy-key.env; set +a
  aws sts get-caller-identity
  aws s3 ls s3://$B/
  aws s3 cp s3://$B/private/customers.txt - )
```

**You should see** the identity of `clippy-export-legacy-<handle>`, the (empty) bucket listing with a `PRE private/` folder, and the contents of the customer list: the leaked key can read the customers. That is the problem.

> [!NOTE]
> **Think** `aws sts get-caller-identity` works with any valid credentials and needs no permission. Why is that useful to an attacker, and to you?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 2 - First answer: stop the bleeding

In an incident the order matters: **cut the access first, investigate second**. Make the leaked key unusable without deleting it (so the evidence stays):

```bash
aws iam list-access-keys --user-name clippy-export-legacy-<handle>
aws iam update-access-key --user-name clippy-export-legacy-<handle> --access-key-id <the key id> --status Inactive
```

(The key id is the value that starts with `AKIA` in the first command's output. In the console: **IAM → Users →** the legacy user **→ Security credentials → Actions → Deactivate**.) Run Part 1 again. What do you see now? (You should get an error such as `InvalidClientTokenId` or `AuthFailure`: the key is dead.)

> [!NOTE]
> **Think** The key was committed to git a year ago. Deactivating it fixes the *key*. List what else you would do in the first ten minutes (the repository history, CloudTrail, other places the key was copied to). Why is deleting the file in a new commit not enough?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 3 - Second answer: build the role

Create the role `clippy-export-writer-<handle>`. The console route: **IAM → Roles → Create role →** *Trusted entity type* **Custom trust policy** (paste the trust document), **Next**, skip the managed policies, name it, create it, then open the role and **Add permissions → Create inline policy → JSON**. The CLI route is in the box below. Either is fine; the rules are:

1. **Trust policy**: who is allowed to assume the role. Trust **one** principal: your own identity (the ARN printed by `aws sts get-caller-identity`; for an assumed role or SSO session, the ARN of the *role*, not of the session). `Principal: "*"` would let anyone in the world try.
2. **Maximum session duration**: 1 hour.
3. **Permission policy** (inline): allow **exactly one action**, `s3:PutObject`, on **exactly one resource**: the folder `exports/` of the bucket (`arn:aws:s3:::clippy-iamlab-<handle>-<account id>/exports/*`). No `s3:*`, no `Resource: "*"`, no managed policies.

> [!NOTE]
> **Think** The permission policy and the trust policy are two different documents with two different questions. Say in one sentence what question each answers. If you swapped them by mistake, which error would you get?

<details>
<summary>Show the shape of the two documents and the CLI commands</summary>

Save the trust policy as `trust.json` (replace the placeholder with **your** ARN from `aws sts get-caller-identity`) and the permission policy as `perm.json` (the bucket name is in `$B` from Part 1):

```json
{ "Version": "2012-10-17",
  "Statement": [ { "Effect": "Allow",
                   "Principal": { "AWS": "YOUR-ARN-HERE" },
                   "Action": "sts:AssumeRole" } ] }
```

```json
{ "Version": "2012-10-17",
  "Statement": [ { "Effect": "Allow",
                   "Action": "s3:PutObject",
                   "Resource": "arn:aws:s3:::YOUR-BUCKET/exports/*" } ] }
```

```bash
aws iam create-role --role-name clippy-export-writer-<handle> \
  --assume-role-policy-document file://trust.json --max-session-duration 3600
aws iam put-role-policy --role-name clippy-export-writer-<handle> \
  --policy-name export-write --policy-document file://perm.json
```

Notice that the trust policy has a `Principal` (who) and the permission policy has a `Resource` (on what). If you ever put them in the wrong place, AWS tells you.

</details>

Wait ten seconds (IAM is eventually consistent).

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 4 - Become the role

Assuming a role means asking STS for temporary credentials. Try the raw call once, to see what comes back:

```bash
aws sts assume-role --role-arn arn:aws:iam::$A:role/clippy-export-writer-<handle> \
  --role-session-name export-job --duration-seconds 900
```

The answer holds three values: `AccessKeyId`, `SecretAccessKey` and **`SessionToken`**, plus an `Expiration` about 15 minutes away. To use them, a program puts them in three environment variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`). Do it inside a **subshell**, the part between `( ... )`, so the variables disappear when it ends and your own terminal never becomes the role.

> [!IMPORTANT]
> **Copy this whole block and paste it at once.** Everything between the parentheses runs *as the role*; when the closing `)` is reached you are yourself again. Replace `<handle>` first.

```bash
read -r AK SK TOK < <(aws sts assume-role --role-arn arn:aws:iam::$A:role/clippy-export-writer-<handle> \
  --role-session-name export-job --duration-seconds 900 \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)
(
  export AWS_ACCESS_KEY_ID="$AK" AWS_SECRET_ACCESS_KEY="$SK" AWS_SESSION_TOKEN="$TOK"
  echo "--- who am I? (must say assumed-role/clippy-export-writer-<handle>)"
  aws sts get-caller-identity --query Arn --output text
  echo "--- 1 write exports/ (should WORK)"
  echo "report" | aws s3 cp - s3://$B/exports/report.csv
  echo "--- 2 write private/ (should be DENIED)"
  echo "x" | aws s3 cp - s3://$B/private/x.csv
  echo "--- 3 read the customers (should be DENIED)"
  aws s3 cp s3://$B/private/customers.txt -
  echo "--- 4 delete what I wrote (should be DENIED: write only)"
  aws s3 rm s3://$B/exports/report.csv
  echo "--- 5 list the bucket (should be DENIED)"
  aws s3 ls s3://$B/
)
```

Only test 1 succeeds, the other four print `AccessDenied`. If *all five* fail, read the first error: it is usually `AssumeRole` (your trust policy, see **Stuck?**). If your prompt shows a `>` and waits, a parenthesis or quote was lost in the paste: press `Ctrl+C` and paste again.

Read each `AccessDenied` message. Notice it says *"no identity-based policy allows the action"*: an **implicit deny**. Everything not allowed is denied. Afterwards run `aws sts get-caller-identity --query Arn --output text` in your normal terminal: it is **you** again, which proves the subshell kept the role contained.

> [!NOTE]
> **Think** The export job can write but cannot read back, list or delete what it wrote. Is that a bug or a feature? Who could still delete the file?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 5 - Prove it

<p align="center"><img src="assets/gifs/verify.gif?v=e4150dd3" width="640" alt="Terminal: the checker passes 16 of 16: the role can write only to exports and cannot read, list, delete or write elsewhere"></p>

```bash
./verify.sh
```

It reads the real IAM objects, assumes your role **as you** and runs the same five tests. Fix what is red and run it again until it ends with **ALL CHECKS PASSED**.

> [!TIP]
> **Stuck?** `AccessDenied` on `AssumeRole`: your trust policy names the wrong principal. `MalformedPolicyDocument`: a quote or comma in the JSON; use `file://policy.json`. A change does not take effect: wait ten seconds and retry.

<!-- teardown:start (generated by labs.py, do not edit) -->
## Tear down (mandatory)

<p align="center"><img src="assets/gifs/teardown.gif?v=83ee7bc3" width="640" alt="Terminal: teardown deletes the role, the legacy user and the bucket, then verify-teardown prints TEARDOWN VERIFIED 5 of 5"></p>

Resources left behind cost money, keep doors open and pollute the next lab. Removing what you created is part of the job, so it is part of the submission: **you must prove it is gone**.

Do this **last**, after you have pasted your `verify` output into `SUBMISSION.md` (once you tear down, the lab can no longer be verified).

1. Run `./teardown.sh`. It deletes the role, its policies, the bucket and the old access key `clippy-export-legacy`. Then run `./verify-teardown.sh`.

Then run the proof:

```bash
./verify-teardown.sh
```

It prints a list of checks and must end with **TEARDOWN VERIFIED**. If it reports leftovers, remove them and run it again. Paste the full output in your submission.
<!-- teardown:end -->

<!-- submission:start (generated by labs.py, do not edit) -->
## 📬 Submission

Answer the questions in `SUBMISSION.md` in **your fork** (paste output in code blocks where asked), push, then submit the **URL of your fork**.

**Files to commit**

- `notes.md` with your policies and the commands you used (optional)

**Questions to answer**

1. Paste your role's trust policy and its permission policy. Who may assume the role and what may they do? Why is `"Principal": "*"` in a trust policy dangerous?
2. The old access key was committed to git. List, in order, what you do in the first ten minutes (the key, the repository history, the audit). Why is deleting the file in a new commit not enough?
3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.
4. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.
<!-- submission:end -->
