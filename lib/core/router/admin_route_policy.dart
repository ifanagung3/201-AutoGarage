/// The public admin login page must not be treated as a protected admin page.
bool isProtectedAdminPath(String path) =>
    path == '/admin' || path.startsWith('/admin/');

/// Halaman di luar Admin yang tetap dibuka di web.
const _webPublicPaths = {
  '/admin-login',
  '/verify-email',
  '/forgot-password',
  '/privasi',
};

/// Versi web hanya untuk admin: halaman pelanggan dialihkan ke dashboard, dan
/// dashboard sendiri meminta login. Null berarti halaman boleh dibuka.
String? webAdminRedirect(String path) =>
    isProtectedAdminPath(path) || _webPublicPaths.contains(path)
        ? null
        : '/admin';
