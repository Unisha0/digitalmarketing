#!/usr/bin/env bash
# Run from your laptop:  bash deploy/set_email_password.sh
# Asks for the Gmail app password of trendcraftersglobal@gmail.com (input is hidden), stores it in
# the server's .env, restarts the app and sends a test enquiry email to that inbox.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f deploy/aws.env ] && source deploy/aws.env
HOST="${DEPLOY_HOST:-trendcrafters-new}"

echo "Create one at https://myaccount.google.com/apppasswords (signed in as trendcraftersglobal@gmail.com)."
read -rs -p "Gmail app password (16 letters, spaces are fine): " PW; echo
PW="${PW// /}"
[ ${#PW} -eq 16 ] || { echo "That is ${#PW} characters; a Gmail app password has 16. Nothing changed."; exit 1; }

printf '%s\n' "$PW" | ssh "$HOST" 'read -r P; cd ~/trendcrafters && grep -v "^EMAIL_HOST_PASSWORD=" .env > .env.tmp && echo "EMAIL_HOST_PASSWORD=$P" >> .env.tmp && mv .env.tmp .env && chmod 600 .env && sudo systemctl restart gunicorn-trendcrafters'
echo "Saved on the server. Sending a test email..."
ssh "$HOST" 'cd ~/trendcrafters && set -a && . ./.env && set +a && .venv/bin/python manage.py shell -c "
from django.core.mail import send_mail; from django.conf import settings
send_mail(\"Trendcrafters website: test email\", \"Contact form emails from the website will arrive in this inbox.\", settings.EMAIL_HOST_USER, [settings.EMAIL_HOST_USER])
print(\"Test email sent to\", settings.EMAIL_HOST_USER)"'
