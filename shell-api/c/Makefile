# SPDX-License-Identifier: Apache-2.0 OR MIT
CC ?= cc
CFLAGS ?= -O2 -Wall -Wextra -std=c11 -D_POSIX_C_SOURCE=200809L
cel_client: cel_client.c
	$(CC) $(CFLAGS) -o $@ $<
clean:
	rm -f cel_client
