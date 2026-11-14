#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "usage: release-notes.sh <version>" >&2
    exit 2
fi

version="$1"
template="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/release-template.md"
repo="${GITHUB_REPOSITORY:-}"
if [[ "$version" == *-* ]]; then
    previous="$(git describe --tags --abbrev=0 HEAD 2>/dev/null || true)"
else
    previous="$(git describe --tags --abbrev=0 --exclude='*-*' HEAD 2>/dev/null || true)"
fi
range=HEAD
if [[ -n "$previous" ]]; then
    range="$previous..HEAD"
fi

# The login in a GitHub noreply address, ID+login@ or login@, else nothing.
noreply_login() {
    local pattern='^([0-9]+\+)?([^@]+)@users\.noreply\.github\.com$'
    if [[ "$1" =~ $pattern ]]; then
        printf '%s' "${BASH_REMATCH[2]}"
    fi
}

authors_query="$(
    cat <<'EOF'
query($owner: String!, $name: String!, $sha: GitObjectID!) {
  repository(owner: $owner, name: $name) {
    object(oid: $sha) {
      ... on Commit {
        associatedPullRequests(first: 1) { nodes { number } }
        authors(first: 20) { nodes { name user { login } } }
      }
    }
  }
}
EOF
)"

# The pull request of a commit on GitHub, its number or an empty line, then
# each of its authors, the Co-authored-by ones included: @login, or the name
# for an address with no account.
github_authors() {
    gh api graphql -f owner="${repo%/*}" -f name="${repo#*/}" -f sha="$1" -f query="$authors_query" \
        --jq '.data.repository.object
            | (.associatedPullRequests.nodes[0].number // "" | tostring),
              (.authors.nodes[] | if .user then "@" + .user.login else .name end)'
}

# The subjects patches of the previous release's line already released, which
# a release from master would otherwise list again.
released=''
if [[ -n "$previous" ]]; then
    while IFS= read -r tag; do
        git merge-base --is-ancestor "$tag" HEAD || released+="$(git log --format=%s "$previous..$tag")"$'\n'
    done < <(git tag --list "${previous%.*}.*")
fi

entries=()
squashed=' \(#([0-9]+)\)$'

while IFS=$'\x1f' read -r -d '' sha subject name email coauthors; do
    if [[ -n "$released" ]] && grep -qxF -- "$subject" <<<"$released"; then
        continue
    fi
    link="${sha:0:7}"
    pull=''
    if [[ "$subject" =~ $squashed ]]; then
        pull="${BASH_REMATCH[1]}"
        subject="${subject% (#*}"
    fi

    found=()
    if [[ -n "$repo" ]]; then
        link="[${sha:0:7}](https://github.com/$repo/commit/$sha)"
        if answer="$(github_authors "$sha")"; then
            {
                read -r number
                mapfile -t found
            } <<<"$answer"
            [[ -n "$pull" ]] || pull="$number"
        else
            echo "release-notes.sh: GitHub gave no authors for ${sha:0:7}; they come from git" >&2
        fi
    fi
    if ((${#found[@]} == 0)); then
        login="$(noreply_login "$email")"
        found=("${login:+@$login}")
        [[ -n "$login" ]] || found=("$name")
        while IFS= read -r coauthor; do
            [[ -n "$coauthor" ]] || continue
            cologin="$(noreply_login "$(sed -E 's/.*<(.*)>.*/\1/' <<<"$coauthor")")"
            found+=("${cologin:+@$cologin}")
            [[ -n "$cologin" ]] || found[-1]="${coauthor%% <*}"
        done <<<"$coauthors"
    fi

    authors=()
    for author in "${found[@]}"; do
        [[ " ${authors[*]} " == *" $author "* ]] || authors+=("$author")
    done
    by="$(printf '%s, ' "${authors[@]}")"
    entries+=("- $subject ($link${pull:+, #$pull}) by ${by%, }")
done < <(git log --no-merges --reverse -z \
    --format='%H%x1f%s%x1f%an%x1f%ae%x1f%(trailers:key=Co-authored-by,valueonly,separator=%x0a)' \
    "$range")

if [[ -n "$repo" && -n "$previous" ]]; then
    changelog="https://github.com/$repo/compare/$previous...v$version"
elif [[ -n "$repo" ]]; then
    changelog="https://github.com/$repo/commits/v$version"
else
    changelog="${previous:+$previous...}v$version"
fi

notes="$(<"$template")"
notes="${notes//'{{commits}}'/"$(printf '%s\n' ${entries[@]+"${entries[@]}"})"}"
notes="${notes//'{{changelog}}'/"$changelog"}"
printf '%s\n' "$notes"
