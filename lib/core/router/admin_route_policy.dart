/// The public admin login page must not be treated as a protected admin page.
bool isProtectedAdminPath(String path) =>
    path == '/admin' || path.startsWith('/admin/');
