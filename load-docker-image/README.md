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

### Matching an explicit artifact name

If the `save-docker-image` step used an explicit `artifact-name` (for example, because the
job called it more than once, or because this load step only needs a subset of what was
saved — see `save-docker-image`'s README), pass the same name here instead of `images`:

```yaml
- uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    artifact-name: 'olm-images'
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `images` | The same `images` list the matching `save-docker-image` step used, to derive the artifact name — not which images to load; `docker load` always restores everything in the tar. Needed unless `artifact-name` is given instead. | ❌ No* | - |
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
