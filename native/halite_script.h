/* SaltPlayerNext Script Host - 统一音源适配层（非 WebView）
 *
 * 用 QuickJS 原生引擎在同一进程内执行用户音源脚本，兼容两套协议：
 *   HS_KIND_MUSICFREE : MusicFree 插件（CommonJS module.exports）
 *   HS_KIND_LXMUSIC   : LX Music 自定义音源（事件驱动 globalThis.lx）
 *
 * 脚本被限制在独立 JSContext 中，只能看到宿主注入的能力：
 *   __haliteHttp / __haliteCrypto / __haliteLog
 * 拿不到文件系统、进程、宿主配置与数据库接口。
 *
 * 面向 Dart/原生侧的稳定 API（各平台 MethodChannel 直接映射）：
 *   hs_load(kind, script, id)              -> descriptor JSON
 *   hs_call(id, method, argsJson)          -> result JSON
 * method ∈ {search, resolve, lyric, pic}
 */
#ifndef HALITE_SCRIPT_H
#define HALITE_SCRIPT_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct HS_Host HS_Host;

typedef enum {
    HS_KIND_MUSICFREE = 0,
    HS_KIND_LXMUSIC = 1,
} HS_Kind;

HS_Host *hs_create(void);
void hs_destroy(HS_Host *host);

/* 返回 0 成功；out 写入 descriptor JSON。失败时 out 为 {"error":...}。 */
int hs_load(HS_Host *host, HS_Kind kind, const char *script,
            const char *id, char *out, size_t cap);

/* 返回 0 成功；out 写入结果 JSON。 */
int hs_call(HS_Host *host, const char *id, const char *method,
            const char *args_json, char *out, size_t cap);

int hs_unload(HS_Host *host, const char *id);

/* 由各平台注入：真实实现应走 WinHTTP / NSURLSession / OkHttp / Cronet，
 * 并强制 HTTPS、超时、域名白名单与响应体大小上限。
 * 本原型用 fork+execvp("curl") 做同步代理，便于在桌面端直接验证脚本协议。 */
typedef char *(*HS_HttpFn)(const char *url, const char *options_json);
void hs_set_http(HS_Host *host, HS_HttpFn fn);

/* 由宿主在 hs_load 之前调用，指向含 bootstrap_musicfree.js / bootstrap_lx.js 的目录。
 * Qt 版把两个 bootstrap 从 qrc 释放到临时目录后注入这里；CLI 用 --bootstrap-dir= 覆盖。 */
void hs_set_bootstrap_dir(const char *dir);

#ifdef __cplusplus
}
#endif
#endif
