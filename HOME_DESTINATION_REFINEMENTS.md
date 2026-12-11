# Home and destination refinements

1. Sourced six photos for each of the 14 catalogue destinations. Bali includes Kelingking, Uluwatu, Tanah Lot, a water temple and rice terraces. Goa uses actual Goa coast, countryside and beach photos. See DESTINATION_PHOTOS.md for source pages and licenses.
2. Added a curated media registry in lib/features/travel/data/destination_photos.dart. The existing Firestore mapper matches destination name and country and applies the selected cover/gallery. Unknown places retain their own Firestore images. Only media fields change; IDs, prices, metadata, user records and booking functions remain intact. The seed catalogue is updated too. No live Firestore write or migration is required for existing listings to display the new photos.
3. The existing DestinationGallery advances every five seconds through the six photos. Manual swipe and previous/next controls remain available; reduced-motion and app lifecycle behavior remain respected.
4. Restored the compact FloatingActionButton.extended for Plan a trip, with its existing editor route and safe padding.
5. Extracted ProfilePhoto so Home and Profile observe the same profilePhotoProvider(uid). Selecting/removing a profile photo invalidates that shared provider and updates both views. Photos remain account-scoped and stored on the device.
6. Moved search into HomeHeader. Wide layouts show heading, search, avatar in that order; narrow layouts put search beside the avatar directly below the heading. Search submission and the profile navigation action retain their existing behavior.

Validation: all 84 photo endpoints returned image content (see tool/destination_photo_validation.json). Widget checks cover six distinct photos, unchanged custom-destination photos, avatar refresh in both sizes, responsive search placement/search action and the compact trip button. Native device and live Firebase verification are still separate.
