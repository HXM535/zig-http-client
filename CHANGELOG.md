# Changelog

## 0.2.0 (2026-08-17)

- Added `fetch` convenience API: `fetch.get`, `fetch.post`, `fetch.postJson`
- Added `Url.parse` for `http://host:port/path` decomposition
- Added `Request.setBodyJson` and `Request.setBodyForm` helpers
- Added error handling examples with `catch |err|`
- Improved cross-compilation support documentation

## 0.1.0 (2026-08-17)

- Initial release
- HTTP/1.1 client with GET/POST/PUT/DELETE support
- Unmanaged API: explicit `Allocator` and `Io` on every call
- Response parsing with status code, headers, and body
- Cross-compilation support (Windows, Linux, macOS, ARM64)
- Targets Zig 0.16.0
