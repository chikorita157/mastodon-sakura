#! /bin/bash

set -eux

# shellcheck disable=SC2016
payload_jq='
{
  content: null,
  embeds: [{
    title: "treehouse/mastodon build complete!",
    description: "```sh\nTREEHOUSE_MASTODON_IMAGE_SHA=\($server_image_sha) \\\nTREEHOUSE_MASTODON_IMAGE_TAG=\($server_image_tag) \\\nTREEHOUSE_MASTODON_STREAMING_IMAGE_SHA=\($streaming_image_sha) \\\nTREEHOUSE_MASTODON_STREAMING_IMAGE_TAG=\($streaming_image_tag) \\\nhosts/colo-komo/mastodon/mastodon-docker-compose-template.py\n```",
    author: {
      name: "treehouse-build-bot"
    }
  }],
  attachments: []
}
'

docker_repo_digest() {
  docker inspect --format='{{index (split (index .RepoDigests 0) "@") 1}}' "$1"
}

webhook_data() {
  image_tag="$1"
  server_image_tag="$image_tag"
  streaming_image_tag="$image_tag"
  local server_image_sha streaming_image_sha

  server_image_sha="$(docker_repo_digest "${SERVER_IMAGE?missing SERVER_IMAGE}":"$image_tag")"
  streaming_image_sha="$(docker_repo_digest "${STREAMING_IMAGE?missing STREAMING_IMAGE}":"$image_tag")"

  jq -n \
    --arg server_image_sha "$server_image_sha" \
    --arg server_image_tag "$server_image_tag" \
    --arg streaming_image_sha "$streaming_image_sha" \
    --arg streaming_image_tag "$streaming_image_tag" \
  "$payload_jq"
}

case "$1" in
  webhook)
    webhook_data="$(webhook_data "${TAG?missing TAG}")"

    curl -H 'Content-Type: application/json' "${DISCORD_WEBHOOK_URL?missing DISCORD_WEBHOOK_URL}" --data "$webhook_data"
esac
