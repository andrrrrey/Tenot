// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get account => 'My account';

  @override
  String get addToListing => 'Add to listing';

  @override
  String aimAtDot(int left) {
    return 'Aim the circle at the white dot · $left left';
  }

  @override
  String get allCategories => 'All categories';

  @override
  String get allCities => 'All cities';

  @override
  String get alreadyInListing => 'Already in the listing';

  @override
  String get anyMake => 'Any make';

  @override
  String get anyModel => 'Any model';

  @override
  String get appTitle => 'TENOT';

  @override
  String get avatarHint => 'Move, zoom and rotate the photo';

  @override
  String get basics => 'Basics';

  @override
  String get byEmail => 'By email';

  @override
  String get byPhone => 'By phone';

  @override
  String callPhone(String phone) {
    return 'Call $phone';
  }

  @override
  String get camera => 'Camera';

  @override
  String get cameraDenied =>
      'No camera access. Allow it in your phone settings.';

  @override
  String get cameraOpenFailed => 'Could not open the camera';

  @override
  String get cameraUnavailable => 'The camera is not available on this device';

  @override
  String get cancel => 'Cancel';

  @override
  String get car => 'Car';

  @override
  String get carMake => 'Make';

  @override
  String get carMakeFull => 'Car make';

  @override
  String get carModel => 'Model';

  @override
  String get categories => 'Categories';

  @override
  String get category => 'Category';

  @override
  String get categoryRequired => 'Category *';

  @override
  String get changeNumber => 'Change number';

  @override
  String get changesSaved => 'Changes saved';

  @override
  String get chatsEmpty =>
      'No conversations yet.\nMessage a seller from a listing page.';

  @override
  String get check360 => 'Check the 360°';

  @override
  String get chooseAnother => 'Choose another';

  @override
  String get chooseCategory => 'Choose a category';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get chooseMake => 'Choose a make';

  @override
  String get chooseModel => 'Choose a model';

  @override
  String get chooseValue => 'Choose a value';

  @override
  String get city => 'City';

  @override
  String get close => 'Close';

  @override
  String continueProgress(int done, int total) {
    return 'Continue ($done/$total)';
  }

  @override
  String get cover => 'Cover';

  @override
  String get delete => 'Delete';

  @override
  String get deleteInterior => 'Delete the interior panorama';

  @override
  String get deleteInteriorQ => 'Delete the interior panorama?';

  @override
  String get deleteListingQ => 'Delete the listing?';

  @override
  String deleteListingText(String title) {
    return '“$title” will be deleted permanently.';
  }

  @override
  String get deleteSpin => 'Delete the 360° view';

  @override
  String get deleteSpinQ => 'Delete the 360° view?';

  @override
  String get description => 'Description';

  @override
  String get descriptionHint => 'Condition, accessories, features';

  @override
  String get descriptionRequired => 'Description *';

  @override
  String didYouMean(String q) {
    return 'Did you mean: “$q”';
  }

  @override
  String get done => 'Done';

  @override
  String get dontTilt => 'Do not tilt the phone sideways';

  @override
  String get draft => 'Draft';

  @override
  String get draftNote => 'This is a draft — buyers cannot see it yet';

  @override
  String get draftSaved => 'Draft saved';

  @override
  String get edit => 'Edit';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get editing => 'Editing';

  @override
  String get emptyHere => 'Nothing here yet';

  @override
  String get emptyHereText => 'Tap “+” below to post a listing';

  @override
  String get enterEmail => 'Enter your email';

  @override
  String get enterFullPhone => 'Enter the full number: +7 and 10 digits';

  @override
  String get enterPhone => 'Enter your phone number';

  @override
  String get enterSmsCode => 'Enter the SMS code';

  @override
  String get errNoConnection => 'No connection to the server';

  @override
  String errRequest(int status) {
    return 'Request error ($status)';
  }

  @override
  String errServer(int status) {
    return 'Server error ($status)';
  }

  @override
  String get errServerNotResponding => 'The server is not responding';

  @override
  String get errTooManyRequests =>
      'Too many requests, please try again a bit later';

  @override
  String get favoritesEmptyText => 'Tap the heart on a listing to save it here';

  @override
  String get favoritesEmptyTitle => 'No favorites yet';

  @override
  String fillField(String field) {
    return 'Fill in “$field”';
  }

  @override
  String get fillRequired =>
      'Fill in the category, title (3+ characters), description (10+ characters) and price';

  @override
  String get fillSomething =>
      'Fill in at least the title, description or price';

  @override
  String get filters => 'Filters';

  @override
  String get fingerControl => 'Touch control';

  @override
  String get finishEditing => 'Complete';

  @override
  String foundCount(int count) {
    return 'Found: $count';
  }

  @override
  String get framesLabel => 'Frames:';

  @override
  String get freshListings => 'Fresh listings';

  @override
  String get from => 'from';

  @override
  String get gallery => 'Gallery';

  @override
  String get getCode => 'Get code';

  @override
  String getCodeIn(int seconds) {
    return 'Get code ($seconds s)';
  }

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get hero360Benefit1 =>
      'Sell faster — the car is visible from every side';

  @override
  String get hero360Benefit2 =>
      'Shooting takes a couple of minutes right in the app';

  @override
  String get hero360Title1 => 'Listings with ';

  @override
  String get hero360Title2 => '\nsell faster';

  @override
  String get heroBadge => 'listings, nothing extra';

  @override
  String get heroCameraLabel => 'A camera circles the car — 360° panorama';

  @override
  String get heroText =>
      'Post a listing in a minute or find what you need — no clutter, no extra steps.';

  @override
  String get heroTitle1 => 'Find or sell\n';

  @override
  String get heroTitle2 => 'fast';

  @override
  String get heroTitle3 => ' and easy';

  @override
  String get holdStill => 'Hold still for a second';

  @override
  String get holdVertical => 'Hold the phone upright';

  @override
  String get imageOpenFailed =>
      'Could not open this image.\nChoose another photo.';

  @override
  String get inactive => 'Inactive';

  @override
  String get interior360 => 'Interior 360°';

  @override
  String get interiorDeleted => 'Interior panorama deleted';

  @override
  String get interiorFull => 'Full · 28';

  @override
  String get interiorFullHint =>
      'Three loops: horizon, up and down — the ceiling and floor are visible. 2–3 minutes.';

  @override
  String get interiorHint =>
      'Sit in the middle of the cabin (e.g. between the front seats) and stay put. Turn only the phone, holding it upright, and aim the circle in the center of the screen at the white dots — shots are taken automatically. Start facing forward.';

  @override
  String get interiorQuick => 'Quick · 12';

  @override
  String get interiorQuickHint =>
      'One loop around the horizon, about a minute. The ceiling and floor will be dark.';

  @override
  String get interiorReadyText => 'It is already visible in the listing.';

  @override
  String get interiorReadyTitle => 'The interior panorama is ready';

  @override
  String interiorReviewHint(int total) {
    return 'Captured: $total. Check that the shots are sharp and have no fingers in them.';
  }

  @override
  String interiorShotsPending(int count) {
    return 'Shots: $count — stitched after saving';
  }

  @override
  String get interiorStitchFailed =>
      'Could not stitch the panorama — please reshoot the interior';

  @override
  String get interiorStitching =>
      'The interior panorama is being stitched — usually 1–3 minutes';

  @override
  String get languageLabel => 'Interface language';

  @override
  String get legalAccountType => 'Who posts the listings';

  @override
  String get legalErrBankAccount =>
      'Invalid settlement account (20 digits; check the BIK too)';

  @override
  String get legalErrBankName => 'Enter the bank';

  @override
  String get legalErrBik => 'Invalid BIK: 9 digits starting with 04';

  @override
  String get legalErrCorrAccount =>
      'Invalid correspondent account (20 digits starting with 301; check the BIK too)';

  @override
  String get legalErrEmail => 'Invalid email';

  @override
  String get legalErrInn =>
      'Invalid INN: 10 digits for a company, 12 for a sole proprietor';

  @override
  String get legalErrKpp => 'Invalid KPP: 9 characters';

  @override
  String get legalErrLegalAddress => 'Enter the legal address';

  @override
  String get legalErrName => 'Enter the name';

  @override
  String get legalErrOgrn =>
      'Invalid OGRN: 13 digits for a company, 15 (OGRNIP) for a sole proprietor';

  @override
  String get legalFieldBankAccount => 'Settlement account';

  @override
  String get legalFieldBankName => 'Bank';

  @override
  String get legalFieldBik => 'BIK (bank code)';

  @override
  String get legalFieldCorrAccount => 'Correspondent account';

  @override
  String get legalFieldEmail => 'Email for invoices';

  @override
  String get legalFieldInn => 'INN (tax ID)';

  @override
  String get legalFieldKpp => 'KPP';

  @override
  String get legalFieldLegalAddress => 'Legal address';

  @override
  String get legalFieldName => 'Company name';

  @override
  String get legalFieldNameIp => 'Full name of the proprietor';

  @override
  String get legalFieldOgrn => 'OGRN';

  @override
  String get legalFieldOgrnIp => 'OGRNIP';

  @override
  String get legalFixErrors => 'Please check the highlighted fields';

  @override
  String get legalInvoiceHint =>
      'The details are visible only to you and are used for invoices. Buyers only see the account type and name.';

  @override
  String get legalMenu => 'Company / sole proprietor details';

  @override
  String get legalPersonHint =>
      'Selling as a company or sole proprietor? Choose the type and fill in your details — they are needed for invoices.';

  @override
  String get legalSave => 'Save details';

  @override
  String get legalSaved => 'Details saved';

  @override
  String get legalSwitchedToPerson => 'The account is now an individual one';

  @override
  String get legalTitle => 'Account type and company details';

  @override
  String get legalToPerson => 'Switch to individual';

  @override
  String get legalToPersonConfirm =>
      'Delete the details and switch to individual?';

  @override
  String get legalToPersonHint => 'The company details will be deleted.';

  @override
  String get legalTypeCompany => 'Company';

  @override
  String get legalTypeEntrepreneur => 'Sole prop.';

  @override
  String get legalTypePerson => 'Individual';

  @override
  String get linkOpenFailed => 'Could not open the link';

  @override
  String listingNumber(int id) {
    return 'Listing #$id';
  }

  @override
  String get listingPublished => 'Listing published';

  @override
  String get load360Failed => 'Failed to load 360°';

  @override
  String get loadFailed => 'Failed to load';

  @override
  String get loading360 => 'Loading 360°…';

  @override
  String loading360Progress(int loaded, int total) {
    return 'Loading 360°… $loaded / $total';
  }

  @override
  String get login => 'Log in';

  @override
  String get loginHint => 'Log in to post listings';

  @override
  String get logout => 'Log out';

  @override
  String get max10Files => 'You can add up to 10 files';

  @override
  String get min6chars => 'At least 6 characters';

  @override
  String get modeTurntable => 'Turntable';

  @override
  String get modeWalkAround => 'Walk around';

  @override
  String get monthsGenitive =>
      'January|February|March|April|May|June|July|August|September|October|November|December';

  @override
  String get monthsShort => 'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec';

  @override
  String get moveWithPhone => 'Move with phone';

  @override
  String get myListings => 'My listings';

  @override
  String get name => 'Name';

  @override
  String get nameHint => 'How should we call you';

  @override
  String get navAdd => 'Add';

  @override
  String get navChats => 'Chats';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navHome => 'Home';

  @override
  String get navLogin => 'Log in';

  @override
  String get navProfile => 'Profile';

  @override
  String get newListing => 'New listing';

  @override
  String get no => 'No';

  @override
  String get noAccount => 'No account? Sign up';

  @override
  String get noListingsYet => 'No listings yet';

  @override
  String get noMessages => 'No messages yet. Say hello first!';

  @override
  String get noMicAccess => 'No microphone access';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get panoramaLoadFailed => 'Failed to load the panorama';

  @override
  String get password => 'Password';

  @override
  String get passwordsMismatch => 'Passwords do not match';

  @override
  String get pause => 'Pause';

  @override
  String get phone => 'Phone';

  @override
  String get phoneAuthHint =>
      'An account is created automatically on first login';

  @override
  String get photoProcessFailed => 'Could not process the photo';

  @override
  String get photos => 'Photos';

  @override
  String get photosHint => 'Up to 10 photos. The first one becomes the cover.';

  @override
  String priceFrom(String value) {
    return 'from $value';
  }

  @override
  String get priceRequired => 'Price, ₽ *';

  @override
  String get priceRub => 'Price, ₽';

  @override
  String priceTo(String value) {
    return 'to $value';
  }

  @override
  String get profile => 'Profile';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get publish => 'Publish';

  @override
  String get publishFailed => 'Could not publish';

  @override
  String get publishing => 'Publishing…';

  @override
  String get recordStartFailed => 'Could not start recording';

  @override
  String recording(String time) {
    return 'Recording $time';
  }

  @override
  String get region => 'Region';

  @override
  String get registerHint => 'Create an account to post listings';

  @override
  String get registration => 'Sign up';

  @override
  String get remove => 'Remove';

  @override
  String get repeatPassword => 'Repeat password';

  @override
  String get republish => 'Publish again';

  @override
  String resendIn(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get reset => 'Reset';

  @override
  String get reshoot => 'Reshoot';

  @override
  String get reshootInterior => 'Reshoot the interior 360°';

  @override
  String get reshootLast => 'Reshoot last';

  @override
  String get reshootSpin => 'Reshoot the 360° view';

  @override
  String get retry => 'Retry';

  @override
  String get rotate => 'Rotate';

  @override
  String get save => 'Save';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get saveDraft => 'Save draft';

  @override
  String get saving => 'Saving…';

  @override
  String get savingListing => 'Saving the listing...';

  @override
  String get searchHint => 'Search...';

  @override
  String get seller => 'Seller';

  @override
  String get send => 'Send';

  @override
  String get sendAgain => 'Send again';

  @override
  String get sendError => 'Failed to send';

  @override
  String get sendToStitch => 'Send for stitching';

  @override
  String get sendingToStitch => 'Sending for stitching…';

  @override
  String get settings => 'Settings';

  @override
  String get shoot360 => '360° shooting';

  @override
  String get shootInterior => 'Shoot the interior 360°';

  @override
  String get shootSpin => 'Shoot a 360° view';

  @override
  String get shooting => 'Shooting…';

  @override
  String get showListings => 'Show listings';

  @override
  String get showPhone => 'Show phone';

  @override
  String get signUp => 'Sign up';

  @override
  String get slower => 'Slower';

  @override
  String get smsCode => 'SMS code';

  @override
  String get specs => 'Specifications';

  @override
  String get spin360 => '360° view';

  @override
  String get spinAdded => '360° view added';

  @override
  String get spinDeleted => '360° view deleted';

  @override
  String spinFramesPending(int count) {
    return 'Frames captured: $count — uploaded on save';
  }

  @override
  String get spinHintCar =>
      'Walk around the car with the camera and shoot the interior — buyers will be able to see it from every side.';

  @override
  String get spinHintGood => 'Great, keep going';

  @override
  String get spinHintItem =>
      'Circle the item with the camera — buyers will be able to spin it and see it from every side.';

  @override
  String get spinHintRotate => 'Slowly rotate the object';

  @override
  String get spinHintStart =>
      'Slowly walk around the object, keeping it centered';

  @override
  String spinReviewHint(int total) {
    return 'Frames captured: $total. Swipe across the image to check the rotation. If the object jumps or leaves the frame, better reshoot.';
  }

  @override
  String get startOver => 'Start over';

  @override
  String get startShooting => 'Start shooting';

  @override
  String get stitchFailed => 'Could not stitch the panorama';

  @override
  String get stitchFailedTitle => 'Stitching failed';

  @override
  String get stitchingText =>
      'Usually 1–3 minutes. You can close this screen — the panorama will appear in the listing automatically.';

  @override
  String get stitchingTitle => 'Stitching the panorama';

  @override
  String get swipeToRotate => '⟵ Swipe to rotate ⟶';

  @override
  String get tabActive => 'Active';

  @override
  String get tabArchived => 'Inactive';

  @override
  String get tabDrafts => 'Drafts';

  @override
  String get titleHint => 'For example, iPhone 13 128 GB';

  @override
  String get titleRequired => 'Title *';

  @override
  String get to => 'to';

  @override
  String get toListing => 'Go to listing';

  @override
  String get today => 'Today';

  @override
  String get tourAddPlan => 'Add plan';

  @override
  String get tourAddRoom => 'Add room';

  @override
  String get tourAfterSave =>
      'Real estate: add a floor plan and 360° room panoramas after saving — via “Floor plan & 360° rooms” on the listing page.';

  @override
  String get tourDeletePlan => 'Delete plan';

  @override
  String get tourDeletePlanQ =>
      'Delete the plan? Rooms stay, but their points on this plan are removed.';

  @override
  String get tourEdit => 'Floor plan & 360° rooms';

  @override
  String get tourEditIntro =>
      'Upload a floor plan and room panoramas: a ready 2:1 spherical panorama (360° camera, Photo Sphere) or shoot the room right here. Then place the rooms on the plan.';

  @override
  String get tourHint => 'Tap a point on the plan to look around the room';

  @override
  String get tourNext => 'Next';

  @override
  String get tourNoRooms => 'No rooms yet';

  @override
  String get tourOnPlan => 'on plan';

  @override
  String tourPlanN(int n) {
    return 'Plan $n';
  }

  @override
  String get tourPlanTitle => 'Plan name';

  @override
  String get tourPrev => 'Previous';

  @override
  String get tourRoomCaptureHint =>
      'Stand in the middle of the room and do not move. Turn only the phone, holding it upright, and aim the circle in the center at the white dots — shots are taken automatically.';

  @override
  String tourRoomDeleteQ(String name) {
    return 'Delete room “$name”?';
  }

  @override
  String get tourRoomEmpty => 'No panorama';

  @override
  String get tourRoomFailed => 'Stitching failed';

  @override
  String get tourRoomName => 'Room name';

  @override
  String get tourRoomPanorama => 'Room panorama';

  @override
  String get tourRoomPlace => 'Place on plan';

  @override
  String tourRoomPlacing(String name) {
    return 'Tap the plan where “$name” is';
  }

  @override
  String get tourRoomProcessing => 'Stitching…';

  @override
  String get tourRoomReady => 'Ready';

  @override
  String get tourRoomReadyTitle => 'Room panorama is ready';

  @override
  String get tourRoomRename => 'Rename';

  @override
  String get tourRoomShoot => 'Shoot';

  @override
  String get tourRoomUnplace => 'Remove from plan';

  @override
  String get tourRoomUpload => 'Upload panorama';

  @override
  String get tourTitle => 'Floor plan & 360° rooms';

  @override
  String get translateError => 'Translation failed. Please try again later.';

  @override
  String get translateLoading => 'Translating…';

  @override
  String get translateMachineNote => 'Machine translation';

  @override
  String get translateShowOriginal => 'Show original';

  @override
  String get translateToEnglish => 'Translate to English';

  @override
  String get translateToRussian => 'Translate to Russian';

  @override
  String get tryChangeQuery => 'Try changing your query or filters';

  @override
  String get turntableHint =>
      'Fix the phone in place. Put the item on a table and slowly rotate it — a frame is taken every 1.5 seconds. A turntable works best.';

  @override
  String get unpublish => 'Unpublish';

  @override
  String get unpublished => 'Unpublished';

  @override
  String get uploadingInterior => 'Uploading the interior 360°...';

  @override
  String uploadingInteriorProgress(int n, int total) {
    return 'Uploading the interior 360°: $n of $total...';
  }

  @override
  String uploadingPhoto(int n, int total) {
    return 'Uploading photo $n of $total...';
  }

  @override
  String uploadingProgress(int sent, int total) {
    return 'Uploading $sent of $total…';
  }

  @override
  String get uploadingSpin => 'Uploading the 360° view...';

  @override
  String uploadingSpinProgress(int n, int total) {
    return 'Uploading the 360° view: $n of $total...';
  }

  @override
  String get user => 'User';

  @override
  String get video => 'Video';

  @override
  String get view360 => 'View 360°';

  @override
  String get view360Interior => 'Explore the interior 360°';

  @override
  String get viewAllListings => 'View all listings';

  @override
  String get voiceMessage => 'Voice message';

  @override
  String get voicePlayFailed => 'Could not play the voice message';

  @override
  String get voiceSendError => 'Failed to send the voice message';

  @override
  String get walkAroundHint =>
      'Stand 2–3 m from the car. Hold the phone horizontally at chest level and slowly walk around it, keeping it centered. Frames are captured automatically.';

  @override
  String withInteriorStitching(String msg) {
    return '$msg. The interior panorama is being stitched — usually 1–3 minutes';
  }

  @override
  String get writeMessage => 'Write a message...';

  @override
  String get writeToChat => 'Message in chat';

  @override
  String get wrongEmailOrPassword => 'Wrong email or password';

  @override
  String get yearFrom => 'from';

  @override
  String get yearHint => 'For example, 2015';

  @override
  String get yearOfManufacture => 'Year';

  @override
  String yearShort(int year) {
    return '$year';
  }

  @override
  String get yearTo => 'to';

  @override
  String get yearsToPresent => 'present';

  @override
  String get yes => 'Yes';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get youPrefix => 'You: ';

  @override
  String get yourListing => 'This is your listing';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get accountBlocked =>
      'Your account has been blocked by the administration.';

  @override
  String accountBlockedReason(String reason) {
    return 'Your account has been blocked by the administration. Reason: $reason';
  }

  @override
  String get verifiedSeller => 'Verified seller';

  @override
  String get captchaTitle => 'Confirm you are not a robot';

  @override
  String get captchaText =>
      'Too many listings have been opened from your address. Please pass the check to continue.';

  @override
  String get captchaFakeButton => 'I\'m not a robot';

  @override
  String get captchaFailed => 'Check failed, please try again';

  @override
  String get captchaLoadError =>
      'Could not load the captcha. Check your connection and try again.';

  @override
  String get carGuideTitle => 'How to shoot the interior';

  @override
  String get carGuideIntro =>
      'Shoot from a single point: open the driver\'s door, reach into the cabin and hold the phone above the centre of the front row — between the seats, at headrest height. Don\'t move the phone, only turn it, keeping it upright.';

  @override
  String get carGuideStart =>
      'Point the phone straight ahead at the centre of the windshield and tap “Start”. Then aim the circle at the white dot — photos are taken automatically, step by step:';

  @override
  String get carStepDriverSeat => 'Driver\'s seat';

  @override
  String get carStepDriverSeatHint =>
      'Turn the phone to the driver\'s seat and tilt it down';

  @override
  String get carStepDashboard => 'Dashboard';

  @override
  String get carStepDashboardHint =>
      'Aim at the instruments and steering wheel';

  @override
  String get carStepGearbox => 'Gearbox';

  @override
  String get carStepGearboxHint =>
      'Lower the phone to the gear selector between the seats';

  @override
  String get carStepWindshield => 'Windshield';

  @override
  String get carStepWindshieldHint => 'Raise the phone to the windshield';

  @override
  String get carStepRoof => 'Roof';

  @override
  String get carStepRoofHint => 'Smoothly move the phone up to the ceiling';

  @override
  String get carStepAround => 'Interior 360°';

  @override
  String get carStepAroundHint =>
      'Slowly turn the phone all the way around: doors, rear seats, ceiling and floor';

  @override
  String carStepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get wheelLeft => 'Left-hand drive';

  @override
  String get wheelRight => 'Right-hand drive';

  @override
  String get carGuideHelp => 'How to shoot';

  @override
  String get panoramaTour => 'Tour';

  @override
  String get panoramaTourStop => 'Stop';

  @override
  String get cat360Title => '360° listings';

  @override
  String get cat360Subtitle => 'Goods, cars and real estate with a 360° spin, interior panorama or virtual tour';

  @override
  String get cat360Kind => 'View type';

  @override
  String get cat360KindAll => 'Any';

  @override
  String get cat360KindSpin => '360° spin';

  @override
  String get cat360KindInterior => 'Interior panorama';

  @override
  String get cat360KindTour => 'Virtual tour';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortRelevance => 'Relevance';

  @override
  String get sortCheap => 'Cheapest first';

  @override
  String get sortExpensive => 'Most expensive first';

  @override
  String get sortNew => 'Newest';
}
