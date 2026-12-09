# Submission

Fork URL: <!-- paste the URL of your fork here -->

## Files to commit

- [ ] `notes.md` with your policies and the commands you used (optional)

## Questions

Answer in your own words. Where a question asks for output, paste it in a code block.

### Q1. Paste your role's trust policy and its permission policy. Who may assume the role and what may they do? Why is `"Principal": "*"` in a trust policy dangerous?

**Your answer:**

{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Statement1",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::686699774218:user/alisha"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}

{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Statement1",
      "Effect": "Allow",
      "Action": ["s3:PutObject"],
      "Resource": ["arn:aws:s3:::clippy-iamlab-alisha-686699774218/exports/*"]
    }
  ]
}

Only my IAM user, alisha, can assume the role

Without restrictions, "Principal": "*" could let someone from another AWS account use the role to upload or replace files in exports/.

### Q2. The old access key was committed to git. List, in order, what you do in the first ten minutes (the key, the repository history, the audit). Why is deleting the file in a new commit not enough?

**Your answer:**

Disable the key immediately.
Remove the secret from Git history
Check AWS CloudTrail

### Q3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.

**Your answer:**

Your handle: alisha (the checks look only at your role, user and bucket)
== The old key ==
PASS  the leaked access key of clippy-export-legacy-alisha is deactivated or deleted (the first thing you do after a leak)
PASS  no AWS keys in the repository
== The role ==
PASS  the role clippy-export-writer-alisha exists
PASS  the trust policy names a real principal, not "*"
PASS  the trust policy allows sts:AssumeRole
PASS  the maximum session is 1 hour or less
PASS  no AWS managed policy attached (no AdministratorAccess, no AmazonS3FullAccess)
PASS  the permission policy allows only s3:PutObject
PASS  ... on exactly arn:aws:s3:::clippy-iamlab-alisha-686699774218/exports/* (no *, no whole bucket)
== Assume it and try things ==
PASS  your own identity can assume the role (sts assume-role)
PASS  the temporary credentials really are the role (assumed-role/clippy-export-writer-alisha/...)
PASS  the role CAN write exports/...
PASS  the role CANNOT write outside exports/ (private/...)
PASS  the role CANNOT read the customer list
PASS  the role CANNOT delete what it wrote
PASS  the role CANNOT list the bucket

ALL CHECKS PASSED (16/16)

### Q4. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.

**Your answer:**

Checking account 686699774218, handle alisha
PASS  no role clippy-export-writer-alisha
PASS  no user clippy-export-legacy-alisha (and so no leaked key)
PASS  the bucket clippy-iamlab-alisha-686699774218 is gone
PASS  no .legacy-key.env file left

TEARDOWN VERIFIED (4/4) in account 686699774218
