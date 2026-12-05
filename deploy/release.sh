#!/usr/bin/env bash
# Run from your laptop:  bash deploy/release.sh
# Pushes code to git, uploads photos/videos (not in git) to S3, deploys on the server.
#   MEDIA_BUCKET / CF_DISTRIBUTION_ID / AWS_PROFILE come from deploy/aws.env (git-ignored).
#   Without MEDIA_BUCKET the media is rsynced to the server instead (old behaviour).
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f deploy/aws.env ] && source deploy/aws.env
HOST="${DEPLOY_HOST:-trendcraftersaws}"

.venv/bin/python manage.py media_sizes
if ! git diff --quiet -- main/media_sizes.json; then
  git add main/media_sizes.json && git commit -q -m "Update media sizes"
fi

git push origin main

if [ -n "${MEDIA_BUCKET:-}" ]; then
  export AWS_PROFILE="${AWS_PROFILE:-trendcrafters}"
  if ! aws sts get-caller-identity >/dev/null 2>&1; then
    echo "AWS login expired - approve it in the browser (Side Quest Accepted, then Continue)"
    aws login --profile "$AWS_PROFILE" || aws login --profile "$AWS_PROFILE" --remote
  fi
  LOG=$(mktemp)
  # Filenames are not content-hashed, so keep the browser cache to a day and invalidate CloudFront.
  aws s3 sync main/static/main/images/ "s3://$MEDIA_BUCKET/main/images/" --delete --exclude ".DS_Store" \
    --cache-control "public, max-age=86400" | tee "$LOG"
  aws s3 sync main/static/main/videos/ "s3://$MEDIA_BUCKET/main/videos/" --delete --exclude ".DS_Store" \
    --cache-control "public, max-age=86400" | tee -a "$LOG"
  if [ -s "$LOG" ] && [ -n "${CF_DISTRIBUTION_ID:-}" ]; then
    aws cloudfront create-invalidation --distribution-id "$CF_DISTRIBUTION_ID" --paths "/main/*" >/dev/null
    echo "CloudFront cache invalidated"
  fi
  rm -f "$LOG"
else
  ssh "$HOST" 'cd ~/trendcrafters && git pull -q origin main'
  rsync -az --delete main/static/main/images/ "$HOST":trendcrafters/main/static/main/images/
  rsync -az --delete main/static/main/videos/ "$HOST":trendcrafters/main/static/main/videos/
fi

ssh "$HOST" 'cd ~/trendcrafters && bash deploy.sh'
