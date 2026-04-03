# Containerized llama.cpp Service with TurboQuant

This repository does not contain the `llama.cpp` C/C++ source tree. The container build therefore treats the TurboQuant fork as an external build input, compiles a TurboQuant-enabled `llama-server`, and layers the result on top of the upstream CUDA runtime image `ghcr.io/ggml-org/llama.cpp:server-cuda13`.

## Recommended Packaging Plan

Use a two-layer split:

1. **Build image**: clone `TheTom/llama-cpp-turboquant`, checkout `feature/turboquant-kv-cache`, compile `llama-server`.
2. **Runtime image**: start from `ghcr.io/ggml-org/llama.cpp:server-cuda13`, replace `/app/llama-server` and `/app/llama-cli` with the TurboQuant build outputs, and add a small entrypoint script.

This keeps runtime images aligned with upstream `llama.cpp` container packaging while still swapping in the TurboQuant fork's binaries.

## Included Files

- [docker/Dockerfile.llama](../docker/Dockerfile.llama): multi-stage CUDA build using `ghcr.io/ggml-org/llama.cpp:server-cuda13` as the runtime base.
- [docker/llama-entrypoint.sh](../docker/llama-entrypoint.sh): environment-driven server launcher.
- [.dockerignore](../.dockerignore): reduces build context noise.
- [compose.yaml](../compose.yaml): single-service CUDA deployment definition.

## Build the Image

Use this on Linux hosts with NVIDIA Container Toolkit installed.

```bash
docker build -f docker/Dockerfile.llama --target cuda-runtime -t turboquant-llama:cuda13 .
```

## Runtime Contract

The container expects a model file mounted from the host and configured through `MODEL_PATH`.

Core environment variables:

- `MODEL_PATH`: absolute path inside the container to the `.gguf` file.
- `CACHE_TYPE_K`: default `q8_0`.
- `CACHE_TYPE_V`: default `turbo4`.
- `CONTEXT_SIZE`: default `8192`.
- `GPU_LAYERS`: default `-1`.
- `PORT`: default `8080`.
- `EXTRA_ARGS`: extra `llama-server` flags appended as a single string.

## Example: CUDA Service

```bash
docker run --rm --gpus all -p 8080:8080 \
  -e MODEL_PATH=/models/model.gguf \
  -e CACHE_TYPE_K=q8_0 \
  -e CACHE_TYPE_V=turbo4 \
  -e CONTEXT_SIZE=32768 \
  -e GPU_LAYERS=999 \
  -v /absolute/path/to/models:/models:ro \
  turboquant-llama:cuda13
```

## Docker Compose

This repository now includes [compose.yaml](../compose.yaml) as a single CUDA service definition, matching the upstream `server-cuda13` packaging model.

1. Copy [.env.example](../.env.example) to `.env` and set `MODEL_DIR` plus `MODEL_PATH`.
2. Build and start the service:

```bash
docker compose up --build
```

If your host already has a prebuilt image, remove `--build`. This service expects `docker` plus NVIDIA Container Toolkit support on the host.

## Suggested Packaging Strategy

For production or repeated internal deployment:

1. Pin `LLAMA_CPP_REF` to a commit SHA instead of a moving branch name.
2. Keep a dedicated CUDA image tag such as `turboquant-llama:cuda13`.
3. Mount models at runtime instead of baking large GGUF files into the image.
4. Keep TurboQuant selection in env vars so the same image can serve `turbo3`, `turbo4`, or asymmetric K/V.
5. Add your reverse proxy or auth layer outside this container rather than modifying `llama-server` startup.

## Build-Time Overrides

You can point the Docker build at a different fork or ref:

```bash
docker build \
  -f docker/Dockerfile.llama \
  --target cuda-runtime \
  --build-arg LLAMA_CPP_REPO=https://github.com/TheTom/llama-cpp-turboquant.git \
  --build-arg LLAMA_CPP_REF=feature/turboquant-kv-cache \
  --build-arg LLAMA_CPP_SERVER_BASE=ghcr.io/ggml-org/llama.cpp:server-cuda13 \
  -t turboquant-llama:cuda13 .
```

## Operational Notes

- Apple Metal is not a Docker deployment target on Linux. For Apple Silicon, build and run on the host as documented in [README.md](../README.md).
- `q8_0` K plus `turbo4` V is the safest default when model sensitivity is unknown.
- If you want OpenAI-compatible exposure, `llama-server` already exposes the `/v1/chat/completions` API used elsewhere in this repo.
- `ghcr.io/ggml-org/llama.cpp:server-cuda13` declares a `cuda>=13.1` runtime requirement. On hosts that only expose CUDA 13.0 at the driver/runtime level, the container will not provide working CUDA service even if image build succeeds.