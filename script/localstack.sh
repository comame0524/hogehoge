#!/bin/bash
docker run -d --rm --name localstack --network devnet -p 4566:4566 -p 4510-4559:4510-4559 localstack/localstack