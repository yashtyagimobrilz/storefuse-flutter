import 'package:flutter_test/flutter_test.dart';
import 'package:storefuse_app/core/routing/store_href.dart';

void main() {
  test('storeHrefToRoute maps shop paths', () {
    expect(storeHrefToRoute('/shop'), '/products');
    expect(storeHrefToRoute('/category/shoes'), '/categories/shoes');
    expect(storeHrefToRoute('/product/widget'), '/products/widget');
    expect(storeHrefToRoute('/product-category/shoes/'), '/categories/shoes');
    expect(storeHrefToRoute('https://novapp.mobrilzinc.com/category/cellfood'), '/categories/cellfood');
    expect(storeHrefToRoute('/orders'), '/orders');
    expect(storeHrefToRoute('/search'), '/search');
    expect(storeHrefToRoute('/home'), '/home');
    expect(storeHrefToRoute('/'), '/home');
    expect(storeHrefToRoute('/categories'), '/categories');
    expect(storeHrefToRoute('/about'), '/settings/about');
    expect(storeHrefToRoute('/settings/about'), '/settings/about');
    expect(storeHrefToRoute('/about-us'), '/settings/about-us');
    expect(storeHrefToRoute('/settings/about-us'), '/settings/about-us');
    expect(storeHrefToRoute('/chi-siamo'), '/settings/about-us');
    expect(storeHrefToRoute('/ueber-uns'), '/settings/about-us');
    expect(storeHrefToRoute('/contact'), '/settings/contact');
    expect(storeHrefToRoute('/settings/contact'), '/settings/contact');
    expect(storeHrefToRoute('/contatti'), '/settings/contact');
    expect(storeHrefToRoute('/kontakt'), '/settings/contact');
  });
}
