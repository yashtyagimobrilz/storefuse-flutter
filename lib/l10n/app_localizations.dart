import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @offlineMessage.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Check your connection before continuing.'**
  String get offlineMessage;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your store language. Your cart and sign-in are kept.'**
  String get languageDescription;

  /// No description provided for @appLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your app language.'**
  String get appLanguageDescription;

  /// No description provided for @appInterfaceLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appInterfaceLanguage;

  /// No description provided for @followStoreLanguage.
  ///
  /// In en, this message translates to:
  /// **'Follow store language'**
  String get followStoreLanguage;

  /// No description provided for @languageChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the language. Check your connection and try again.'**
  String get languageChangeFailed;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// No description provided for @connectedStore.
  ///
  /// In en, this message translates to:
  /// **'Connected store'**
  String get connectedStore;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @storeDarkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark theme is set by this store.'**
  String get storeDarkTheme;

  /// No description provided for @storeLightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light theme is set by this store.'**
  String get storeLightTheme;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @darkModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Use dark theme on this device.'**
  String get darkModeDescription;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get addToCart;

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get addedToCart;

  /// No description provided for @addedToWishlist.
  ///
  /// In en, this message translates to:
  /// **'Added to wishlist'**
  String get addedToWishlist;

  /// No description provided for @removedFromWishlist.
  ///
  /// In en, this message translates to:
  /// **'Removed from wishlist'**
  String get removedFromWishlist;

  /// No description provided for @wishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlist;

  /// No description provided for @wishlistIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Wishlist is empty'**
  String get wishlistIsEmpty;

  /// No description provided for @yourCartIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get yourCartIsEmpty;

  /// No description provided for @shopProducts.
  ///
  /// In en, this message translates to:
  /// **'Shop products'**
  String get shopProducts;

  /// No description provided for @noProductsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No products are available right now.'**
  String get noProductsAvailable;

  /// No description provided for @continueShopping.
  ///
  /// In en, this message translates to:
  /// **'Continue shopping'**
  String get continueShopping;

  /// No description provided for @continueToCheckout.
  ///
  /// In en, this message translates to:
  /// **'Continue to checkout'**
  String get continueToCheckout;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @totals.
  ///
  /// In en, this message translates to:
  /// **'Totals'**
  String get totals;

  /// No description provided for @tax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get tax;

  /// No description provided for @shipping.
  ///
  /// In en, this message translates to:
  /// **'Shipping'**
  String get shipping;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @couponCode.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get couponCode;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @firstName2.
  ///
  /// In en, this message translates to:
  /// **'First name *'**
  String get firstName2;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @lastName2.
  ///
  /// In en, this message translates to:
  /// **'Last name *'**
  String get lastName2;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address *'**
  String get address;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @countryIsoCode.
  ///
  /// In en, this message translates to:
  /// **'Country (ISO code)'**
  String get countryIsoCode;

  /// No description provided for @postcodePin.
  ///
  /// In en, this message translates to:
  /// **'Postcode / PIN'**
  String get postcodePin;

  /// No description provided for @pincodePostalCode.
  ///
  /// In en, this message translates to:
  /// **'Pincode / postal code'**
  String get pincodePostalCode;

  /// No description provided for @billing.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get billing;

  /// No description provided for @billingAddress.
  ///
  /// In en, this message translates to:
  /// **'Billing address'**
  String get billingAddress;

  /// No description provided for @billingAddressSaved.
  ///
  /// In en, this message translates to:
  /// **'Billing address saved'**
  String get billingAddressSaved;

  /// No description provided for @shippingAddressSaved.
  ///
  /// In en, this message translates to:
  /// **'Shipping address saved'**
  String get shippingAddressSaved;

  /// No description provided for @saveBilling.
  ///
  /// In en, this message translates to:
  /// **'Save billing'**
  String get saveBilling;

  /// No description provided for @saveShipping.
  ///
  /// In en, this message translates to:
  /// **'Save shipping'**
  String get saveShipping;

  /// No description provided for @deliverToADifferentAddress.
  ///
  /// In en, this message translates to:
  /// **'Deliver to a different address'**
  String get deliverToADifferentAddress;

  /// No description provided for @addressIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Address is required'**
  String get addressIsRequired;

  /// No description provided for @emailIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get emailIsRequired;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email required'**
  String get emailRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get invalidEmail;

  /// No description provided for @enterAValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get enterAValidEmail;

  /// No description provided for @firstNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required'**
  String get firstNameIsRequired;

  /// No description provided for @lastNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required'**
  String get lastNameIsRequired;

  /// No description provided for @passwordIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordIsRequired;

  /// No description provided for @passwordMustBeAtLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordMustBeAtLeast6Characters;

  /// No description provided for @atLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get atLeast6Characters;

  /// No description provided for @min6Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 6 characters'**
  String get min6Characters;

  /// No description provided for @min3Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 3 characters'**
  String get min3Characters;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordsMustMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords must match'**
  String get passwordsMustMatch;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOut2.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOut2;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @alreadyHaveAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAnAccount;

  /// No description provided for @dontHaveAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAnAccount;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @signInToAccessYourOrdersAndAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your orders and account'**
  String get signInToAccessYourOrdersAndAccount;

  /// No description provided for @enterYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterYourPassword;

  /// No description provided for @joinStore.
  ///
  /// In en, this message translates to:
  /// **'Join {value}'**
  String joinStore(String value);

  /// No description provided for @createAnAccountToStartShoppingAndTrackYourOrders.
  ///
  /// In en, this message translates to:
  /// **'Create an account to start shopping and track your orders'**
  String get createAnAccountToStartShoppingAndTrackYourOrders;

  /// No description provided for @reEnterYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get reEnterYourPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @showPasswords.
  ///
  /// In en, this message translates to:
  /// **'Show passwords'**
  String get showPasswords;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgotPassword;

  /// No description provided for @forgotPassword2.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword2;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @checkYourEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkYourEmail;

  /// No description provided for @resetYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetYourPassword;

  /// No description provided for @passwordResetInstructionsSent.
  ///
  /// In en, this message translates to:
  /// **'We have sent password reset instructions to {value}'**
  String passwordResetInstructionsSent(String value);

  /// No description provided for @enterEmailForResetLink.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address associated with your account and we will send you a reset link.'**
  String get enterEmailForResetLink;

  /// No description provided for @didntReceiveResetEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive the email? Check your spam folder or try again.'**
  String get didntReceiveResetEmailHint;

  /// No description provided for @tryAnotherEmail.
  ///
  /// In en, this message translates to:
  /// **'Try another email'**
  String get tryAnotherEmail;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get setNewPassword;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @ifAnAccountExistsCheckYourEmailForResetInstructions.
  ///
  /// In en, this message translates to:
  /// **'If an account exists, check your email for reset instructions.'**
  String get ifAnAccountExistsCheckYourEmailForResetInstructions;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get updatePassword;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdated;

  /// No description provided for @passwordUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully'**
  String get passwordUpdatedSuccessfully;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @addresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get addresses;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @noDownloadsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No downloads available'**
  String get noDownloadsAvailable;

  /// No description provided for @couldNotOpenDownload.
  ///
  /// In en, this message translates to:
  /// **'Could not open download.'**
  String get couldNotOpenDownload;

  /// No description provided for @noDownloadUrlAvailable.
  ///
  /// In en, this message translates to:
  /// **'No download URL available.'**
  String get noDownloadUrlAvailable;

  /// No description provided for @invalidDownloadUrl.
  ///
  /// In en, this message translates to:
  /// **'Invalid download URL.'**
  String get invalidDownloadUrl;

  /// No description provided for @signInToManageYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your account'**
  String get signInToManageYourAccount;

  /// No description provided for @signInToViewOrders.
  ///
  /// In en, this message translates to:
  /// **'Sign in to view orders'**
  String get signInToViewOrders;

  /// No description provided for @signInForFasterCheckoutSavedAddressesAndOrderTracking.
  ///
  /// In en, this message translates to:
  /// **'Sign in for faster checkout, saved addresses, and order tracking.'**
  String get signInForFasterCheckoutSavedAddressesAndOrderTracking;

  /// No description provided for @signInToUseYourSavedAddressesAndSpeedUpCheckout.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use your saved addresses and speed up checkout.'**
  String get signInToUseYourSavedAddressesAndSpeedUpCheckout;

  /// No description provided for @youWillNeedToSignInAgainToAccessYourAccount.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to access your account.'**
  String get youWillNeedToSignInAgainToAccessYourAccount;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @order.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get order;

  /// No description provided for @orderReceived.
  ///
  /// In en, this message translates to:
  /// **'Order received'**
  String get orderReceived;

  /// No description provided for @orderStatus.
  ///
  /// In en, this message translates to:
  /// **'Order status'**
  String get orderStatus;

  /// No description provided for @orderStatus2.
  ///
  /// In en, this message translates to:
  /// **'Order Status'**
  String get orderStatus2;

  /// No description provided for @orderTracking.
  ///
  /// In en, this message translates to:
  /// **'Order Tracking'**
  String get orderTracking;

  /// No description provided for @orderNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Order notes (optional)'**
  String get orderNotesOptional;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrdersYet;

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

  /// No description provided for @cancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel order?'**
  String get cancelOrder;

  /// No description provided for @thisWillRequestCancellationForThisOrder.
  ///
  /// In en, this message translates to:
  /// **'This will request cancellation for this order.'**
  String get thisWillRequestCancellationForThisOrder;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order Cancelled'**
  String get orderCancelled;

  /// No description provided for @thisOrderHasBeenCancelled.
  ///
  /// In en, this message translates to:
  /// **'This order has been cancelled.'**
  String get thisOrderHasBeenCancelled;

  /// No description provided for @orderRefunded.
  ///
  /// In en, this message translates to:
  /// **'Order Refunded'**
  String get orderRefunded;

  /// No description provided for @aRefundHasBeenProcessedForThisOrder.
  ///
  /// In en, this message translates to:
  /// **'A refund has been processed for this order.'**
  String get aRefundHasBeenProcessedForThisOrder;

  /// No description provided for @returnReason.
  ///
  /// In en, this message translates to:
  /// **'Return reason'**
  String get returnReason;

  /// No description provided for @whyAreYouReturning.
  ///
  /// In en, this message translates to:
  /// **'Why are you returning?'**
  String get whyAreYouReturning;

  /// No description provided for @returnRequested.
  ///
  /// In en, this message translates to:
  /// **'Return requested'**
  String get returnRequested;

  /// No description provided for @placed.
  ///
  /// In en, this message translates to:
  /// **'Placed'**
  String get placed;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get processing;

  /// No description provided for @preparingItems.
  ///
  /// In en, this message translates to:
  /// **'Preparing items'**
  String get preparingItems;

  /// No description provided for @shipped.
  ///
  /// In en, this message translates to:
  /// **'Shipped'**
  String get shipped;

  /// No description provided for @onTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get onTheWay;

  /// No description provided for @delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get delivered;

  /// No description provided for @packageReceived.
  ///
  /// In en, this message translates to:
  /// **'Package received'**
  String get packageReceived;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get statusPending;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'processing'**
  String get statusProcessing;

  /// No description provided for @statusOnHold.
  ///
  /// In en, this message translates to:
  /// **'on hold'**
  String get statusOnHold;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get statusCancelled;

  /// No description provided for @statusRefunded.
  ///
  /// In en, this message translates to:
  /// **'refunded'**
  String get statusRefunded;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get statusFailed;

  /// No description provided for @statusUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get statusUnknown;

  /// No description provided for @tracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get tracking;

  /// No description provided for @trackPackage.
  ///
  /// In en, this message translates to:
  /// **'Track Package'**
  String get trackPackage;

  /// No description provided for @trackingInformationIsNotAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'Tracking information is not available yet.'**
  String get trackingInformationIsNotAvailableYet;

  /// No description provided for @invoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoice;

  /// No description provided for @invoiceNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Invoice not available.'**
  String get invoiceNotAvailable;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @itemsAddedToCart.
  ///
  /// In en, this message translates to:
  /// **'Items added to cart'**
  String get itemsAddedToCart;

  /// No description provided for @secureCheckout.
  ///
  /// In en, this message translates to:
  /// **'Secure checkout'**
  String get secureCheckout;

  /// No description provided for @placeOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get placeOrder;

  /// No description provided for @reviewDeliveryAndTotal.
  ///
  /// In en, this message translates to:
  /// **'Review delivery and total'**
  String get reviewDeliveryAndTotal;

  /// No description provided for @reviewDeliveryOptionsAndTheUpdatedTotalBeforePlacingYourOrder.
  ///
  /// In en, this message translates to:
  /// **'Review delivery options and the updated total before placing your order.'**
  String get reviewDeliveryOptionsAndTheUpdatedTotalBeforePlacingYourOrder;

  /// No description provided for @selectAPaymentMethodAndAcceptTheStoreTerms.
  ///
  /// In en, this message translates to:
  /// **'Select a payment method and accept the store terms.'**
  String get selectAPaymentMethodAndAcceptTheStoreTerms;

  /// No description provided for @iAgreeToTheTermsAndConditions.
  ///
  /// In en, this message translates to:
  /// **'I agree to the terms and conditions'**
  String get iAgreeToTheTermsAndConditions;

  /// No description provided for @iAgreeToThe.
  ///
  /// In en, this message translates to:
  /// **'I agree to the'**
  String get iAgreeToThe;

  /// No description provided for @termsAndConditions.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get termsAndConditions;

  /// No description provided for @termsAndConditions2.
  ///
  /// In en, this message translates to:
  /// **'terms and conditions'**
  String get termsAndConditions2;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @completePurchaseSecurely.
  ///
  /// In en, this message translates to:
  /// **'Complete your purchase securely with the store\'s available payment options.'**
  String get completePurchaseSecurely;

  /// No description provided for @earlierCheckoutNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'An earlier checkout did not finish confirming. Recover that order before making another purchase.'**
  String get earlierCheckoutNotConfirmed;

  /// No description provided for @noCheckoutUrlReturned.
  ///
  /// In en, this message translates to:
  /// **'No checkout URL returned.'**
  String get noCheckoutUrlReturned;

  /// No description provided for @checkoutCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Checkout could not load. Return to checkout to retry.'**
  String get checkoutCouldNotLoad;

  /// No description provided for @paymentLinkNeedsAdapter.
  ///
  /// In en, this message translates to:
  /// **'This payment link needs a supported payment adapter.'**
  String get paymentLinkNeedsAdapter;

  /// No description provided for @paymentDestinationDisabled.
  ///
  /// In en, this message translates to:
  /// **'The store has not enabled this payment destination.'**
  String get paymentDestinationDisabled;

  /// No description provided for @unableToOpenCheckout.
  ///
  /// In en, this message translates to:
  /// **'Unable to open checkout. Please return and try again.'**
  String get unableToOpenCheckout;

  /// No description provided for @unapprovedCheckoutDestination.
  ///
  /// In en, this message translates to:
  /// **'Unapproved checkout destination.'**
  String get unapprovedCheckoutDestination;

  /// No description provided for @completeThisPaymentOnTheStoreWebsiteCheckout.
  ///
  /// In en, this message translates to:
  /// **'Complete this payment on the store website checkout.'**
  String get completeThisPaymentOnTheStoreWebsiteCheckout;

  /// No description provided for @awaitingPaymentConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment confirmation'**
  String get awaitingPaymentConfirmation;

  /// No description provided for @paymentWasNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Payment was not completed'**
  String get paymentWasNotCompleted;

  /// No description provided for @recoverPreviousCheckout.
  ///
  /// In en, this message translates to:
  /// **'Recover previous checkout'**
  String get recoverPreviousCheckout;

  /// No description provided for @recoverPreviousOrder.
  ///
  /// In en, this message translates to:
  /// **'Recover previous order'**
  String get recoverPreviousOrder;

  /// No description provided for @viewYourLatestOrder.
  ///
  /// In en, this message translates to:
  /// **'View your latest order'**
  String get viewYourLatestOrder;

  /// No description provided for @checkThePreviousAttemptBeforePlacingAnotherOrder.
  ///
  /// In en, this message translates to:
  /// **'Check the previous attempt before placing another order.'**
  String get checkThePreviousAttemptBeforePlacingAnotherOrder;

  /// No description provided for @orderRecoveryIsPendingCheckYourOrdersBeforeRetrying.
  ///
  /// In en, this message translates to:
  /// **'Order recovery is pending. Check your orders before retrying.'**
  String get orderRecoveryIsPendingCheckYourOrdersBeforeRetrying;

  /// No description provided for @orderRecoveryIsPendingContactTheStoreBeforePlacingAnotherOrder.
  ///
  /// In en, this message translates to:
  /// **'Order recovery is pending. Contact the store before placing another order.'**
  String get orderRecoveryIsPendingContactTheStoreBeforePlacingAnotherOrder;

  /// No description provided for @weCouldNotVerifyTheOrderYetCheckYourOrdersBeforeTryingAgain.
  ///
  /// In en, this message translates to:
  /// **'We could not verify the order yet. Check your orders before trying again.'**
  String get weCouldNotVerifyTheOrderYetCheckYourOrdersBeforeTryingAgain;

  /// No description provided for @checkDelivery.
  ///
  /// In en, this message translates to:
  /// **'Check delivery'**
  String get checkDelivery;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @deliveryIsUnavailableForThisAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery is unavailable for this address.'**
  String get deliveryIsUnavailableForThisAddress;

  /// No description provided for @thisPincodeMayNotBeServiceable.
  ///
  /// In en, this message translates to:
  /// **'This pincode may not be serviceable.'**
  String get thisPincodeMayNotBeServiceable;

  /// No description provided for @youQualifyForFreeShipping.
  ///
  /// In en, this message translates to:
  /// **'You qualify for free shipping!'**
  String get youQualifyForFreeShipping;

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @sale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get sale;

  /// No description provided for @selectAllOptions.
  ///
  /// In en, this message translates to:
  /// **'Select all options'**
  String get selectAllOptions;

  /// No description provided for @option.
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get option;

  /// No description provided for @skuValue.
  ///
  /// In en, this message translates to:
  /// **'SKU: {value}'**
  String skuValue(String value);

  /// No description provided for @shareProduct.
  ///
  /// In en, this message translates to:
  /// **'Share product'**
  String get shareProduct;

  /// No description provided for @relatedProducts.
  ///
  /// In en, this message translates to:
  /// **'Related products'**
  String get relatedProducts;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @yourReview.
  ///
  /// In en, this message translates to:
  /// **'Your review'**
  String get yourReview;

  /// No description provided for @submitReview.
  ///
  /// In en, this message translates to:
  /// **'Submit review'**
  String get submitReview;

  /// No description provided for @reviewSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Review submitted'**
  String get reviewSubmitted;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get noReviewsYet;

  /// No description provided for @couldNotLoadReviews.
  ///
  /// In en, this message translates to:
  /// **'Could not load reviews.'**
  String get couldNotLoadReviews;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @notifyMe.
  ///
  /// In en, this message translates to:
  /// **'Notify me'**
  String get notifyMe;

  /// No description provided for @notifyMeWhenBackInStock.
  ///
  /// In en, this message translates to:
  /// **'Notify me when back in stock'**
  String get notifyMeWhenBackInStock;

  /// No description provided for @backInStockSignupHint.
  ///
  /// In en, this message translates to:
  /// **'Signups are saved on your store. Email delivery requires a back-in-stock integration (see Bridge extensions docs).'**
  String get backInStockSignupHint;

  /// No description provided for @iAgreeToReceiveBackInStockEmails.
  ///
  /// In en, this message translates to:
  /// **'I agree to receive back-in-stock emails'**
  String get iAgreeToReceiveBackInStockEmails;

  /// No description provided for @signupRecorded.
  ///
  /// In en, this message translates to:
  /// **'Signup recorded.'**
  String get signupRecorded;

  /// No description provided for @bestSellers.
  ///
  /// In en, this message translates to:
  /// **'Best Sellers'**
  String get bestSellers;

  /// No description provided for @newArrivals.
  ///
  /// In en, this message translates to:
  /// **'New Arrivals'**
  String get newArrivals;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get noProductsYet;

  /// No description provided for @nothingHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHereYet;

  /// No description provided for @checkBackSoonForNewItems.
  ///
  /// In en, this message translates to:
  /// **'Check back soon for new items.'**
  String get checkBackSoonForNewItems;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories.'**
  String get noCategories;

  /// No description provided for @sortFilter.
  ///
  /// In en, this message translates to:
  /// **'Sort & filter'**
  String get sortFilter;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @popularity.
  ///
  /// In en, this message translates to:
  /// **'Popularity'**
  String get popularity;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @highestNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Highest / newest first'**
  String get highestNewestFirst;

  /// No description provided for @lowestOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Lowest / oldest first'**
  String get lowestOldestFirst;

  /// No description provided for @onSaleOnly.
  ///
  /// In en, this message translates to:
  /// **'On sale only'**
  String get onSaleOnly;

  /// No description provided for @minPrice.
  ///
  /// In en, this message translates to:
  /// **'Min price'**
  String get minPrice;

  /// No description provided for @maxPrice.
  ///
  /// In en, this message translates to:
  /// **'Max price'**
  String get maxPrice;

  /// No description provided for @searchProductsMin2Chars.
  ///
  /// In en, this message translates to:
  /// **'Search products (min 2 chars)'**
  String get searchProductsMin2Chars;

  /// No description provided for @searchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products...'**
  String get searchProducts;

  /// No description provided for @trendingSearches.
  ///
  /// In en, this message translates to:
  /// **'Trending Searches'**
  String get trendingSearches;

  /// No description provided for @startTypingToSearch.
  ///
  /// In en, this message translates to:
  /// **'Start typing to search'**
  String get startTypingToSearch;

  /// No description provided for @enterAtLeast2Characters.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters.'**
  String get enterAtLeast2Characters;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @tryADifferentSearchTerm.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term.'**
  String get tryADifferentSearchTerm;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @blog.
  ///
  /// In en, this message translates to:
  /// **'Blog'**
  String get blog;

  /// No description provided for @post.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post;

  /// No description provided for @noPostsYet.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get noPostsYet;

  /// No description provided for @aboutAndSupport.
  ///
  /// In en, this message translates to:
  /// **'About and support'**
  String get aboutAndSupport;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @privacyAndAccountDeletion.
  ///
  /// In en, this message translates to:
  /// **'Privacy and account deletion'**
  String get privacyAndAccountDeletion;

  /// No description provided for @accountDeletion.
  ///
  /// In en, this message translates to:
  /// **'Account deletion'**
  String get accountDeletion;

  /// No description provided for @requestAccountDeletion.
  ///
  /// In en, this message translates to:
  /// **'Request account deletion'**
  String get requestAccountDeletion;

  /// No description provided for @requestAccountDeletion2.
  ///
  /// In en, this message translates to:
  /// **'Request account deletion?'**
  String get requestAccountDeletion2;

  /// No description provided for @requestDeletion.
  ///
  /// In en, this message translates to:
  /// **'Request deletion'**
  String get requestDeletion;

  /// No description provided for @requestReceived.
  ///
  /// In en, this message translates to:
  /// **'Request received.'**
  String get requestReceived;

  /// No description provided for @privacyDeletionConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The store administrator will remove your customer account and process your personal data request. Required order records may be retained under the store privacy policy.'**
  String get privacyDeletionConfirmMessage;

  /// No description provided for @sendingRequest.
  ///
  /// In en, this message translates to:
  /// **'Sending request…'**
  String get sendingRequest;

  /// No description provided for @unableToLoadRequestStatus.
  ///
  /// In en, this message translates to:
  /// **'Unable to load request status. {value}'**
  String unableToLoadRequestStatus(String value);

  /// No description provided for @deletionRequestStatus.
  ///
  /// In en, this message translates to:
  /// **'Deletion request: {value}'**
  String deletionRequestStatus(String value);

  /// No description provided for @youCanRequestDeletionFromHereTheStoreProcessesRequestsThroughItsPrivacyToolsDeletingTheAppAloneDoesNotDeleteYourAccount.
  ///
  /// In en, this message translates to:
  /// **'You can request deletion from here. The store processes requests through its privacy tools. Deleting the app alone does not delete your account.'**
  String
  get youCanRequestDeletionFromHereTheStoreProcessesRequestsThroughItsPrivacyToolsDeletingTheAppAloneDoesNotDeleteYourAccount;

  /// No description provided for @connectingToYourStore.
  ///
  /// In en, this message translates to:
  /// **'Connecting to your store…'**
  String get connectingToYourStore;

  /// No description provided for @bridgeMinVersionError.
  ///
  /// In en, this message translates to:
  /// **'Bridge {version} is below minimum {minVersion}.'**
  String bridgeMinVersionError(String version, String minVersion);

  /// No description provided for @storeIsUnavailableRightNow.
  ///
  /// In en, this message translates to:
  /// **'Store is unavailable right now.'**
  String get storeIsUnavailableRightNow;

  /// No description provided for @couldNotConnectToStore.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the store.'**
  String get couldNotConnectToStore;

  /// No description provided for @emptyResponse.
  ///
  /// In en, this message translates to:
  /// **'Empty response.'**
  String get emptyResponse;

  /// No description provided for @unexpectedResponseShape.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response shape.'**
  String get unexpectedResponseShape;

  /// No description provided for @storeLanguageChangedRetry.
  ///
  /// In en, this message translates to:
  /// **'The store language changed. Please retry.'**
  String get storeLanguageChangedRetry;

  /// No description provided for @couldNotRestoreStoreSession.
  ///
  /// In en, this message translates to:
  /// **'Could not restore your store session.'**
  String get couldNotRestoreStoreSession;

  /// No description provided for @unresolvedCheckoutError.
  ///
  /// In en, this message translates to:
  /// **'An earlier checkout is unresolved. Restore its details and retry, or check your orders before starting another purchase.'**
  String get unresolvedCheckoutError;

  /// No description provided for @requestFailed.
  ///
  /// In en, this message translates to:
  /// **'Request failed ({value}).'**
  String requestFailed(String value);

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Session ended'**
  String get sessionEnded;

  /// No description provided for @sessionExpiredPleaseSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please sign in again.'**
  String get sessionExpiredPleaseSignInAgain;

  /// No description provided for @cartSessionExpiredPullToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Cart session expired. Pull to refresh.'**
  String get cartSessionExpiredPullToRefresh;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @somethingWentWrong2.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWentWrong2;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @youAreOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get youAreOffline;

  /// No description provided for @youAppearToBeOfflineCheckYourConnectionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Check your connection and try again.'**
  String get youAppearToBeOfflineCheckYourConnectionAndTryAgain;

  /// No description provided for @weCouldNotReachTheStoreTryAgainInAMoment.
  ///
  /// In en, this message translates to:
  /// **'We could not reach the store. Try again in a moment.'**
  String get weCouldNotReachTheStoreTryAgainInAMoment;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @thisFeatureIsUnavailableReturnHome.
  ///
  /// In en, this message translates to:
  /// **'This feature is unavailable. Return home'**
  String get thisFeatureIsUnavailableReturnHome;

  /// No description provided for @takingTooLong.
  ///
  /// In en, this message translates to:
  /// **'Taking too long?'**
  String get takingTooLong;

  /// No description provided for @updateTheStorefuseBridgePluginOnWordpress.
  ///
  /// In en, this message translates to:
  /// **'Update the StoreFuse Bridge plugin on WordPress.'**
  String get updateTheStorefuseBridgePluginOnWordpress;

  /// No description provided for @returnOrder.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get returnOrder;

  /// No description provided for @defaultOption.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultOption;

  /// No description provided for @quantityValue.
  ///
  /// In en, this message translates to:
  /// **'Qty: {value}'**
  String quantityValue(String value);

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order #{value}'**
  String orderNumber(String value);

  /// No description provided for @formattedTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {value}'**
  String formattedTotal(String value);

  /// No description provided for @productCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No products} =1{1 product} other{{count} products}}'**
  String productCount(int count);

  /// No description provided for @shipmentNumber.
  ///
  /// In en, this message translates to:
  /// **'Shipment {value}'**
  String shipmentNumber(String value);

  /// No description provided for @appVersionValue.
  ///
  /// In en, this message translates to:
  /// **'Version {value}'**
  String appVersionValue(String value);

  /// No description provided for @welcomeToStore.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {value}'**
  String welcomeToStore(String value);

  /// No description provided for @loadSectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load {value}'**
  String loadSectionFailed(String value);

  /// No description provided for @averageRating.
  ///
  /// In en, this message translates to:
  /// **'Average rating: {value}'**
  String averageRating(String value);

  /// No description provided for @deliveryAvailableTo.
  ///
  /// In en, this message translates to:
  /// **'Delivery available to {value}'**
  String deliveryAvailableTo(String value);

  /// No description provided for @deliveryUnavailableTo.
  ///
  /// In en, this message translates to:
  /// **'Delivery may not be available to {value}'**
  String deliveryUnavailableTo(String value);

  /// No description provided for @freeShippingRemaining.
  ///
  /// In en, this message translates to:
  /// **'Add {value} more for free shipping'**
  String freeShippingRemaining(String value);

  /// No description provided for @carrierValue.
  ///
  /// In en, this message translates to:
  /// **'Carrier: {value}'**
  String carrierValue(String value);

  /// No description provided for @originalPrice.
  ///
  /// In en, this message translates to:
  /// **'Original price {value}'**
  String originalPrice(String value);

  /// No description provided for @accountValue.
  ///
  /// In en, this message translates to:
  /// **'Account: {value}'**
  String accountValue(String value);

  /// No description provided for @downloadsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining: {value}'**
  String downloadsRemaining(String value);

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @selectOptions.
  ///
  /// In en, this message translates to:
  /// **'Select options'**
  String get selectOptions;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @sortByValue.
  ///
  /// In en, this message translates to:
  /// **'Sort by {value}'**
  String sortByValue(String value);

  /// No description provided for @ascendingOrder.
  ///
  /// In en, this message translates to:
  /// **'Ascending order'**
  String get ascendingOrder;

  /// No description provided for @descendingOrder.
  ///
  /// In en, this message translates to:
  /// **'Descending order'**
  String get descendingOrder;

  /// No description provided for @viewAsGrid.
  ///
  /// In en, this message translates to:
  /// **'View as grid'**
  String get viewAsGrid;

  /// No description provided for @viewAsList.
  ///
  /// In en, this message translates to:
  /// **'View as list'**
  String get viewAsList;

  /// No description provided for @aboutUs.
  ///
  /// In en, this message translates to:
  /// **'About Us'**
  String get aboutUs;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @novacellCompanyName.
  ///
  /// In en, this message translates to:
  /// **'Novacell Biotech Company Srl'**
  String get novacellCompanyName;

  /// No description provided for @novacellLocation.
  ///
  /// In en, this message translates to:
  /// **'Milan, Italy'**
  String get novacellLocation;

  /// No description provided for @aboutUsWhoWeAreTitle.
  ///
  /// In en, this message translates to:
  /// **'Who We Are'**
  String get aboutUsWhoWeAreTitle;

  /// No description provided for @aboutUsWhoWeAreBody.
  ///
  /// In en, this message translates to:
  /// **'Novacell Biotech Company Srl was established to research and develop integrative treatments in the areas of oncology, neurodegeneration, anti-aging, and in general for prevention and wellness. Our research laboratories are at the forefront of aging research, earning recognition for Novacell as a leader in dietary supplements and dermocosmetics with demonstrable results.'**
  String get aboutUsWhoWeAreBody;

  /// No description provided for @aboutUsResearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Research & Scientific Collaboration'**
  String get aboutUsResearchTitle;

  /// No description provided for @aboutUsResearchBody.
  ///
  /// In en, this message translates to:
  /// **'Dr. Pier Mario Biava leads our commitment to research and development in collaboration with leading international research institutes. Together we develop next-generation dermocosmetic and nutraceutical solutions centered on cellular regeneration and differentiation factors.'**
  String get aboutUsResearchBody;

  /// No description provided for @aboutUsScienceTitle.
  ///
  /// In en, this message translates to:
  /// **'Zebrafish Caviar™ & Cellular Health'**
  String get aboutUsScienceTitle;

  /// No description provided for @aboutUsScienceBody.
  ///
  /// In en, this message translates to:
  /// **'Zebrafish Caviar™ is an extract of zebrafish eggs composed of 99% proteins and 1% nucleic acids (DNA-RNA), standardized across 15 to 95 kDa protein fractions. Regenerative and differentiative factors support mitochondrial health, cell-cycle regulation, and telomere maintenance to help preserve cellular vitality.'**
  String get aboutUsScienceBody;

  /// No description provided for @aboutUsDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Important Information'**
  String get aboutUsDisclaimerTitle;

  /// No description provided for @aboutUsDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'Information provided is for informational purposes only and is not intended to diagnose or treat any disease. Dietary supplements are not a substitute for medical treatment, a varied balanced diet, or a healthy lifestyle.'**
  String get aboutUsDisclaimerBody;

  /// No description provided for @contactOfficeTitle.
  ///
  /// In en, this message translates to:
  /// **'Headquarters & Office Hours'**
  String get contactOfficeTitle;

  /// No description provided for @contactAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get contactAddressLabel;

  /// No description provided for @contactAddressValue.
  ///
  /// In en, this message translates to:
  /// **'Via Mauro Macchi 27, 20124 Milan, Italy'**
  String get contactAddressValue;

  /// No description provided for @contactOfficeHoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Office hours'**
  String get contactOfficeHoursLabel;

  /// No description provided for @contactOfficeHoursValue.
  ///
  /// In en, this message translates to:
  /// **'08:30 – 18:30'**
  String get contactOfficeHoursValue;

  /// No description provided for @contactOnlineOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'We do not sell products at the office. Orders are placed online or by phone.'**
  String get contactOnlineOnlyNotice;

  /// No description provided for @contactConsultationTitle.
  ///
  /// In en, this message translates to:
  /// **'FOR A FREE CONSULTATION'**
  String get contactConsultationTitle;

  /// No description provided for @contactConsultationBody.
  ///
  /// In en, this message translates to:
  /// **'For an accurate assessment via a free consultation, please email us at info@novacell.com or call us at +390247750809 (Monday to Friday, between 2:00 PM and 6:00 PM).\n\nIf you would like to place an order by phone, please call preferably in the morning, between 9:00 AM and 2:00 PM.'**
  String get contactConsultationBody;

  /// No description provided for @drPierMarioBiavaName.
  ///
  /// In en, this message translates to:
  /// **'Dr. Pier Mario Biava'**
  String get drPierMarioBiavaName;

  /// No description provided for @drPierMarioBiavaRole.
  ///
  /// In en, this message translates to:
  /// **'Scientific Director · Free Consultation'**
  String get drPierMarioBiavaRole;

  /// No description provided for @contactFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Write to Us'**
  String get contactFormTitle;

  /// No description provided for @contactFormRecipientLabel.
  ///
  /// In en, this message translates to:
  /// **'To: info@novacell.com'**
  String get contactFormRecipientLabel;

  /// No description provided for @contactFormNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get contactFormNameRequired;

  /// No description provided for @contactFormYourEmail.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get contactFormYourEmail;

  /// No description provided for @contactFormSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get contactFormSubject;

  /// No description provided for @contactFormSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Free consultation request'**
  String get contactFormSubjectHint;

  /// No description provided for @contactFormDefaultSubject.
  ///
  /// In en, this message translates to:
  /// **'Free consultation request'**
  String get contactFormDefaultSubject;

  /// No description provided for @contactFormMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get contactFormMessage;

  /// No description provided for @contactFormMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Write your message for Dr. Biava or our team...'**
  String get contactFormMessageHint;

  /// No description provided for @contactFormMessageRequired.
  ///
  /// In en, this message translates to:
  /// **'Message is required'**
  String get contactFormMessageRequired;

  /// No description provided for @contactFormSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send email to info@novacell.com'**
  String get contactFormSendButton;

  /// No description provided for @contactFormOpenEmailError.
  ///
  /// In en, this message translates to:
  /// **'Could not open email app. Please write to info@novacell.com.'**
  String get contactFormOpenEmailError;

  /// No description provided for @contactPhonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone Numbers'**
  String get contactPhonesTitle;

  /// No description provided for @contactDeptInfo.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get contactDeptInfo;

  /// No description provided for @contactDeptRegulatory.
  ///
  /// In en, this message translates to:
  /// **'Regulatory'**
  String get contactDeptRegulatory;

  /// No description provided for @contactDeptRnD.
  ///
  /// In en, this message translates to:
  /// **'Research & Development'**
  String get contactDeptRnD;

  /// No description provided for @contactDeptProduction.
  ///
  /// In en, this message translates to:
  /// **'Production'**
  String get contactDeptProduction;

  /// No description provided for @contactEmailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Directory'**
  String get contactEmailsTitle;

  /// No description provided for @contactEmailGeneral.
  ///
  /// In en, this message translates to:
  /// **'General information & consultation'**
  String get contactEmailGeneral;

  /// No description provided for @contactEmailScientific.
  ///
  /// In en, this message translates to:
  /// **'Scientific direction (Dr. Biava)'**
  String get contactEmailScientific;

  /// No description provided for @contactEmailOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get contactEmailOrders;

  /// No description provided for @contactEmailQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get contactEmailQuality;

  /// No description provided for @contactEmailRecruit.
  ///
  /// In en, this message translates to:
  /// **'Careers & recruitment'**
  String get contactEmailRecruit;

  /// No description provided for @contactDistributorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Distributors'**
  String get contactDistributorsTitle;

  /// No description provided for @contactDistributorsItalyNote.
  ///
  /// In en, this message translates to:
  /// **'Italy (Cell Integrity Brain & Age): Arnica Ingross Srl — Via Klagenfurt 64, 38121 Trento (TN), Tel. +39 0461 950883, info@arnica.it'**
  String get contactDistributorsItalyNote;

  /// No description provided for @contactDistributorsOtherNote.
  ///
  /// In en, this message translates to:
  /// **'Other product lines & international: Novacell Biotech Company Srl — Via Mauro Macchi 27, 20124 Milan, Tel. +39 02 4775 0809, info@novacell.com'**
  String get contactDistributorsOtherNote;

  /// No description provided for @homeNovacellIntro.
  ///
  /// In en, this message translates to:
  /// **'Novacell Biotech Company Srl was established to study and develop integrative treatments in oncology, neurodegeneration, anti-aging, prevention, and wellness. Guided by Dr. Pier Mario Biava\'s research with leading institutes, Novacell formulates cellular regeneration supplements and dermocosmetics.'**
  String get homeNovacellIntro;

  /// No description provided for @cartItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get cartItemsLabel;

  /// No description provided for @pieceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 pieces} =1{1 piece} other{{count} pieces}}'**
  String pieceCount(int count);

  /// No description provided for @atLeast8Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get atLeast8Characters;

  /// No description provided for @min8Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 8 characters'**
  String get min8Characters;

  /// No description provided for @passwordMustBeAtLeast8Characters.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordMustBeAtLeast8Characters;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in required'**
  String get signInRequired;

  /// No description provided for @signInRequiredForCartAndPurchase.
  ///
  /// In en, this message translates to:
  /// **'Please sign in or create an account to use your cart and buy products.'**
  String get signInRequiredForCartAndPurchase;

  /// No description provided for @signInRequiredToCheckout.
  ///
  /// In en, this message translates to:
  /// **'Please sign in or create an account to complete your purchase.'**
  String get signInRequiredToCheckout;

  /// No description provided for @registrationDisabled.
  ///
  /// In en, this message translates to:
  /// **'New account registration is currently disabled on this store.'**
  String get registrationDisabled;

  /// No description provided for @sessionCouldNotBeVerified.
  ///
  /// In en, this message translates to:
  /// **'Sign-in succeeded, but your session could not be verified. Please check store cookie settings.'**
  String get sessionCouldNotBeVerified;

  /// No description provided for @haveResetLinkOrCode.
  ///
  /// In en, this message translates to:
  /// **'I have a reset link or code'**
  String get haveResetLinkOrCode;

  /// No description provided for @resetLinkOrCode.
  ///
  /// In en, this message translates to:
  /// **'Reset link or code'**
  String get resetLinkOrCode;

  /// No description provided for @pasteResetLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the full reset link from your email or enter the reset key'**
  String get pasteResetLinkHint;

  /// No description provided for @usernameOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Username or email'**
  String get usernameOrEmail;

  /// No description provided for @resetKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Reset key is required'**
  String get resetKeyRequired;

  /// No description provided for @usernameOrEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Username or email is required'**
  String get usernameOrEmailRequired;

  /// No description provided for @emailViaMailApp.
  ///
  /// In en, this message translates to:
  /// **'Email info@novacell.com'**
  String get emailViaMailApp;

  /// No description provided for @couldNotAddProductToCart.
  ///
  /// In en, this message translates to:
  /// **'Could not add this product to your cart. Please try again.'**
  String get couldNotAddProductToCart;

  /// No description provided for @codiceFiscale.
  ///
  /// In en, this message translates to:
  /// **'Codice Fiscale (Tax Code)'**
  String get codiceFiscale;

  /// No description provided for @codiceFiscaleRequired.
  ///
  /// In en, this message translates to:
  /// **'Codice Fiscale is required for Italy'**
  String get codiceFiscaleRequired;

  /// No description provided for @invalidCodiceFiscale.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Codice Fiscale'**
  String get invalidCodiceFiscale;

  /// No description provided for @contactAddressValueJan2027.
  ///
  /// In en, this message translates to:
  /// **'Piazza San Sepolcro 2, 20123 Milan, Italy'**
  String get contactAddressValueJan2027;

  /// No description provided for @contactDistributorsOtherNoteJan2027.
  ///
  /// In en, this message translates to:
  /// **'Other product lines & international: Novacell Biotech Company Srl — Piazza San Sepolcro 2, 20123 Milan, Tel. +39 02 4775 0809, info@novacell.com'**
  String get contactDistributorsOtherNoteJan2027;

  /// No description provided for @removeFromCart.
  ///
  /// In en, this message translates to:
  /// **'Remove from cart'**
  String get removeFromCart;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'de', 'en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
