# Releasing

This page is for the maintainer: how a version gets out, and how a fix reaches the last release.

## Versions

`VERSION` holds the version as `X.Y.Z`:

- `Z` goes up with a patch
- `Y` goes up with a release that adds features
- `X` goes up with a new era, when Lonerism changes noticeably as a whole. An era has a name, and its releases carry it in their titles, like "v1.2.0 Nitrous". `0` comes before the first era and has no name

A pre-release adds a suffix, like `-beta.1`.

## Making a Release

Releases and pre-releases come from `master`, and only as `X.Y.0`, with or without a suffix.

1. Commit the new `VERSION` with a subject like `chore: release 0.2.0` or `chore: release 0.2.0-beta.1`.
2. Run the Create release workflow on `master` with that version. It makes a draft release that lists the commits since the last release, laid out by `.github/release-template.md`.
3. Add the era's name to the draft's title and write your own words at the top, then publish it. Publishing tags the commit `vX.Y.Z`. A version with a suffix goes out as a pre-release.

Something wrong in a pre-release? The fix ships in the next pre-release.

## Patching a Release

A patch holds only fixes for the last release, the only one that gets patches. It's made on a branch cut from that release's tag:

```sh
git switch -c release/v0.2.1 v0.2.0
git push -u origin release/v0.2.1
```

1. Land the fix in `master` first, then copy it onto the release branch:

    ```sh
    git switch release/v0.2.1
    git cherry-pick <commit>
    git push
    ```

2. If the copy doesn't apply, because the fix leans on code the release doesn't have, write a separate fix on the release branch under the same subject. If the bug is already gone from `master`, the fix lives only on the release branch.
3. Commit the new `VERSION` on the release branch, run Create release on that branch, and publish the draft as in [Making a Release](#making-a-release). That tags the branch's last commit.
4. Delete the branch, since the tag holds everything it had:

    ```sh
    git switch master
    git branch -D release/v0.2.1
    git push origin --delete release/v0.2.1
    ```
