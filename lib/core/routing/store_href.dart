/// Maps Bridge navigation/homepage hrefs to in-app GoRouter paths.
String? storeHrefToRoute(String href) {
  if (href.isEmpty) return null;
  var path = href.trim();

  // If full URL, extract path
  if (path.startsWith('http://') || path.startsWith('https://')) {
    final uri = Uri.tryParse(path);
    if (uri != null && uri.path.isNotEmpty) {
      path = uri.path;
    } else {
      return null;
    }
  }

  // Ensure leading slash and remove trailing slash
  if (!path.startsWith('/')) path = '/$path';
  while (path.endsWith('/') && path.length > 1) {
    path = path.substring(0, path.length - 1);
  }

  if (path == '/' || path == '/home') return '/home';
  if (path == '/shop' || path == '/products') return '/products';
  if (path.startsWith('/product/')) {
    final slug = path.replaceFirst('/product/', '');
    return slug.isEmpty ? null : '/products/$slug';
  }
  if (path.startsWith('/products/')) return path;
  if (path.startsWith('/category/')) {
    final slug = path.replaceFirst('/category/', '');
    return slug.isEmpty ? null : '/categories/$slug';
  }
  if (path.startsWith('/product-category/')) {
    final slug = path.replaceFirst('/product-category/', '');
    return slug.isEmpty ? null : '/categories/$slug';
  }
  if (path.startsWith('/categories/')) return path;
  if (path == '/cart') return '/cart';
  if (path == '/checkout') return '/cart/checkout';
  if (path == '/account' || path == '/my-account') return '/account';
  if (path == '/orders') return '/orders';
  if (path == '/search') return '/search';
  if (path == '/categories') return '/categories';
  if (path == '/posts' || path == '/home/posts') return '/home/posts';
  if (path.startsWith('/posts/')) {
    final slug = path.replaceFirst('/posts/', '');
    return slug.isEmpty ? null : '/home/posts/$slug';
  }
  if (path.startsWith('/home/posts/')) return path;
  if (path == '/settings') return '/settings';
  if (path == '/about' || path == '/settings/about') return '/settings/about';
  if (path == '/about-us' ||
      path == '/settings/about-us' ||
      path == '/chi-siamo' ||
      path == '/ueber-uns') {
    return '/settings/about-us';
  }
  if (path == '/contact' ||
      path == '/settings/contact' ||
      path == '/contatti' ||
      path == '/kontakt') {
    return '/settings/contact';
  }
  if (path == '/wishlist' || path == '/account/wishlist') {
    return '/account/wishlist';
  }
  if (path == '/addresses' || path == '/account/addresses') {
    return '/account/addresses';
  }
  return null;
}

/// Alias used by homepage/navigation widgets.
String? storeHrefToAppPath(String href) => storeHrefToRoute(href);
