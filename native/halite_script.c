/* SaltPlayerNext Script Host —— 音源脚本统一适配层（可编译运行的原型）
 *
 * 编译（跨平台统一走 CMake；命令行自检用 -DHALITE_BUILD_CLI=ON）。
 * 无 OpenSSL / libcurl 等外部依赖：MD5 内置实现，RNG 用系统 CSPRNG。
 *
 * 用法：
 *   ./halite_script --bootstrap-dir=. <mf|lx> <script.js> <method> [argsJson]
 *   method: descriptor | search | resolve | lyric | pic
 *
 * 生产版把 http_curl() 换成平台原生网络栈，并加 JS_SetInterruptHandler 超时、
 * 响应体上限、域名白名单；接口 halite_script.h 保持不变。
 */
#include "halite_script.h"

#include <ctype.h>
#include <errno.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#  include <windows.h>
#  include <bcrypt.h>
#else
#  include <sys/wait.h>
#  include <unistd.h>
#endif

#include "quickjs.h"
#include "quickjs-libc.h"

/* ---- 内置 MD5（无 OpenSSL 依赖，各平台结果一致） ---- */
typedef struct { uint32_t a, b, c, d; uint64_t len; unsigned char buf[64]; size_t used; } HsMd5;
static const uint32_t hs_md5_k[64] = {
  0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
  0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
  0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
  0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
  0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
  0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
  0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
  0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391};
static const int hs_md5_s[64] = {
  7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22, 5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
  4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23, 6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21};
static uint32_t hs_rol(uint32_t x, int c) { return (x << c) | (x >> (32 - c)); }
static void hs_md5_block(HsMd5 *m, const unsigned char *p) {
  uint32_t w[16], a = m->a, b = m->b, c = m->c, d = m->d;
  for (int i = 0; i < 16; i++)
    w[i] = (uint32_t)p[i*4] | ((uint32_t)p[i*4+1] << 8) | ((uint32_t)p[i*4+2] << 16) | ((uint32_t)p[i*4+3] << 24);
  for (int i = 0; i < 64; i++) {
    uint32_t f; int g;
    if (i < 16) { f = (b & c) | (~b & d); g = i; }
    else if (i < 32) { f = (d & b) | (~d & c); g = (5*i + 1) % 16; }
    else if (i < 48) { f = b ^ c ^ d; g = (3*i + 5) % 16; }
    else { f = c ^ (b | ~d); g = (7*i) % 16; }
    uint32_t t = d; d = c; c = b;
    b = b + hs_rol(a + f + hs_md5_k[i] + w[g], hs_md5_s[i]);
    a = t;
  }
  m->a += a; m->b += b; m->c += c; m->d += d;
}
static char *hs_md5_hex(const char *s) {
  HsMd5 m = {0x67452301u, 0xefcdab89u, 0x98badcfeu, 0x10325476u, 0, {0}, 0};
  const unsigned char *p = (const unsigned char *)s;
  size_t n = strlen(s);
  m.len = (uint64_t)n * 8;
  unsigned char block[64];
  while (n >= 64) { hs_md5_block(&m, p); p += 64; n -= 64; }
  memcpy(block, p, n); block[n++] = 0x80;
  if (n > 56) { memset(block + n, 0, 64 - n); hs_md5_block(&m, block); n = 0; }
  memset(block + n, 0, 56 - n);
  for (int i = 0; i < 8; i++) block[56 + i] = (unsigned char)(m.len >> (8 * i));
  hs_md5_block(&m, block);
  unsigned char d[16];
  uint32_t v[4] = {m.a, m.b, m.c, m.d};
  for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) d[i*4+j] = (unsigned char)(v[i] >> (8*j));
  char *hex = malloc(33);
  for (int i = 0; i < 16; i++) snprintf(hex + i*2, 3, "%02x", d[i]);
  return hex;
}

#define MAX_SOURCES 32
#define MAX_ARG 65536

typedef struct {
    char id[64];
    HS_Kind kind;
    JSContext *ctx;
} HS_Source;

struct HS_Host {
    JSRuntime *rt;
    HS_Source sources[MAX_SOURCES];
    int count;
    HS_HttpFn http;
};

static char g_bootstrap_dir[512] = ".";

static const char *bootstrap_file(HS_Kind kind) {
    return kind == HS_KIND_MUSICFREE ? "bootstrap_musicfree.js" : "bootstrap_lx.js";
}

/* ---------- 小工具 ---------- */

/* 不用 strdup：它是 POSIX 而非 ISO C，严格 -std=c11（CMAKE_C_EXTENSIONS OFF）
 * 下 glibc 不在 <string.h> 声明它，MSVC 里又只叫 _strdup。
 * 自己 malloc+memcpy，五平台通用，零外部依赖。 */
static char *xstrdup(const char *s) {
    s = s ? s : "";
    size_t n = strlen(s) + 1;
    char *p = malloc(n);
    if (p) memcpy(p, s, n);
    return p;
}

static char *json_escape(const char *s) {
    if (!s) return xstrdup("");
    size_t n = strlen(s), cap = n * 6 + 3, j = 0;
    char *out = malloc(cap);
    out[j++] = '"';
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)s[i];
        switch (c) {
            case '"': out[j++] = '\\'; out[j++] = '"'; break;
            case '\\': out[j++] = '\\'; out[j++] = '\\'; break;
            case '\n': out[j++] = '\\'; out[j++] = 'n'; break;
            case '\r': out[j++] = '\\'; out[j++] = 'r'; break;
            case '\t': out[j++] = '\\'; out[j++] = 't'; break;
            default:
                if (c < 0x20) { j += (size_t)snprintf(out + j, cap - j, "\\u%04x", c); }
                else out[j++] = (char)c;
        }
    }
    out[j++] = '"';
    out[j] = 0;
    return out;
}

static char *read_file(const char *path, size_t *len) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = malloc((size_t)n + 1);
    if (!buf) { fclose(f); return NULL; }
    size_t got = fread(buf, 1, (size_t)n, f);
    fclose(f);
    buf[got] = 0;
    if (len) *len = got;
    return buf;
}

static void safe_json(char *out, size_t cap, const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(out, cap, fmt, ap);
    va_end(ap);
}
/* ---------- 宿主能力：HTTP 代理 ---------- */

/* 从 options JSON 里做最小字段提取（原型级；生产版用真正的 JSON 解析）。 */
static char *json_str_field(const char *json, const char *key) {
    if (!json) return NULL;
    char pat[64];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(json, pat);
    if (!p) return NULL;
    p = strchr(p, ':');
    if (!p) return NULL;
    p++;
    while (*p && isspace((unsigned char)*p)) p++;
    if (*p != '"') return NULL;
    p++;
    const char *e = p;
    char *v = malloc(strlen(p) + 1);
    size_t j = 0;
    while (*e && *e != '"') {
        if (*e == '\\' && e[1]) {
            e++;
            switch (*e) {
                case 'n': v[j++] = '\n'; break;
                case 'r': v[j++] = '\r'; break;
                case 't': v[j++] = '\t'; break;
                default: v[j++] = *e; break;
            }
        } else v[j++] = *e;
        e++;
    }
    v[j] = 0;
    return v;
}

#ifdef _WIN32
static char *http_curl(const char *url, const char *options_json) {
  (void)url; (void)options_json;
  return xstrdup("{\"error\":\"Windows 下需由宿主经 hs_set_http 注入 WinHTTP 代理\"}");
}
#else
static char *http_curl(const char *url, const char *options_json) {
    char *method = json_str_field(options_json, "method");
    char *body = json_str_field(options_json, "body");
    if (!method || !*method) { free(method); method = xstrdup("GET"); }

    int fds[2];
    if (pipe(fds) != 0) return xstrdup("{\"error\":\"pipe failed\"}");

    pid_t pid = fork();
    if (pid == 0) {
        dup2(fds[1], STDOUT_FILENO);
        dup2(fds[1], STDERR_FILENO);
        close(fds[0]); close(fds[1]);
        char *argv[64];
        int a = 0;
        argv[a++] = (char *)"curl";
        argv[a++] = (char *)"-sS";
        argv[a++] = (char *)"-L";
        argv[a++] = (char *)"--max-time"; argv[a++] = (char *)"10";
        argv[a++] = (char *)"--max-filesize"; argv[a++] = (char *)"4194304";
        argv[a++] = (char *)"-X"; argv[a++] = method;
        /* headers:{"K":"V"} 粗解析 */
        const char *h = options_json ? strstr(options_json, "\"headers\"") : NULL;
        if (h) {
            const char *p = strchr(h, '{');
            while (p && *p && *p != '}') {
                p = strchr(p, '"');
                if (!p) break;
                p++;
                const char *ke = strchr(p, '"');
                if (!ke) break;
                char key[256];
                size_t kl = (size_t)(ke - p) < sizeof(key) - 1 ? (size_t)(ke - p) : sizeof(key) - 1;
                memcpy(key, p, kl); key[kl] = 0;
                p = strchr(ke, ':');
                if (!p) break;
                p++;
                while (*p && isspace((unsigned char)*p)) p++;
                if (*p == '"') {
                    p++;
                    const char *ve = strchr(p, '"');
                    if (!ve) break;
                    char val[1024];
                    size_t vl = (size_t)(ve - p) < sizeof(val) - 1 ? (size_t)(ve - p) : sizeof(val) - 1;
                    memcpy(val, p, vl); val[vl] = 0;
                    char *hdr = malloc(kl + vl + 4);
                    snprintf(hdr, kl + vl + 4, "%s: %s", key, val);
                    argv[a++] = (char *)"-H"; argv[a++] = hdr;
                    p = ve + 1;
                } else p++;
            }
        }
        if (body && *body) {
            argv[a++] = (char *)"--data-raw"; argv[a++] = body;
        }
        argv[a++] = (char *)"-w"; argv[a++] = (char *)"\n__HALITE_STATUS__%{http_code}";
        argv[a++] = (char *)url;
        argv[a] = NULL;
        execvp("curl", argv);
        _exit(127);
    }
    close(fds[1]);
    size_t cap = 8192, len = 0;
    char *buf = malloc(cap);
    ssize_t r;
    while ((r = read(fds[0], buf + len, cap - len - 1)) > 0) {
        len += (size_t)r;
        if (len >= cap - 1) { cap *= 2; buf = realloc(buf, cap); }
        if (len > 4u * 1024 * 1024) break;
    }
    close(fds[0]);
    int status = 0;
    waitpid(pid, &status, 0);
    buf[len] = 0;

    int code = 0;
    char *mark = strstr(buf, "\n__HALITE_STATUS__");
    if (mark) { *mark = 0; code = atoi(mark + strlen("\n__HALITE_STATUS__")); }

    char *esc = json_escape(buf);
    char *out = malloc(strlen(esc) + 128);
    if (code == 0) snprintf(out, strlen(esc) + 128, "{\"error\":%s}", esc);
    else snprintf(out, strlen(esc) + 128, "{\"statusCode\":%d,\"body\":%s}", code, esc);
    free(esc); free(buf); free(method); free(body);
    return out;
}
#endif

/* ---------- 宿主能力：crypto / log ---------- */

static char *crypto_call(const char *op, const char *arg) {
    if (strcmp(op, "md5") == 0) {
        return hs_md5_hex(arg);
    }
    if (strcmp(op, "randomBytes") == 0) {
        int n = atoi(arg);
        if (n < 1) n = 16;
        if (n > 256) n = 256;
        unsigned char b[256] = {0};
#ifdef _WIN32
        if (BCryptGenRandom(NULL, b, (ULONG)n, BCRYPT_USE_SYSTEM_PREFERRED_RNG) != 0)
            return xstrdup("null");
#else
        FILE *f = fopen("/dev/urandom", "rb");
        if (f) { size_t g = fread(b, 1, (size_t)n, f); fclose(f); if ((int)g != n) return xstrdup("null"); }
        else return xstrdup("null");
#endif
        char hex[513];
        for (int i = 0; i < n; i++) snprintf(hex + i * 2, 3, "%02x", b[i]);
        char *q = malloc(513);
        snprintf(q, 513, "%s", hex);
        return q;
    }
    return xstrdup("null");
}

static JSValue js_halite_http(JSContext *ctx, JSValueConst this_val, int argc, JSValueConst *argv) {
    (void)this_val;
    HS_Host *host = (HS_Host *)JS_GetContextOpaque(ctx);
    if (argc < 1) return JS_UNDEFINED;
    const char *url = JS_ToCString(ctx, argv[0]);
    const char *opts = argc > 1 ? JS_ToCString(ctx, argv[1]) : NULL;
    char *res = (host && host->http ? host->http : http_curl)(url ? url : "", opts);
    JSValue v = JS_NewString(ctx, res ? res : "{\"error\":\"http failed\"}");
    JS_FreeCString(ctx, url);
    if (opts) JS_FreeCString(ctx, opts);
    free(res);
    return v;
}

static JSValue js_halite_crypto(JSContext *ctx, JSValueConst this_val, int argc, JSValueConst *argv) {
    (void)this_val;
    const char *op = argc > 0 ? JS_ToCString(ctx, argv[0]) : NULL;
    const char *arg = argc > 1 ? JS_ToCString(ctx, argv[1]) : NULL;
    char *r = crypto_call(op ? op : "", arg ? arg : "");
    JSValue v = JS_NewString(ctx, r);
    JS_FreeCString(ctx, op); JS_FreeCString(ctx, arg); free(r);
    return v;
}

static JSValue js_halite_log(JSContext *ctx, JSValueConst this_val, int argc, JSValueConst *argv) {
    (void)this_val;
    if (argc > 0) {
        const char *s = JS_ToCString(ctx, argv[0]);
        fprintf(stderr, "[script] %s\n", s ? s : "");
        JS_FreeCString(ctx, s);
    }
    return JS_UNDEFINED;
}

static void run_jobs(JSRuntime *rt, JSContext *ctx) {
    JSContext *c;
    for (int i = 0; i < 256; i++) {
        int r = JS_ExecutePendingJob(rt, &c);
        if (r <= 0) break;
        (void)ctx;
    }
}

static int eval_str(JSContext *ctx, const char *code, const char *name, char *err, size_t cap) {
    JSValue v = JS_Eval(ctx, code, strlen(code), name, JS_EVAL_TYPE_GLOBAL);
    if (JS_IsException(v)) {
        JSValue e = JS_GetException(ctx);
        const char *s = JS_ToCString(ctx, e);
        snprintf(err, cap, "%s", s ? s : "unknown JS error");
        JS_FreeCString(ctx, s);
        JS_FreeValue(ctx, e);
        JS_FreeValue(ctx, v);
        return -1;
    }
    JS_FreeValue(ctx, v);
    return 0;
}

static char *value_to_json(JSContext *ctx, JSValue v) {
    JSValue s = JS_JSONStringify(ctx, v, JS_UNDEFINED, JS_UNDEFINED);
    const char *p = JS_ToCString(ctx, s);
    char *out = xstrdup(p ? p : "null");
    JS_FreeCString(ctx, p);
    JS_FreeValue(ctx, s);
    return out;
}

static JSValue global_get(JSContext *ctx, const char *name) {
    JSValue g = JS_GetGlobalObject(ctx);
    JSValue v = JS_GetPropertyStr(ctx, g, name);
    JS_FreeValue(ctx, g);
    return v;
}

/* ---------- 头部注释元信息（LX 的 @name 等） ---------- */

static char *parse_lx_meta(const char *script) {
    char *out = malloc(4096);
    out[0] = 0;
    const char *keys[] = {"@name", "@description", "@version", "@author", "@homepage"};
    const char *names[] = {"name", "description", "version", "author", "homepage"};
    size_t used = 1;
    strcat(out, "{");
    for (int i = 0; i < 5; i++) {
        const char *p = strstr(script, keys[i]);
        char val[512] = "";
        if (p) {
            p += strlen(keys[i]);
            while (*p && (*p == ' ' || *p == '\t' || *p == '*')) p++;
            const char *e = p;
            while (*e && *e != '\n' && *e != '\r' && *e != '*') e++;
            size_t l = (size_t)(e - p) < sizeof(val) - 1 ? (size_t)(e - p) : sizeof(val) - 1;
            memcpy(val, p, l); val[l] = 0;
            while (strlen(val) > 0 && val[strlen(val) - 1] == ' ') val[strlen(val) - 1] = 0;
        }
        char *q = json_escape(val);
        used += (size_t)snprintf(out + used, 4096 - used, "%s\"%s\":%s", i ? "," : "", names[i], q);
        free(q);
    }
    strcat(out, "}");
    return out;
}

/* ---------- 公开 API ---------- */

HS_Host *hs_create(void) {
    HS_Host *h = calloc(1, sizeof(HS_Host));
    h->rt = JS_NewRuntime();
    if (!h->rt) { free(h); return NULL; }
    JS_SetMemoryLimit(h->rt, 16 * 1024 * 1024);   /* 单引擎硬上限 16 MB */
    return h;
}

void hs_set_http(HS_Host *host, HS_HttpFn fn) { if (host) host->http = fn; }
void hs_set_bootstrap_dir(const char *dir) {
    if (dir && *dir) snprintf(g_bootstrap_dir, sizeof(g_bootstrap_dir), "%s", dir);
}

static HS_Source *find_source(HS_Host *h, const char *id) {
    for (int i = 0; i < h->count; i++)
        if (strcmp(h->sources[i].id, id) == 0) return &h->sources[i];
    return NULL;
}

int hs_load(HS_Host *h, HS_Kind kind, const char *script, const char *id, char *out, size_t cap) {
    if (!h || !script || !id) { safe_json(out, cap, "{\"error\":\"bad args\"}"); return -1; }
    if (find_source(h, id)) { safe_json(out, cap, "{\"error\":\"source id already loaded\"}"); return -1; }
    if (h->count >= MAX_SOURCES) { safe_json(out, cap, "{\"error\":\"too many sources\"}"); return -1; }

    char err[1024] = "";
    /* setup 内部创建 ctx，这里用一次调用完成并取回 descriptor 后再登记 */
    JSContext *ctx = JS_NewContextRaw(h->rt);
    JS_SetContextOpaque(ctx, h);
    JS_AddIntrinsicBaseObjects(ctx);
    JS_AddIntrinsicEval(ctx);
    JS_AddIntrinsicMapSet(ctx);
    JS_AddIntrinsicProxy(ctx);
    JS_AddIntrinsicAToB(ctx);
    JS_AddIntrinsicPromise(ctx);
    JS_AddIntrinsicJSON(ctx);
    JS_AddIntrinsicDate(ctx);
    JS_AddIntrinsicRegExp(ctx);
    JS_AddIntrinsicTypedArrays(ctx);
    JS_AddIntrinsicBigInt(ctx);
    JSValue g = JS_GetGlobalObject(ctx);
    JS_SetPropertyStr(ctx, g, "__haliteHttp", JS_NewCFunction(ctx, js_halite_http, "__haliteHttp", 2));
    JS_SetPropertyStr(ctx, g, "__haliteCrypto", JS_NewCFunction(ctx, js_halite_crypto, "__haliteCrypto", 2));
    JS_SetPropertyStr(ctx, g, "__haliteLog", JS_NewCFunction(ctx, js_halite_log, "__haliteLog", 1));
    JS_FreeValue(ctx, g);

    char path[1024];
    snprintf(path, sizeof(path), "%s/%s", g_bootstrap_dir, bootstrap_file(kind));
    char *boot = read_file(path, NULL);
    if (!boot) { snprintf(err, sizeof(err), "cannot read %.900s", path); goto fail; }
    if (eval_str(ctx, boot, "halite-bootstrap.js", err, sizeof(err))) { free(boot); goto fail; }
    free(boot);

    char *meta = parse_lx_meta(script);
    char code[MAX_ARG + 128];
    snprintf(code, sizeof(code), "globalThis.__haliteMeta = %s; globalThis.__haliteArgs = {};", meta);
    free(meta);
    eval_str(ctx, code, "halite-meta.js", err, sizeof(err));
    if (eval_str(ctx, script, "user-source.js", err, sizeof(err))) goto fail;
    run_jobs(h->rt, ctx);

    const char *driver =
        "__haliteResult = null;"
        "Promise.resolve(__haliteDescriptor()).then(v => { __haliteResult = v; },"
        " e => { __haliteResult = {error: String(e && e.message || e)}; });";
    if (eval_str(ctx, driver, "halite-descriptor.js", err, sizeof(err))) goto fail;
    run_jobs(h->rt, ctx);
    JSValue res = global_get(ctx, "__haliteResult");
    char *json = value_to_json(ctx, res);
    JS_FreeValue(ctx, res);
    /* 补上 id，方便上层索引 */
    if (json && strcmp(json, "null") != 0 && json[0] == '{') {
        json[strlen(json) - 1] = 0;
        snprintf(out, cap, "%s,\"id\":\"%s\"}", json, id);
    } else safe_json(out, cap, "{\"error\":\"%s\"}", err[0] ? err : "empty descriptor");
    free(json);

    HS_Source *s = &h->sources[h->count++];
    snprintf(s->id, sizeof(s->id), "%s", id);
    s->kind = kind;
    s->ctx = ctx;
    return 0;

fail:
    safe_json(out, cap, "{\"error\":\"%s\"}", err[0] ? err : "load failed");
    JS_FreeContext(ctx);
    return -1;
}

int hs_call(HS_Host *h, const char *id, const char *method, const char *args_json, char *out, size_t cap) {
    HS_Source *s = find_source(h, id);
    if (!s) { safe_json(out, cap, "{\"error\":\"source not loaded\"}"); return -1; }
    JSContext *ctx = s->ctx;
    char err[1024] = "";
    char code[MAX_ARG + 512];
    const char *a = (args_json && *args_json) ? args_json : "{}";
    if (strcmp(method, "descriptor") == 0) {
        snprintf(code, sizeof(code),
            "globalThis.__haliteArgs = {}; __haliteResult = null;"
            "Promise.resolve(__haliteDescriptor()).then(v=>{__haliteResult=v;},"
            "e=>{__haliteResult={error:String(e&&e.message||e)};});");
    } else {
        char *m = json_escape(method); /* JSON 字符串字面量同时是合法的 JS 字符串字面量 */
        snprintf(code, sizeof(code),
            "globalThis.__haliteArgs = %s; __haliteResult = null;"
            "Promise.resolve(__haliteInvoke(%s, __haliteArgs)).then("
            "v=>{__haliteResult = v===undefined?null:v;},"
            "e=>{__haliteResult={error:String(e&&e.message||e)};});",
            a, m);
        free(m);
    }
    if (eval_str(ctx, code, "halite-invoke.js", err, sizeof(err))) {
        safe_json(out, cap, "{\"error\":\"%s\"}", err);
        return -1;
    }
    run_jobs(h->rt, ctx);
    JSValue res = global_get(ctx, "__haliteResult");
    char *json = value_to_json(ctx, res);
    JS_FreeValue(ctx, res);
    safe_json(out, cap, "%s", json ? json : "null");
    free(json);
    return 0;
}

int hs_unload(HS_Host *h, const char *id) {
    HS_Source *s = find_source(h, id);
    if (!s) return -1;
    JS_FreeContext(s->ctx);
    int idx = (int)(s - h->sources);
    for (int i = idx; i < h->count - 1; i++) h->sources[i] = h->sources[i + 1];
    h->count--;
    return 0;
}

void hs_destroy(HS_Host *h) {
    if (!h) return;
    for (int i = 0; i < h->count; i++) JS_FreeContext(h->sources[i].ctx);
    JS_FreeRuntime(h->rt);
    free(h);
}

/* ---------- CLI 自检入口 ---------- */

#ifdef HALITE_SCRIPT_CLI
int main(int argc, char **argv) {
    int i = 1;
    if (argc > i && strncmp(argv[i], "--bootstrap-dir=", 16) == 0) {
        snprintf(g_bootstrap_dir, sizeof(g_bootstrap_dir), "%s", argv[i] + 16);
        i++;
    }
    if (argc - i < 3) {
        fprintf(stderr, "usage: halite_script [--bootstrap-dir=DIR] <mf|lx> <script.js> <method> [argsJson]\n");
        return 2;
    }
    HS_Kind kind = strcmp(argv[i], "lx") == 0 ? HS_KIND_LXMUSIC : HS_KIND_MUSICFREE;
    const char *script_path = argv[i + 1];
    const char *method = argv[i + 2];
    const char *args = argc - i > 3 ? argv[i + 3] : "{}";
    char *script = read_file(script_path, NULL);
    if (!script) { fprintf(stderr, "cannot read script: %s\n", script_path); return 2; }

    HS_Host *h = hs_create();
    char out[1 << 20];
    int r = hs_load(h, kind, script, "demo", out, sizeof(out));
    fprintf(stderr, "descriptor: %s\n", out);
    if (r) { hs_destroy(h); free(script); return 1; }
    if (strcmp(method, "descriptor") != 0) {
        hs_call(h, "demo", method, args, out, sizeof(out));
        printf("%s\n", out);
    } else printf("%s\n", out);
    hs_destroy(h);
    free(script);
    return 0;
}
#endif
