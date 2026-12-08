# Load Docker Images Action

A GitHub Action to download and load one or more Docker images from an artifact created by
the `save-docker-image` action.

## Usage

### Basic usage

Give it the same `images` list the matching `save-docker-image` step used — both derive the
same artifact name from it, so nothing else needs to be kept in sync by hand:

```yaml
- name: Load Docker images
  uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    images: my-app:${{ github.sha }}
```

### Multi-job workflow

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
    - run: docker build -t my-app:${{ github.sha }} .
    - uses: apicurio/apicurio-github-actions/save-docker-image@v3
      with:
        images: my-app:${{ github.sha }}

  test:
    needs: build
    runs-on: ubuntu-latest
    steps:
    - uses: apicurio/apicurio-github-actions/load-docker-image@v3
      with:
        images: my-app:${{ github.sha }}
    - run: docker run --rm my-app:${{ github.sha }} npm test
```

### Loading into Minikube

Only needed when the cluster's node does not share this runner's Docker daemon — that is,
any Minikube driver other than `none` (see `setup-minikube`'s `driver` input):

```yaml
- uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    images: my-app:${{ github.sha }}
    minikube: 'true'
```

With `driver: none`, the node *is* the runner, so a plain `docker load` already makes every
image visible to it (IfNotPresent semantics); `minikube: true` would just be redundant work
there.

### Loading only some of what was saved

List just the images this load step needs; it looks up which of this run's artifacts
actually covers them, even if the matching `save-docker-image` step saved more images than
that:

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
    - run: docker build -t my-app:${{ github.sha }} .
    - run: docker build -t my-sidecar:${{ github.sha }} .
    - uses: apicurio/apicurio-github-actions/save-docker-image@v3
      with:
        images: |
          my-app:${{ github.sha }}
          my-sidecar:${{ github.sha }}

  test-app-only:
    needs: build
    runs-on: ubuntu-latest
    permissions:
      actions: read  # needed to list this run's artifacts for the lookup below
    steps:
    - uses: apicurio/apicurio-github-actions/load-docker-image@v3
      with:
        images: my-app:${{ github.sha }}  # only this one, not the sidecar too
    - run: docker run --rm my-app:${{ github.sha }} npm test
```

This needs `actions: read` on the token — add it to the job's (or workflow's)
`permissions:` if either declares one explicitly; GitHub Actions otherwise restricts a job
to exactly what's listed. Without that permission, or if the lookup doesn't find exactly
one matching artifact (none match, or more than one does because of overlapping
`save-docker-image` calls in the same run), this falls back to requiring the *exact*, full
list the `save-docker-image` step was given, and fails if that doesn't match either — give
both calls the same explicit `artifact-name` as a sure-fire alternative in that case.

### Matching an explicit artifact name

If the `save-docker-image` step used an explicit `artifact-name`, pass the same name here
instead of `images`:

```yaml
- uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    artifact-name: 'olm-images'
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `images` | The same `images` list the matching `save-docker-image` step used, or just the subset this step needs — used to find the artifact, not which images to load (`docker load` always restores everything in the tar). Needed unless `artifact-name` is given instead. | ❌ No* | - |
| `artifact-name` | Name of the artifact, if the save step used an explicit one. | ❌ No* | - |
| `minikube` | Also run `minikube image load` for each loaded image | ❌ No | `false` |

\* One of `images` or `artifact-name` is required.

## Outputs

| Output | Description |
|--------|-------------|
| `images` | The image references actually loaded, one per line, as reported by `docker load` |
| `file-size` | Size of the downloaded tar file in bytes |

## Requirements

- Docker must be available in the runner environment
- The specified artifact must exist and contain a tar created by `save-docker-image`

## Contributing

This action is part of the [Apicurio GitHub Actions](https://github.com/Apicurio/apicurio-github-actions) repository. Please refer to the main repository for contribution guidelines.

## License

This action is licensed under the Apache License 2.0. See the [LICENSE](../LICENSE) file for details.
