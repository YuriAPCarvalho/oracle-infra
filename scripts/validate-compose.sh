#!/usr/bin/env bash
# Validate compose files with placeholder env. Does not print secret values.
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

created=()

cleanup() {
  local file
  for file in "${created[@]+"${created[@]}"}"; do
    rm -f "${file}"
  done
  rm -f "${PROJECT_ROOT}/templates/docker-service/.env"
}
trap cleanup EXIT

prepare_env() {
  local dir="$1"
  local env_file="${dir}/.env"
  local example="${dir}/.env.example"
  if [[ -f "${env_file}" || ! -f "${example}" ]]; then
    return 0
  fi
  cp "${example}" "${env_file}"
  created+=("${env_file}")
  case "$(basename "${dir}")" in
    postgres)
      printf '%s\n' 'POSTGRES_PASSWORD=placeholder-validate-only' >> "${env_file}"
      ;;
    minio)
      printf '%s\n' 'MINIO_ROOT_PASSWORD=placeholder-validate-only' >> "${env_file}"
      ;;
    grafana)
      printf '%s\n' \
        'SERVICE_HOST=grafana.chamaeu.app' \
        'GF_SECURITY_ADMIN_USER=admin' \
        'GF_SECURITY_ADMIN_PASSWORD=placeholder-validate-only' \
        >> "${env_file}"
      ;;
  esac
}

while IFS= read -r -d '' file; do
  prepare_env "$(dirname "${file}")"
done < <(find "${PROJECT_ROOT}/compose" -name 'compose.yml' -print0)

while IFS= read -r -d '' file; do
  echo "Validating ${file#"${PROJECT_ROOT}/"}"
  docker compose -f "${file}" config -q
done < <(find "${PROJECT_ROOT}/compose" -name 'compose.yml' -print0)

template_env="${PROJECT_ROOT}/templates/docker-service/.env"
printf '%s\n' \
  'SERVICE_NAME=template-service' \
  'SERVICE_IMAGE=busybox:latest' \
  'SERVICE_HOST=template.local' \
  'SERVICE_PORT=8080' > "${template_env}"
echo "Validating templates/docker-service/compose.yml"
docker compose -f "${PROJECT_ROOT}/templates/docker-service/compose.yml" config -q
echo "compose OK"
