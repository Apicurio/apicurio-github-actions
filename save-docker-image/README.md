# Save Docker Images Action

A GitHub Action to save one or more Docker images, together, into a single tar artifact for
use in another job.

## Usage

### Single image

```yaml
- name: Save Docker image
  uses: apicurio/apicurio-github-actions/save-docker-image@v3
  with:
    images: my-app:${{ github.sha }}
```

### Multiple images in one artifact

Images saved together share any common layers, and are downloaded/loaded together as one
artifact in the consuming job:

```yaml
- name: Save Docker images
  uses: apicurio/apicurio-github-actions/save-docker-image@v3
  with:
    images: |
      my-app:${{ github.sha }}
      my-sidecar:${{ github.sha }}
    artifact-name: 'my-images'
```

### Multi-job workflow

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
    - name: Build
      run: docker build -t my-app:${{ github.sha }} .
    - name: Save Docker image
      uses: apicurio/apicurio-github-actions/save-docker-image@v3
      with:
        images: my-app:${{ github.sha }}

  test:
    needs: build
    runs-on: ubuntu-latest
    steps:
    - name: Load Docker image
      uses: apicurio/apicurio-github-actions/load-docker-image@v3
    - run: docker run --rm my-app:${{ github.sha }} echo ok
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `images` | Image references to save, one per line (e.g. `my-app:latest`). All saved together into one tar. | ✅ Yes | - |
| `artifact-name` | Name for the uploaded artifact. Give each `save-docker-image` step in the same job its own name if you call it more than once. | ❌ No | `docker-images` |
| `retention-days` | Number of days to retain the artifact | ❌ No | `1` |

## Outputs

| Output | Description |
|--------|-------------|
| `images` | The image references actually saved, one per line (normalized) — pass this straight to `load-docker-image`'s own `images` input if you need it there, or just rely on `artifact-name` matching |
| `file-size` | Size of the saved tar file in bytes |

## A job calling it more than once

Give each call its own `artifact-name`, matched by `load-docker-image` in the consuming job:

```yaml
- name: Save app image
  uses: apicurio/apicurio-github-actions/save-docker-image@v3
  with:
    images: my-app:${{ github.sha }}
    artifact-name: 'app-image'

- name: Save OLM bundle/catalog (only needed by some test shards)
  uses: apicurio/apicurio-github-actions/save-docker-image@v3
  with:
    images: |
      my-app-bundle:latest
      my-app-catalog:latest
    artifact-name: 'olm-images'
```

## Requirements

- Docker must be available in the runner environment
- Every image given must already exist locally (built or pulled)

## Contributing

This action is part of the [Apicurio GitHub Actions](https://github.com/Apicurio/apicurio-github-actions) repository. Please refer to the main repository for contribution guidelines.

## License

This action is licensed under the Apache License 2.0. See the [LICENSE](../LICENSE) file for details.
