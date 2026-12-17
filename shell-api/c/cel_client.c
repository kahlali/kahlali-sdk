// SPDX-License-Identifier: Apache-2.0 OR MIT
/*
 * CelShell API 範例 client（C，只用 POSIX socket，不需要任何 SDK 或 JSON 函式庫）。
 *
 * 客戶程式跟裝置上的 CelShell 講話用同一份 /api/v1（Android 與 Linux 一樣；契約在
 * openapi/openapi.json）。流程：POST auth/login 換 token → 帶 Bearer token GET。
 *
 * 連線：CEL_URL（http://主機:埠，同 Python 範例），或 CEL_HOST（預設 127.0.0.1）＋CEL_PORT（預設 8080）。主控台預設只接受本機與管理用網路介面的連線，不對外開。
 * 帳密：CEL_USER（預設 admin，只為了快速開始；正式使用請建 user 角色帳號並設 CEL_USER）＋CEL_PASS_FILE（密碼檔）；或直接給 CEL_TOKEN。
 *
 * 用法：
 *   CEL_PASS_FILE=/run/secrets/cel_pw ./cel_client       每個呼叫印一行 {"endpoint":…,"status":…,"body":…}
 *   ./cel_client --parse-token < login.json               從登入回應取出 token（測試向量用）
 *
 * 只示範本機明文 HTTP。走本機以外的網路時請用 HTTPS（例如 libcurl）。
 */
#include <arpa/inet.h>
#include <errno.h>
#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define MAX_RESP (1 << 20)

static const char *env_or(const char *k, const char *d) {
    const char *v = getenv(k);
    return (v && *v) ? v : d;
}

/* 把字串寫成 JSON 字串內容（跳脫 " \ 與控制字元）。回傳寫入長度，空間不夠回 -1。 */
static int json_escape(const char *in, char *out, size_t cap) {
    size_t n = 0;
    for (const unsigned char *p = (const unsigned char *)in; *p; p++) {
        char tmp[8];
        const char *s = tmp;
        if (*p == '"') s = "\\\"";
        else if (*p == '\\') s = "\\\\";
        else if (*p < 0x20) snprintf(tmp, sizeof tmp, "\\u%04x", *p);
        else { tmp[0] = (char)*p; tmp[1] = 0; }
        size_t l = strlen(s);
        if (n + l + 1 > cap) return -1;
        memcpy(out + n, s, l);
        n += l;
    }
    out[n] = 0;
    return (int)n;
}

/*
 * 從 JSON 物件取出頂層字串欄位 key 的值（處理空白與 \" \\ \/ \n 等跳脫；\uXXXX 只收 ASCII）。
 * 夠用就好：token 是 base64url＋"."，不會有特殊字元，但伺服器回應的空白與欄位順序不固定。
 * 找到回 0，否則 -1。
 */
static int json_get_string(const char *js, const char *key, char *out, size_t cap) {
    size_t kl = strlen(key);
    int depth = 0;
    for (const char *p = js; *p; p++) {
        if (*p == '{' || *p == '[') { depth++; continue; }
        if (*p == '}' || *p == ']') { depth--; continue; }
        if (*p != '"') continue;
        /* 讀一個字串（可能是 key 也可能是值） */
        const char *s = p + 1, *q = s;
        while (*q && *q != '"') { if (*q == '\\' && q[1]) q++; q++; }
        if (!*q) return -1;
        int is_key = 0;
        const char *r = q + 1;
        while (*r == ' ' || *r == '\t' || *r == '\n' || *r == '\r') r++;
        if (*r == ':') is_key = 1;
        if (is_key && depth == 1 && (size_t)(q - s) == kl && strncmp(s, key, kl) == 0) {
            r++;
            while (*r == ' ' || *r == '\t' || *r == '\n' || *r == '\r') r++;
            if (*r != '"') return -1;              /* 值不是字串 */
            size_t n = 0;
            for (r++; *r && *r != '"'; r++) {
                char c = *r;
                if (c == '\\') {
                    r++;
                    switch (*r) {
                        case 'n': c = '\n'; break;
                        case 't': c = '\t'; break;
                        case 'r': c = '\r'; break;
                        case 'b': c = '\b'; break;
                        case 'f': c = '\f'; break;
                        case 'u': {
                            unsigned v = 0;
                            for (int i = 1; i <= 4; i++) {
                                char h = r[i];
                                if (!h) return -1;
                                v = v * 16 + (unsigned)(h <= '9' ? h - '0' : (h | 0x20) - 'a' + 10);
                            }
                            if (v > 0x7f) return -1;
                            c = (char)v;
                            r += 4;
                            break;
                        }
                        case 0: return -1;
                        default: c = *r;       /* \" \\ \/ */
                    }
                }
                if (n + 1 >= cap) return -1;
                out[n++] = c;
            }
            if (*r != '"') return -1;
            out[n] = 0;
            return 0;
        }
        p = q;
    }
    return -1;
}

/* CEL_URL＝http://主機[:埠][/…]（同 Python 範例）→ 主機、埠；只收 http://（本範例只做本機明文）。不合用回 -1。 */
static int url_host_port(const char *url, char *host, size_t hcap, char *port, size_t pcap) {
    if (!url || strncmp(url, "http://", 7) != 0) return -1;
    const char *h = url + 7, *end = h + strcspn(h, "/"), *colon = memchr(h, ':', (size_t)(end - h));
    const char *hend = colon ? colon : end;
    if (hend == h || (size_t)(hend - h) >= hcap) return -1;
    memcpy(host, h, (size_t)(hend - h)); host[hend - h] = 0;
    if (colon) {
        size_t n = (size_t)(end - colon - 1);
        if (n == 0 || n >= pcap) return -1;
        memcpy(port, colon + 1, n); port[n] = 0;
    } else snprintf(port, pcap, "80");
    return 0;
}

/* 送一個 HTTP/1.1 請求，回傳狀態碼；body 指到回應主體（呼叫端 free(*resp)）。 */
static int http(const char *method, const char *path, const char *token, const char *body,
                char **resp, const char **resp_body) {
    const char *host = env_or("CEL_HOST", "127.0.0.1"), *port = env_or("CEL_PORT", "8080");
    static char uh[256], up[8];
    if (url_host_port(getenv("CEL_URL"), uh, sizeof uh, up, sizeof up) == 0) { host = uh; port = up; }
    struct addrinfo hints = {0}, *ai = NULL;
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;
    if (getaddrinfo(host, port, &hints, &ai) != 0) return -1;
    int fd = socket(ai->ai_family, ai->ai_socktype, ai->ai_protocol);
    if (fd < 0 || connect(fd, ai->ai_addr, ai->ai_addrlen) != 0) { freeaddrinfo(ai); if (fd >= 0) close(fd); return -1; }
    freeaddrinfo(ai);

    char req[8192];
    int n = snprintf(req, sizeof req,
                     "%s /api/v1/%s HTTP/1.1\r\nHost: %s\r\nConnection: close\r\nContent-Type: application/json\r\n"
                     "%s%s%sContent-Length: %zu\r\n\r\n%s",
                     method, path, host, token ? "Authorization: Bearer " : "", token ? token : "", token ? "\r\n" : "",
                     body ? strlen(body) : 0, body ? body : "");
    if (n < 0 || (size_t)n >= sizeof req) { close(fd); return -1; }
    for (int off = 0; off < n;) {
        ssize_t w = write(fd, req + off, (size_t)(n - off));
        if (w <= 0) { close(fd); return -1; }
        off += (int)w;
    }
    char *buf = malloc(MAX_RESP + 1);
    size_t len = 0;
    for (ssize_t r; len < MAX_RESP && (r = read(fd, buf + len, MAX_RESP - len)) > 0;) len += (size_t)r;
    close(fd);
    buf[len] = 0;
    int status = 0;
    if (sscanf(buf, "HTTP/1.%*d %d", &status) != 1) { free(buf); return -1; }
    char *b = strstr(buf, "\r\n\r\n");
    *resp = buf;
    *resp_body = b ? b + 4 : "";
    return status;
}

static void print_line(const char *endpoint, int status, const char *body) {
    /* body 已是 JSON（或空）；空的時候印 null */
    while (*body == ' ' || *body == '\n' || *body == '\r') body++;
    printf("{\"endpoint\": \"%s\", \"status\": %d, \"body\": %s}\n", endpoint, status, *body ? body : "null");
}

int main(int argc, char **argv) {
    char token[1024];
    if (argc > 1 && strcmp(argv[1], "--parse-token") == 0) {
        static char in[MAX_RESP + 1];
        size_t n = fread(in, 1, MAX_RESP, stdin);
        in[n] = 0;
        if (json_get_string(in, "token", token, sizeof token) != 0) return 1;
        printf("%s\n", token);
        return 0;
    }

    const char *env_tok = getenv("CEL_TOKEN");
    if (env_tok && *env_tok) {
        snprintf(token, sizeof token, "%s", env_tok);
    } else {
        const char *pf = getenv("CEL_PASS_FILE");
        if (!pf) { fprintf(stderr, "set CEL_TOKEN or CEL_PASS_FILE (a file with the password) first\n"); return 2; }
        FILE *f = fopen(pf, "r");
        if (!f) { fprintf(stderr, "cannot read %s: %s\n", pf, strerror(errno)); return 2; }
        char pw[512] = {0};
        if (!fgets(pw, sizeof pw, f)) pw[0] = 0;
        fclose(f);
        pw[strcspn(pw, "\r\n")] = 0;
        char eu[256], ep[1024], body[1400];
        if (json_escape(env_or("CEL_USER", "admin"), eu, sizeof eu) < 0 || json_escape(pw, ep, sizeof ep) < 0) return 2;
        snprintf(body, sizeof body, "{\"user\":\"%s\",\"pass\":\"%s\"}", eu, ep);
        char *resp = NULL;
        const char *rb = NULL;
        int st = http("POST", "auth/login", NULL, body, &resp, &rb);
        if (st != 200 || json_get_string(rb, "token", token, sizeof token) != 0) {
            fprintf(stderr, "sign-in failed (HTTP %d)\n", st);
            free(resp);
            return 1;
        }
        free(resp);
    }

    const char *paths[] = {"whoami", "status", "device"};
    for (size_t i = 0; i < sizeof paths / sizeof *paths; i++) {
        char *resp = NULL;
        const char *rb = NULL;
        int st = http("GET", paths[i], token, NULL, &resp, &rb);
        if (st < 0) { fprintf(stderr, "%s: cannot connect\n", paths[i]); return 1; }
        print_line(paths[i], st, rb);
        free(resp);
    }
    return 0;
}
