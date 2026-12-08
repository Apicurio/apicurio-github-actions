# Load Docker Images Action

A GitHub Action to download and load one or more Docker images from an artifact created by
the `save-docker-image` action.

## Usage

### Basic usage

```yaml
- name: Load Docker images
  uses: apicurio/apicurio-github-actions/load-docker-image@v3
```

The default `artifact-name` (`docker-images`) matches `save-docker-image`'s own default, so
if only one `save-docker-image` step ran in the job this produced the images for, no input
is needed at all.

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
    - run: docker run --rm my-app:${{ github.sha }} npm test
```

### Loading into Minikube

Only needed when the cluster's node does not share this runner's Docker daemon — that is,
any Minikube driver other than `none` (see `setup-minikube`'s `driver` input):

```yaml
- uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    minikube: 'true'
```

With `driver: none`, the node *is* the runner, so a plain `docker load` already makes every
image visible to it (IfNotPresent semantics); `minikube: true` would just be redundant work
there.

### Matching a non-default artifact name

If the `save-docker-image` step used a custom `artifact-name` (for example, because the job
called it more than once), pass the same name here:

```yaml
- uses: apicurio/apicurio-github-actions/load-docker-image@v3
  with:
    artifact-name: 'olm-images'
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `artifact-name` | Name of the artifact created by `save-docker-image`. Must match what that step used. | ❌ No | `docker-images` |
| `minikube` | Also run `minikube image load` for each loaded image | ❌ No | `false` |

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
