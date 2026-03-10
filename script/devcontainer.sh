#!/bin/bash
docker run -it --rm --name devcontainer --network devnet -v $(pwd)/workspace:/workspace devcontainer /bin/bash