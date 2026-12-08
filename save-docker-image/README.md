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
```

### Multi-job workflow

The matching `load-docker-image` step needs no `artifact-name` either — passing it the
same `images` list derives the same name automatically:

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
      with:
        images: my-app:${{ github.sha }}
    - run: docker run --rm my-app:${{ github.sha }} echo ok
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `images` | Image references to save, one per line (e.g. `my-app:latest`). All saved together into one tar. | ✅ Yes | - |
| `artifact-name` | Name for the uploaded artifact. Left empty, it's derived from `images` (see [Automatic artifact naming](#automatic-artifact-naming)). | ❌ No | *(derived)* |
| `retention-days` | Number of days to retain the artifact | ❌ No | `1` |

## Outputs

| Output | Description |
|--------|-------------|
| `images` | The image references actually saved, one per line (normalized) |
| `artifact-name` | The artifact name used, explicit or derived — useful for logging, or to pass to a `load-docker-image` step explicitly if you'd rather not repeat the full `images` list there |
| `file-size` | Size of the saved tar file in bytes |

## Automatic artifact naming

Left empty, `artifact-name` is derived deterministically from `images` (`scripts/derive-artifact-name.sh`): each image's registry host, if it has one, is stripped (which registry a job happens to push to or pull from is incidental to an image's identity for this purpose), the remaining `name:tag` is hashed, and the hashes are sorted — so the exact same set of images always derives the same name, whatever order they're listed in, and a matching `load-docker-image` step needs nothing more than the same `images` list to find the right artifact.

**A `load-docker-image` step that only needs some of what was saved can just list that subset** — it looks up this run's own artifacts via the Actions API to find the one that covers it, rather than requiring the exact, full list back. See `load-docker-image`'s README for what that needs (`actions: read` on the token) and when it falls back to requiring the exact list instead.

Two registries that use different path depths for what a human would call "the same image" (for example `quay.io/apicurio/apicurio-registry` vs. `localhost:5000/apicurio-registry`) will still hash differently — the stripping only removes one leading registry-host segment, not path differences beyond that. Use an explicit `artifact-name` if save and load genuinely reference an image under different registries like this.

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
- Any image not already present locally is pulled automatically before saving, so it's fine to reference an already-published image without a prior `docker pull` step

## Contributing

This action is part of the [Apicurio GitHub Actions](https://github.com/Apicurio/apicurio-github-actions) repository. Please refer to the main repository for contribution guidelines.

## License

This action is licensed under the Apache License 2.0. See the [LICENSE](../LICENSE) file for details.
