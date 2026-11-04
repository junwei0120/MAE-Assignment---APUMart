# APUMart – Campus Marketplace Application

APUMart is a Flutter-based mobile marketplace designed to connect members of the Asia Pacific University (APU) community. It provides a platform where buyers can discover and purchase products, sellers can manage their shops and orders, and administrators can supervise marketplace activities.

The application is developed using **Flutter and Dart**, with **Firebase** services supporting authentication, cloud data storage, file storage, notifications, and selected server-side operations.

---

## Table of Contents

- [1. Project Overview](#1-project-overview)
- [2. Team Members](#2-team-members)
- [3. Technology Stack](#3-technology-stack)
- [4. Architecture – Model-View-ViewModel (MVM)](#4-architecture--model-view-viewmodel-mvm)
- [5. Project Structure](#5-project-structure)
- [6. Application Components and Functionalities](#6-application-components-and-functionalities)
  - [6.1 Authentication Module](#61-authentication-module)
  - [6.2 Administrator Module](#62-administrator-module)
  - [6.3 Buyer Module](#63-buyer-module)
  - [6.4 Seller Module](#64-seller-module)
  - [6.5 Shared Components](#65-shared-components)
- [7. Models and Data Representation](#7-models-and-data-representation)
- [8. Services and Business Operations](#8-services-and-business-operations)
- [9. Firebase and Backend Integration](#9-firebase-and-backend-integration)
- [10. Navigation and Application Startup](#10-navigation-and-application-startup)
- [11. Testing](#11-testing)
- [12. Installation and Setup](#12-installation-and-setup)
- [13. Running the Application](#13-running-the-application)
- [14. Important Configuration and Security Notes](#14-important-configuration-and-security-notes)

---

## 1. Project Overview

### 1.1 Purpose

APUMart is a campus-oriented e-commerce application that supports three main user roles:

| User role | Main responsibility |
|---|---|
| **Administrator** | Oversees users, sellers, products, categories, complaints and marketplace analytics. |
| **Buyer** | Browses products, manages a shopping cart, places orders, communicates with sellers and submits reviews. |
| **Seller** | Manages a shop, publishes products, processes orders and communicates with buyers. |

The application uses role-based access and role-specific interfaces to provide different functions to administrators, buyers and sellers.

### 1.2 Main Features

- User registration, login and email verification.
- Google sign-in and password recovery.
- Role-based application access.
- Product browsing, searching and category filtering.
- Product images, descriptions, variants, prices and stock information.
- Shopping cart and checkout.
- Order placement, cancellation and return/refund requests.
- Seller application and administrator approval.
- Seller product and shop management.
- Product reviews and ratings.
- Buyer-seller real-time messaging, including image messages.
- In-app and push notifications.
- User profile and account settings.
- Administrator dashboard and marketplace analytics.
- Administrator management of users, sellers, products and complaints.
- Light and dark application themes.
- Internet connection and permission handling.

---

## 2. Team Members

The project is divided into three main role-based modules.

| Team member | Assigned role | Main module |
|---|---|---|
| **LIMJUNWEI** | Administrator | Admin dashboard, analytics and marketplace administration |
| **LIM FU YUNG** | Buyer | Buyer shopping and customer-facing functions |
| **TANG SHYE AN** | Seller | Seller shop, product and order management |

### 2.1 Administrator – LIMJUNWEI

The Administrator module provides the management functions required to supervise the APUMart marketplace.

Main responsibilities and components:

- Administrator dashboard and marketplace statistics.
- User management, including user creation, updating and deletion.
- Seller application review and approval/rejection.
- Product approval and rejection.
- Product category management.
- Complaint monitoring and resolution.
- Marketplace analytics and reporting.
- Administrator profile and notification settings.
- Reusable administrator interface components, such as the sidebar, app bar, search bar, status indicators and statistic cards.

### 2.2 Buyer – LIM FU YUNG

The Buyer module provides the shopping experience for customers using APUMart.

Main responsibilities and components:

- Buyer home page and product discovery.
- Product details and product reviews.
- Shopping cart and checkout.
- Favourite products.
- Order history and order status.
- Order cancellation and return/refund requests.
- Product rating and review submission.
- Buyer profile, address and account settings.
- Customer support and communication with sellers.
- Buyer navigation and notifications.

### 2.3 Seller – TANG SHYE AN

The Seller module provides the tools required for sellers to operate their shops.

Main responsibilities and components:

- Seller dashboard and sales/order overview.
- Seller application.
- Shop profile and shop display.
- Add, edit and manage products.
- Product search and category-based product listing.
- Order management and order status updates.
- Payment confirmation and shipment processing.
- Return/refund request handling.
- Buyer-seller messaging.
- Seller profile, account security and system settings.
- Seller feedback and notification pages.

> **Contribution note:** The table above records the team's assigned module responsibilities. Shared services, models and infrastructure support more than one role. Individual file ownership should be confirmed against the team's actual Git history or contribution records.

---

## 3. Technology Stack

| Technology / Package | Purpose in APUMart |
|---|---|
| **Flutter** | Cross-platform application framework and user interface development. |
| **Dart** | Main programming language. |
| **Firebase Core** | Initializes Firebase in the Flutter application. |
| **Firebase Authentication** | Handles user authentication and account identity. |
| **Cloud Firestore** | Stores and retrieves application data, including users, products, orders, chats and notifications. |
| **Firebase Storage** | Stores uploaded images and other file assets. |
| **Firebase Cloud Messaging (FCM)** | Supports push notifications. |
| **Firebase Cloud Functions** | Runs backend operations triggered by Firestore events or callable requests. |
| **Provider** | Provides application-wide state, including theme state, and supports provider-based state access in selected screens. |
| **Google Sign-In** | Supports Google account authentication. |
| **Shared Preferences** | Stores small local preferences, such as onboarding/session-related state. |
| **Image Picker** | Allows users to select images from their device. |
| **Image Cropper** | Supports image cropping. |
| **Cached Network Image** | Displays network images with caching support. |
| **Flutter Local Notifications** | Displays local notifications on supported devices. |
| **Permission Handler** | Requests and checks device permissions. |
| **Geolocator** | Supports location permission and location retrieval. |
| **Connectivity Plus** | Checks network connectivity. |
| **Bot Toast** | Displays application toast messages. |
| **Photo View** | Supports viewing images in an enlarged/full-screen format. |
| **Flutter Test / Integration Test** | Supports automated widget and application flow testing. |

Package versions and the Dart SDK requirement are defined in `pubspec.yaml`.

---

## 4. Architecture – Model-View-ViewModel (MVM)

APUMart follows the **Model-View-ViewModel (MVM)** architectural approach. The application separates data representation, user interface presentation and presentation-related logic to improve code organization and maintainability.

### 4.1 Architecture Overview

```text
                    APUMart Application
                            |
             +--------------+--------------+
             |              |              |
          MODEL            VIEW         VIEWMODEL
             |              |              |
       Data objects     User interface   UI state and
       and structures   and interaction  presentation logic
             |              |              |
             +--------------+--------------+
                            |
                         SERVICES
                            |
                  Firebase / Device APIs
                            |
              Authentication, Firestore,
              Storage, Messaging, Location
```

The services folder provides reusable data and infrastructure operations used by the application layers. It is not a replacement for the three MVM components.

### 4.2 Model

**Location:** `lib/models/`

The Model layer represents the application's data structures. It defines the data fields and conversion logic used when application data is read from or written to Firebase.

Main model files:

| File | Responsibility |
|---|---|
| `product/product_model.dart` | Defines `Product` and `ProductVariant`, including product information, images, categories, price, stock and availability. It also converts Firestore product data into application objects. |
| `user/user_model.dart` | Defines `UserModel`, including UID, email, username, phone, date of birth, address, roles, active role and account creation date. `toMap()` converts the model into a Firestore-compatible map. |
| `user/user_apply_seller_model.dart` | Defines `UserApplySeller`, which represents a seller application containing applicant and shop information, application status and submission date. |

**Why the Model layer is important:**

- Keeps data structures consistent across different screens.
- Reduces repeated manual handling of Firestore fields.
- Provides a defined structure for product, user and seller application data.
- Makes data conversion easier to maintain.

### 4.3 View

**Location:** `lib/views/`

The View layer contains the Flutter screens and widgets displayed to users. It is responsible for presenting information, collecting user input and responding to user interactions.

The views are grouped according to their application roles:

- `views/admin/` – Administrator interface.
- `views/buyer/` – Buyer interface.
- `views/seller/` – Seller interface.
- `views/auth/` – Authentication interface.
- `views/shared/` – Screens shared across different roles.

The View layer includes pages, forms, navigation elements, dialogs, lists, cards and other interface components.

### 4.4 ViewModel

**Location:** `lib/viewmodels/`

The ViewModel layer manages presentation-related logic and coordinates the interaction between the user interface and the underlying services.

The current implementation contains dedicated ViewModels for the Administrator and Authentication modules.

| ViewModel | Responsibility |
|---|---|
| `admin_dashboard_viewmodel.dart` | Loads administrator dashboard statistics. |
| `admin_analytics_viewmodel.dart` | Loads data used by the administrator analytics interface. |
| `admin_user_management_viewmodel.dart` | Manages user search, filtering, creation, updating and deletion operations. |
| `admin_product_management_viewmodel.dart` | Manages product streams, search, filters, approval/rejection and category creation. |
| `admin_seller_applications_viewmodel.dart` | Manages seller application streams, filtering, approval/rejection and related notifications. |
| `admin_complaints_viewmodel.dart` | Manages complaint streams, search, filtering and complaint resolution. |
| `admin_action_outcome.dart` | Defines `ActionOutcome`, a result structure used to represent administrator operation outcomes. |
| `login_viewmodel.dart` | Handles login input, login operations, Google login and login outcomes. |
| `register_viewmodel.dart` | Handles registration input, validation-related state and registration outcomes. |
| `forgot_password_viewmodel.dart` | Manages the email input and password reset link operation. |
| `resend_email_viewmodel.dart` | Manages verification email resend, countdown and verification checking. |

**Important implementation detail:** Not every Buyer and Seller screen currently has a separate ViewModel. Several of these screens call reusable service classes directly or use Provider where implemented. Therefore, APUMart uses an MVM-oriented project structure with dedicated ViewModels in selected modules, rather than enforcing a separate ViewModel for every single page.

### 4.5 Example of MVM Data Flow

Example: Administrator approves a seller application.

1. The administrator opens the Seller Applications screen.
2. The **View** displays seller application information and provides Approve/Reject actions.
3. The **ViewModel** (`AdminSellerApplicationsViewModel`) receives the requested action.
4. The ViewModel performs the required application operation using Firebase/Firestore.
5. The result is represented through an action outcome and the relevant data stream is updated.
6. The **View** displays the updated application status.

This separation makes it easier to maintain the interface independently from the application's presentation logic.

---

## 5. Project Structure

The following structure focuses on the main source-code components.

```text
APUMart/
│
├── android/                         # Android platform configuration
├── ios/                             # iOS platform configuration
├── assets/                          # Images, icons and other static assets
│
├── functions/
│   ├── index.js                     # Firebase Cloud Functions
│   └── package.json                 # Backend Node.js dependencies
│
├── integration_test/
│   ├── admin/
│   │   └── admin_flow_test.dart
│   ├── buyer/
│   │   └── buyer_navigation_test.dart
│   └── seller/
│       └── seller_flow_test.dart
│
├── lib/
│   ├── core/
│   │   ├── routes/
│   │   │   └── navigator_key.dart
│   │   └── themes/
│   │       ├── dark_maode.dart
│   │       ├── light_mode.dart
│   │       └── theme_mode.dart
│   │
│   ├── models/
│   │   ├── product/
│   │   │   └── product_model.dart
│   │   └── user/
│   │       ├── user_model.dart
│   │       └── user_apply_seller_model.dart
│   │
│   ├── services/
│   │   ├── authentication/
│   │   ├── database/
│   │   ├── notification/
│   │   ├── date_service.dart
│   │   ├── location.service.dart
│   │   ├── permission_service.dart
│   │   └── session_service.dart
│   │
│   ├── viewmodels/
│   │   ├── admin/
│   │   └── auth/
│   │
│   ├── views/
│   │   ├── admin/
│   │   │   └── widgets/
│   │   ├── auth/
│   │   ├── buyer/
│   │   ├── seller/
│   │   └── shared/
│   │
│   ├── widgets/
│   ├── firebase_options.dart
│   └── main.dart
│
├── firebase.json
├── pubspec.yaml
└── README.md
```

### 5.1 Folder Responsibilities

| Folder | Explanation |
|---|---|
| `android/` | Contains Android-specific configuration, application resources, Gradle settings and native entry-point configuration. |
| `ios/` | Contains iOS-specific project configuration and application resources. |
| `assets/` | Stores static resources such as logos, application icons, introductory illustrations and images. |
| `functions/` | Contains server-side Firebase Cloud Functions implemented in JavaScript. |
| `integration_test/` | Contains integration tests for the Admin, Buyer and Seller application flows. |
| `lib/core/` | Contains application-wide configuration, navigation support and theme definitions. |
| `lib/models/` | Defines structured application data objects. |
| `lib/services/` | Contains reusable authentication, database, notification, location, permission and session operations. |
| `lib/viewmodels/` | Contains presentation logic and state-related operations for selected modules. |
| `lib/views/` | Contains the application's screens and role-specific interfaces. |
| `lib/widgets/` | Contains reusable interface components such as navigation bars, toast helpers and full-screen image viewing. |

---

## 6. Application Components and Functionalities

### 6.1 Authentication Module

**View location:** `lib/views/auth/`  
**ViewModel location:** `lib/viewmodels/auth/`  
**Service location:** `lib/services/authentication/`

The Authentication module manages the user's account access and verification process.

#### Authentication Views

| File | Component and responsibility |
|---|---|
| `login_page.dart` | Login interface for entering account credentials and accessing the application. |
| `register_page.dart` | Registration interface for creating a new account. |
| `forgotpassword.dart` | Interface for requesting a password reset link. |
| `resendemail_page.dart` | Interface for resending email verification and checking verification status. |
| `loginbackground.dart` | Reusable visual background for the login interface. |
| `registerbackground.dart` | Reusable visual background for the registration interface. |

#### Authentication ViewModels

- **LoginViewModel:** Handles email and password input, standard login and Google login. It returns a `LoginOutcome` to represent the result.
- **RegisterViewModel:** Handles registration form input and account registration. It returns a `RegisterOutcome`.
- **ForgotPasswordViewModel:** Manages the reset email input and sends a password reset request. It returns a `ResetLinkOutcome`.
- **ResendEmailViewModel:** Handles verification email resending, countdown control, account deletion where required by the flow, and verification status checking.

#### Authentication Services

`AuthService` provides reusable authentication operations:

- Register a new account.
- Log in using email and password.
- Log in using Google.
- Send password reset emails.
- Resend email verification.
- Check whether the email has been verified.
- Log out.
- Delete the current user's account.

`UserChangeSetPasswordService` handles password changes and password setup operations.

---

### 6.2 Administrator Module

**View location:** `lib/views/admin/`  
**ViewModel location:** `lib/viewmodels/admin/`

The Administrator module provides administrative control over marketplace users, products, sellers and reported issues.

#### A. Administrator Dashboard

**Files:**
- `admin_page.dart`
- `admin_dashboard_page.dart`
- `admin_dashboard_viewmodel.dart`

The administrator landing interface provides access to the administrative sections and displays marketplace statistics.

`AdminDashboardViewModel` loads dashboard statistics from the underlying data source.

#### B. Administrator Analytics

**Files:**
- `admin_analytics_page.dart`
- `admin_analytics_viewmodel.dart`

The analytics component presents marketplace data in a format that helps administrators monitor platform activity and understand marketplace performance.

`AdminAnalyticsViewModel` is responsible for loading the data required by the analytics interface.

#### C. User Management

**Files:**
- `admin_user_management_page.dart`
- `admin_user_management_viewmodel.dart`

This component allows administrators to manage registered APUMart users.

Main operations:

- Retrieve and monitor user records.
- Search for users.
- Filter user records.
- Create user records through the management flow.
- Update user information.
- Delete user accounts.

The ViewModel separates user management operations from the interface and returns an `ActionOutcome` for administrative actions.

#### D. Product Management

**Files:**
- `admin_product_management_page.dart`
- `admin_product_management_viewmodel.dart`

This component allows administrators to monitor and control product listings.

Main operations:

- Retrieve product records through a Firestore stream.
- Search products.
- Filter product listings.
- Approve product submissions.
- Reject product submissions.
- Update product status.
- Create product categories.

Product approval helps ensure that submitted listings go through the administrator's review process.

#### E. Seller Application Management

**Files:**
- `admin_seller_applications_page.dart`
- `admin_seller_applications_viewmodel.dart`

This component manages applications submitted by users who want to become sellers.

Main operations:

- Retrieve seller applications.
- Search and filter applications.
- Review applicant and shop information.
- Approve applications.
- Reject applications.
- Create related notifications.

The application status is managed through the seller application workflow.

#### F. Complaint Management

**Files:**
- `admin_complaints_page.dart`
- `admin_complaints_viewmodel.dart`

This component allows administrators to monitor complaints submitted through the marketplace.

Main operations:

- Retrieve complaint records.
- Search complaints.
- Filter complaints by status or selected criteria.
- Resolve complaints.

#### G. Category and Subcategory Management

**Files:**
- `admin_category_page.dart`
- `admin_subcategory_page.dart`

These interfaces support the organization of marketplace products into categories and subcategories.

#### H. Administrator Profile and Settings

**Files:**
- `admin_profile_page.dart`
- `admin_notification_settings_page.dart`

These components provide administrator profile information and notification-related settings.

#### I. Reusable Administrator Widgets

**Location:** `lib/views/admin/widgets/`

| File / Widget | Purpose |
|---|---|
| `admin_app_bar.dart` – `AdminAppBar` | Reusable administrator top app bar. |
| `admin_design.dart` – `AdminDesign` | Centralized administrator design utilities and styling. |
| `admin_design.dart` – `AdminStatusPill` | Displays a status label in a compact visual format. |
| `admin_design.dart` – `AdminEmptyState` | Displays an appropriate interface when a list has no available records. |
| `admin_search_bar.dart` – `AdminSearchBar` | Reusable search input for administrative lists. |
| `admin_section_container.dart` – `AdminSectionContainer` | Provides a consistent container for administrative content sections. |
| `admin_sidebar.dart` – `AdminSidebar` | Provides administrator section navigation. |
| `admin_stat_card.dart` – `AdminStatCard` | Displays a statistic or key dashboard value. |

These widgets reduce repeated UI code and help maintain a consistent administrator interface.

---

### 6.3 Buyer Module

**View location:** `lib/views/buyer/`  
**Shared services:** `lib/services/database/`

The Buyer module provides the marketplace shopping experience.

#### A. Buyer Home and Product Discovery

**File:** `user_home_page.dart`

The home page provides the main product discovery interface.

Responsibilities include:

- Displaying products available in the marketplace.
- Presenting product categories.
- Supporting product discovery.
- Displaying marketplace promotional content.
- Providing access to product details and other buyer functions.

#### B. Product Details

**File:** `product_detail_page.dart`

Displays detailed product information, including:

- Product name and images.
- Product description.
- Seller information.
- Product variants.
- Price and stock information.
- Product reviews.

The page also connects to cart and review operations through the corresponding services.

#### C. Shopping Cart

**File:** `user_cart_page.dart`

Allows buyers to manage selected products before checkout.

Main operations:

- Display cart items.
- Update item quantities.
- Remove individual items.
- Clear cart items.
- Proceed to checkout.

**Service:** `CartService`

#### D. Checkout

**File:** `checkout_page.dart`

Provides the checkout interface and connects the buyer's selected cart items with the order placement process.

The order placement operation is handled by `CartService.placeOrder()`.

> The README describes the implemented cart and checkout workflow. A third-party payment gateway should not be assumed unless one is separately configured in the project.

#### E. Favourites

**File:** `user_favourite_page.dart`

Allows buyers to save products for easier access later.

**Service:** `FavoritesService`

The service provides a stream of favourite product IDs and a toggle operation to add or remove favourites.

#### F. Order Management

**File:** `user_order_page.dart`

Allows buyers to view their orders and access supported order actions.

Main operations include:

- Viewing order records.
- Monitoring order progress.
- Cancelling eligible orders.
- Requesting returns or refunds.
- Accessing related product information.

**Services:**
- `BuyerOrderService`
- `SellerOrderService`
- `CartService`
- `ReviewService`

The order-related services separate order operations from the UI implementation.

#### G. Product Reviews and Ratings

**Files:**
- `user_my_reviews_page.dart`
- `user_to_rate_page.dart`

These pages support the buyer review process.

Main responsibilities:

- Displaying previously submitted reviews.
- Displaying products awaiting ratings.
- Collecting product ratings and written feedback.
- Connecting completed order information with review submission.

**Service:** `ReviewService`

#### H. Buyer Messaging and Customer Support

**Files:**
- `user_message_page.dart`
- `user_customer_support_page.dart`

These pages provide communication-related functions, including access to messaging and customer support.

The shared chat infrastructure is explained in [Shared Components](#65-shared-components).

#### I. Buyer Profile and Settings

**Files:**
- `user_page.dart`
- `user_profile_page.dart`
- `user_profile2_page.dart`
- `user_setting_page.dart`

These interfaces support buyer account information, profile management and application settings.

#### J. Buyer Navigation

**File:** `lib/widgets/user_navigation_bar.dart`

`NavigationBarPage` provides reusable bottom navigation for the Buyer interface.

The navigation destinations cover:

- Home.
- Messages.
- Favourites.
- Shopping cart.
- Profile.

The navigation component receives the current index, badge counts and destination-selection callback from its parent.

---

### 6.4 Seller Module

**View location:** `lib/views/seller/`  
**Shared services:** `lib/services/database/`

The Seller module provides the tools needed to manage a seller account and operate a shop.

#### A. Seller Dashboard

**File:** `seller_home_page.dart`

The seller dashboard provides an overview of seller activities.

It includes dashboard-related information such as order statistics, recent orders and message-related summaries.

The seller dashboard uses `SellerOrderService` for order-related information.

#### B. Seller Application

**File:** `seller_application_page.dart`

Allows an eligible user to submit shop information for seller registration.

The seller application model is represented by `UserApplySeller`.

The application can subsequently be reviewed through the Administrator Seller Applications component.

#### C. Add Product

**Files:**
- `seller_add_product_page.dart`
- `seller_addproduct.dart`

These components provide the product creation interface.

The product creation flow supports the collection of product information such as:

- Product name and description.
- Product category and subcategory.
- Product images.
- Product variants.
- Price and stock information.

#### D. Edit Product

**File:** `seller_edit_product_page.dart`

Provides the interface for editing existing product information.

It allows sellers to maintain their product listings when details such as description, images, variants, price or stock need to be updated.

#### E. Product Display and Search

**Files:**
- `seller_display_page.dart`
- `seller_listsubcategery_product_page.dart`
- `seller_search_product_page.dart`

These components support the display, listing and searching of products within the seller interface.

#### F. Shop Management

**Files:**
- `seller_shop_page.dart`
- `seller_profile_page.dart`

These pages provide the seller's shop presentation and profile management functions.

#### G. Order Management

**File:** `seller_order_page.dart`

Allows sellers to review and process incoming orders.

The `SellerOrderService` supports order-related operations, including:

- Interpreting payment status for seller display.
- Interpreting order status for seller display.
- Confirming payment received.
- Marking an order as ready to ship.
- Marking an order as shipped.
- Reviewing return/refund requests.
- Marking refunds as completed.

#### H. Seller Messaging

**File:** `seller_message_page.dart`

Provides access to buyer-seller conversations.

It uses the shared chat infrastructure to retrieve conversations and exchange messages.

#### I. Seller Feedback and Notifications

**Files:**
- `seller_feedback_page.dart`
- `seller_local_notification.dart`

These pages support seller feedback and seller-facing notification presentation.

#### J. Seller Account and System Settings

**Files:**
- `seller_me_page.dart`
- `seller_about_page.dart`
- `seller_account_security_page.dart`
- `seller_system_setting_page.dart`

These components provide seller account information, application information, account security and system settings.

#### K. Seller Navigation

**File:** `lib/widgets/seller_navigation_bar.dart`

`SellerNavigationBarPage` provides the seller's main navigation structure.

The seller interface is organized around the following destinations:

- Home.
- Message.
- Product.
- Order.
- Me.

---

### 6.5 Shared Components

The shared components provide functionality used across multiple application modules.

#### A. Shared Views

**Location:** `lib/views/shared/`

| File | Responsibility |
|---|---|
| `address_page.dart` | Provides address-related user interface and address management. |
| `change_password_page.dart` | Provides the password change interface. |
| `chat_list_view_page.dart` | Displays a list of user conversations. |
| `chat_room_page.dart` | Displays an individual conversation and message interaction interface. |
| `chat_search_user_page.dart` | Allows users to search for another user to start a conversation. |
| `connection.dart` | Provides the connection-check entry screen used by the application. |
| `noconnection.dart` | Displays the no-connection interface when network access is unavailable. |
| `introduction_page.dart` | Provides the application's introductory/onboarding experience. |
| `notification_his_page.dart` | Displays notification history. |
| `refreshrate.dart` | Provides a refresh-rate testing interface. |

#### B. Reusable Widgets

**Location:** `lib/widgets/`

| File | Widget | Responsibility |
|---|---|---|
| `fullscreen_view.dart` | `FullScreenView` | Displays images in a full-screen viewing interface. |
| `seller_navigation_bar.dart` | `SellerNavigationBarPage` | Provides seller bottom navigation. |
| `user_navigation_bar.dart` | `NavigationBarPage` | Provides buyer bottom navigation. |
| `toast.dart` | `Toast` | Provides reusable toast-message functionality. |

#### C. Theme Management

**Location:** `lib/core/themes/`

| File | Responsibility |
|---|---|
| `light_mode.dart` | Defines the light theme configuration. |
| `dark_maode.dart` | Defines the dark theme configuration. |
| `theme_mode.dart` | Defines `ThemeProvider`, which manages the selected theme mode. |

`ThemeProvider` is registered through Provider in `main.dart`, allowing the application to access and respond to theme changes.

#### D. Navigation Support

**File:** `lib/core/routes/navigator_key.dart`

Provides a shared navigator key that can be used for navigation from components that do not directly receive a page-level `BuildContext`, such as certain notification-handling flows.

---

## 7. Models and Data Representation

APUMart uses model classes to represent structured data.

### 7.1 Product and Product Variant

`Product` represents a marketplace listing.

Its fields include:

- `id`
- `title`
- `categoryId`
- `categoryName`
- `seller`
- `sellerId`
- `price`
- `imageUrl`
- `images`
- `description`
- `isAvailable`
- `isApproved`
- `createdAt`
- `subCategoryId`
- `subCategoryName`
- `variants`
- `totalStock`

`ProductVariant` represents an individual product option, including its label, price and available stock.

The product model also provides Firestore conversion methods and a `categoryEmoji()` helper for category-based visual representation.

### 7.2 User Model

`UserModel` represents the main user account information.

It stores the user's identity, contact information, role information and account creation date.

The `roles` list supports users with multiple roles, while `activeRole` represents the currently selected role.

### 7.3 Seller Application Model

`UserApplySeller` represents the information submitted by a user applying to become a seller.

It includes applicant information, shop details, application status and submission date.

---

## 8. Services and Business Operations

**Location:** `lib/services/`

The service layer centralizes reusable operations and integrations with Firebase or device capabilities.

### 8.1 Authentication Services

**`authentication/auth_service.dart` – `AuthService`**

Handles account registration, login, Google login, email verification, password reset, logout and account deletion.

**`authentication/user_change_set_password.dart` – `UserChangeSetPasswordService`**

Handles password change and password setup operations.

### 8.2 Database Services

| Service | Main responsibilities |
|---|---|
| `database/cart_service.dart` – `CartService` | Watches cart items, adds items, updates quantities, removes items, clears the cart and places orders. |
| `database/buyer_order_service.dart` – `BuyerOrderService` | Handles buyer order actions, including order cancellation and return/refund requests. |
| `database/seller_order_service.dart` – `SellerOrderService` | Handles seller order status interpretation, payment confirmation, shipping progress and return/refund processing. |
| `database/favorites_service.dart` – `FavoritesService` | Watches saved product IDs and adds/removes products from favourites. |
| `database/review_service.dart` – `ReviewService` | Handles order collection-related review eligibility and product review submission. |
| `database/chat_service.dart` – `ChatService` | Creates chat IDs, retrieves conversations and messages, sends text/image messages, marks messages as read and recalls messages. |

### 8.3 Notification Services

**`notification/notification_service.dart` – `NotificationService`**

Provides notification infrastructure, including:

- Initializing local notifications.
- Requesting Android notification permission.
- Retrieving and saving Android FCM tokens.
- Listening for foreground notifications.
- Handling notification taps.
- Handling notification-open events.
- Removing the current device token when required.

**`notification/order_notification_service.dart` – `OrderNotificationService`**

Provides order-related notification helper functionality, including transaction notification creation.

### 8.4 Other Services

| File | Responsibility |
|---|---|
| `date_service.dart` | Provides reusable date and time formatting and date comparison helpers. |
| `location.service.dart` – `LocationService` | Handles location permission, location updates, saved location preferences, current location retrieval and location state restoration. |
| `permission_service.dart` – `PermissionService` | Provides reusable permission status checking, permission requests and settings access. |
| `session_service.dart` | Checks and handles session-related state during application startup. |

---

## 9. Firebase and Backend Integration

APUMart uses Firebase as its backend infrastructure.

### 9.1 Firebase Initialization

**Files:**
- `lib/firebase_options.dart`
- `firebase.json`
- `lib/main.dart`

Firebase is initialized before the Flutter application starts.

The generated `DefaultFirebaseOptions` provides the Firebase configuration for the supported platforms.

### 9.2 Firebase Authentication

Firebase Authentication is used for account identity and authentication operations.

It supports the authentication flows implemented through `AuthService`, including email/password authentication and Google sign-in.

### 9.3 Cloud Firestore

Cloud Firestore provides the application's cloud database.

The application uses Firestore streams and asynchronous operations to retrieve and update marketplace information.

The code references collections and paths for data such as:

- Users.
- Sellers.
- Products.
- Orders.
- Seller applications.
- Chats and messages.
- Notifications.
- User devices.

The exact document fields and collection paths are defined by the corresponding application services and backend functions.

### 9.4 Firebase Storage

Firebase Storage supports uploaded files, particularly product and chat images.

The application uses image selection and upload-related functionality to support image-based features.

### 9.5 Firebase Cloud Messaging

FCM supports remote push notifications.

The notification service retrieves device tokens and manages notification events. The backend function sends notifications to enabled Android devices associated with the recipient.

### 9.6 Firebase Cloud Functions

**File:** `functions/index.js`

The backend currently defines the following Cloud Functions:

#### `createChatNotification`

**Trigger:** Firestore document creation at:

`chats/{chatId}/messages/{messageId}`

When a new chat message is created, the function:

1. Reads the message document.
2. Retrieves the sender and receiver IDs.
3. Gets the sender's user information.
4. Uses the shop name as the sender display name when the sender has a seller role and seller information is available.
5. Creates a notification document for the receiver.
6. Stores message-related information such as chat ID, message ID and read status.

#### `sendNotificationToAndroid`

**Trigger:** Firestore document creation at:

`notification/{userId}/items/{notificationId}`

When a notification document is created, the function:

1. Reads the notification title, message and type.
2. Retrieves enabled Android device tokens for the recipient.
3. Builds an FCM notification payload.
4. Sends the notification using Firebase Cloud Messaging.

#### `deleteUser`

**Type:** Callable HTTPS Cloud Function  
**Region:** `asia-southeast1`

This function provides administrator-controlled user deletion.

It performs important checks:

- Requires an authenticated caller.
- Validates the target user UID.
- Prevents an administrator from deleting their own account.
- Checks that the caller has the administrator role.
- Deletes products belonging to the target seller.
- Deletes related seller applications.
- Recursively deletes the seller and user Firestore documents.
- Deletes the Firebase Authentication account.
- Returns a success response or an appropriate callable error.

The function is designed to prevent unauthorized users from invoking administrator-only account deletion.

---

## 10. Navigation and Application Startup

### 10.1 Application Entry Point

**File:** `lib/main.dart`

The `main()` function performs the initial application setup:

1. Initializes Flutter bindings.
2. Initializes Firebase using `DefaultFirebaseOptions`.
3. Checks session state through `checkSessionOnStartup()`.
4. Initializes Google Sign-In.
5. Initializes `NotificationService`.
6. Registers `ThemeProvider` using `ChangeNotifierProvider`.
7. Starts the APUMart application.

### 10.2 MaterialApp Configuration

`MyApp` configures the main Flutter application.

It sets:

- Application title.
- Light theme.
- Dark theme.
- Current theme mode.
- Global navigator key.
- BotToast initialization and navigation observer.
- `ConnectionCheckScreen` as the initial screen.

### 10.3 Connection Checking

The application uses `ConnectionCheckScreen` as the entry screen. This provides a connection-checking stage before users continue into the application.

---

## 11. Testing

APUMart includes integration tests under `integration_test/`.

### 11.1 Administrator Integration Test

**File:** `integration_test/admin/admin_flow_test.dart`

The test covers the administrator application flow.

The implemented test includes:

- Launching the application.
- Handling the onboarding screen when presented.
- Entering administrator login credentials.
- Submitting the login form.
- Waiting for the authenticated interface.
- Navigating to Users, Sellers, Products and Reports sections.
- Checking that the navigation interface remains available.

### 11.2 Buyer Navigation Integration Test

**File:** `integration_test/buyer/buyer_navigation_test.dart`

The test verifies that the buyer navigation component opens its destinations.

It checks navigation between:

- Home.
- Messages.
- Favourites.
- Shopping cart.
- Profile.

The test uses a lightweight widget harness to verify the navigation component independently.

### 11.3 Seller Integration Test

**File:** `integration_test/seller/seller_flow_test.dart`

The test covers the seller login and navigation flow.

It includes:

- Launching the application.
- Handling onboarding.
- Entering seller login credentials.
- Submitting the login form.
- Verifying that the seller interface loads.
- Checking the seller home page and curved navigation bar.
- Navigating to Home, Message, Product, Order and Me.

### 11.4 Running Tests

Run the test suite using:

```bash
flutter test
```

Run a specific integration test on a configured device:

```bash
flutter test integration_test/buyer/buyer_navigation_test.dart
```

```bash
flutter test integration_test/admin/admin_flow_test.dart
```

```bash
flutter test integration_test/seller/seller_flow_test.dart
```

**Testing note:** The Admin and Seller integration tests use Firebase and test account credentials. They require the appropriate Firebase configuration, device/emulator and valid test accounts. A test file describes the intended automated checks; it should not be treated as proof that every test has passed in every environment.

---

## 12. Installation and Setup

### 12.1 Prerequisites

Install the following tools before running APUMart:

- Flutter SDK compatible with the project's Dart SDK constraint.
- Dart SDK version satisfying `^3.13.5`.
- Android Studio or Visual Studio Code.
- Android emulator or a physical Android device.
- Node.js version 24 for the Firebase Functions package.
- Firebase project with the required services enabled.

Check your Flutter and Dart versions:

```bash
flutter --version
dart --version
```

### 12.2 Clone the Repository

```bash
git clone <repository-url>
cd MAE-Assignment---APUMart-main
```

Replace `<repository-url>` with the actual Git repository URL.

### 12.3 Install Flutter Dependencies

```bash
flutter pub get
```

### 12.4 Configure Firebase

Make sure the project is connected to the correct Firebase project.

The Flutter application uses:

- `lib/firebase_options.dart`
- Android Firebase configuration.
- iOS Firebase configuration, where applicable.

If the application is being connected to a different Firebase project, regenerate or replace the platform-specific Firebase configuration using the Firebase setup process.

### 12.5 Configure Firebase Functions

Navigate to the Functions directory:

```bash
cd functions
npm install
```

Return to the project root before running Flutter commands:

```bash
cd ..
```

---

## 13. Running the Application

### 13.1 Check Available Devices

```bash
flutter devices
```

### 13.2 Run APUMart

```bash
flutter run
```

### 13.3 Build an Android APK

```bash
flutter build apk --release
```

The generated APK is normally located at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### 13.4 Deploy Firebase Cloud Functions

After configuring Firebase CLI and selecting the correct Firebase project:

```bash
firebase deploy --only functions
```

Deploying functions requires appropriate Firebase project permissions and a correctly configured Firebase environment.

---

## 14. Important Configuration and Security Notes

1. **Firebase credentials:** Do not publish private service-account credentials, private keys or sensitive configuration files in a public repository.
2. **Firebase security rules:** Configure Firestore and Storage security rules to ensure users can only access and modify data they are authorized to use.
3. **Administrator authorization:** Sensitive administrator operations must be protected by backend authorization checks, not only by hiding buttons or pages in the Flutter interface.
4. **Test accounts:** Use dedicated test accounts for integration testing. Do not expose real user credentials in source code or public documentation.
5. **Cloud Functions:** Deploy and test backend functions in the intended Firebase project before relying on them in production.
6. **Payment processing:** Do not assume that a payment gateway is integrated merely because the application has a checkout interface.
7. **Platform permissions:** Location, notifications and media-related functions may require platform-specific permissions and configuration.

---

## Project Summary

APUMart is organized into three main role-based modules: Administrator, Buyer and Seller. Its Flutter front end is structured around Models, Views and selected ViewModels, supported by reusable services and shared widgets. Firebase provides the application's authentication, database, storage and notification infrastructure, while Cloud Functions handle selected backend-triggered and administrator-controlled operations.

The project demonstrates the integration of mobile application development, cloud database management, role-based marketplace workflows, reusable UI components, backend processing and integration testing in one campus marketplace application.
