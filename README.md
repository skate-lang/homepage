# Skate's homepage

The source of <https://www.skate-lang.dev>: the landing page, Install, and
News. It's a [Skate](https://github.com/skate-lang/skate) app, and it
describes the latest release of Skate, the one that `release.toml` names.
That release's own programs check, test, and serve it.

The documentation, at <https://docs.skate-lang.dev>, is in Skate's
repository.

## Run it

You need a checkout of Skate, with its tags, and what
[building Skate](https://docs.skate-lang.dev/latest/learn/install) needs. The
scripts look for the checkout in `~/Projects/skate`. If yours is somewhere
else, set `SKATE_REPO` to its folder.

```sh
make serve
```

This serves the homepage at <http://127.0.0.1:8900>, and rebuilds it when you
edit a file. The first time, it builds the release's programs from the
release's tag, which takes some minutes. They stay in the checkout, in
`target/toolchain/`.

## Check and test it

```sh
make test
```

It checks and tests the homepage, and the app whose code the homepage shows.
It also fails if:

- a `skate.toml` doesn't name the release's minor version;
- a file copied from Skate isn't the release's: `assets/prism-skate.js`,
  `assets/prism.js`, or `assets/favicon.svg`;
- a snippet that doesn't compile would pass;
- the code on the *refused* card isn't refused with the codes that its
  comments name.

Run `make hooks` once. Then git checks the `.sk8` files that you commit, and
runs `make test` before each push.

## Publish a news post

Add the post to `news/posts.toml`, and write `news/<id>.md`.

## Move to a new release

Do most of this before the release, on a branch. A page that describes a
release must not be deployed before the release exists, so merge the branch
after the tag.

1. **Make a branch**, such as `0.6`, from `main`. Update the Skate checkout to
   its `main`, which carries the next version.
2. **Name the version:** `version` in `release.toml`, the `skate` line in
   `skate.toml` and in `examples/skate.toml`, and the tests that name a
   version.
3. **Run `UNRELEASED=1 make test`.** It uses the programs and the files of the
   checkout as it is. If a copied file is out of date, it gives the command
   that copies the new one. `UNRELEASED=1 make serve` shows the pages.
4. **Update the words and the snippets.** They must describe the new version.
5. **Write the news post** for the release. It says what's new and what to
   change, and links to the changelog.
6. **Check the `Expires` date** in `assets/security.txt`. If it's less than six
   months away, set it a year ahead. A test fails a month before the date
   passes.
7. **After the tag exists, run `make test`**, now without `UNRELEASED=1`. This
   checks the homepage with the release's own programs. Look at the pages with
   `make serve`: Install shows the new version, and the news post is first.
8. **Merge the branch into `main`**, and deploy it with the release.

To push the branch before the tag exists, use `UNRELEASED=1 git push`.

A patch release, `X.Y.Z`, is the same with less to do: name the version,
write its post, and run `make test` after its tag exists.

## License

The code is under [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), as you
choose. The fonts have their own license, the SIL Open Font License 1.1, in
the `OFL.txt` beside each. `assets/prism.js` is
[Prism](https://prismjs.com), under the MIT license in its first lines.
