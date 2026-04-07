# PR CI

This repository includes a lightweight pull-request workflow focused on Docker validation.

## What the workflow does

On each `pull_request`, the workflow:

1. checks out the repository,
2. builds the Docker image,
3. starts a short container smoke test,
4. verifies the presence of:
   - Node.js
   - Python 3
   - Codex CLI
   - .NET SDK 8
   - .NET SDK 9
   - .NET SDK 10

## What the workflow intentionally does not do

- It does not try to reach a real OpenAI-compatible API endpoint.
- It does not run repository-specific application tests from a mounted workspace repo.
- It does not publish an image artifact.

## Why

The current goal is only to protect pull requests against accidental breakage in the runner image itself.
