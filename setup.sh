#!/usr/bin/env bash
# Creates the scene: the bucket, and the old user whose access key "leaked". Run once: ./setup.sh
set -u
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then echo "Run this without sudo: ./setup.sh (with sudo, the files it creates belong to root)." >&2; exit 1; fi
cd "$(dirname "$0")"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text 2>/dev/null) || { echo "No working AWS credentials (aws sts get-caller-identity fails)." >&2; exit 1; }
STUDENT=$(bash .lab/handle.sh) || exit 1
B="clippy-iamlab-$STUDENT-$ACCOUNT"
U="clippy-export-legacy-$STUDENT"
echo "Your handle: $STUDENT (classmates share this account; every name and tag carries it)"
if aws s3api head-bucket --bucket "$B" >/dev/null 2>&1; then echo "Your bucket $B already exists. Nothing to do."; exit 0; fi
aws s3api create-bucket --bucket "$B" --region us-east-1 >/dev/null || exit 1
aws s3api put-public-access-block --bucket "$B" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --bucket "$B" --tagging "TagSet=[{Key=lab,Value=aws-iam-roles-sts},{Key=student,Value=$STUDENT}]"
T=$(mktemp); printf 'internal only: customer list\n' > "$T"
aws s3api put-object --bucket "$B" --key private/customers.txt --body "$T" >/dev/null; rm -f "$T"
aws iam create-user --user-name $U --tags Key=lab,Value=aws-iam-roles-sts Key=student,Value=$STUDENT >/dev/null
aws iam put-user-policy --user-name $U --policy-name legacy-s3 --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"s3:*\",\"Resource\":[\"arn:aws:s3:::$B\",\"arn:aws:s3:::$B/*\"]}]}"
KEY=$(aws iam create-access-key --user-name $U --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)
printf 'AWS_ACCESS_KEY_ID=%s\nAWS_SECRET_ACCESS_KEY=%s\n' $(echo "$KEY") > .legacy-key.env
chmod 600 .legacy-key.env
echo "Created s3://$B and the user $U."
echo "Its access key is in .legacy-key.env (gitignored). That is the key that was committed to the repository a year ago."
