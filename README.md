# docs-trifle-io

Documentation website for [trifle.io](https://trifle.io), built on top of `Trifle::Docs`.

## Shared footer

Keep `templates/_footer.erb` identical to
`../web-trifle-io/templates/_footer.erb`, which is used by both marketing pages
and the blog. Ship footer updates in both repositories together.

## Deploy

```sh
helm upgrade --install docs-trifle-io .devops/helm/trifle-io -n docs --set image.tag=<TAG>
```
