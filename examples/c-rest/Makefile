# SPDX-License-Identifier: Apache-2.0 OR MIT
# Builds the C client from shell-api/c (POSIX sockets only, no JSON library).
CC ?= cc
CFLAGS ?= -O2 -Wall -Wextra -std=c11 -D_POSIX_C_SOURCE=200809L
SRC = ../../shell-api/c/cel_client.c

cel_client: $(SRC)
	$(CC) $(CFLAGS) -o $@ $(SRC)

clean:
	rm -f cel_client
