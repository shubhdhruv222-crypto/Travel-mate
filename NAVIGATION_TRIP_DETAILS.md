# Navigation and Trip Details — first implementation step

1. MainNavigationScreen now uses BottomNavigationBar on every width. Its existing navigationIndexProvider and lazy IndexedStack preserve tab state and existing navigation actions.
2. DestinationGallery is a reusable PageView carousel with a five-second interval, swipe, previous/next, accessible photo labels, and existing cached TravelImage loading/error fallbacks. Auto-scroll stops in the background, on covered routes, during touch, and when reduced motion is enabled.
3. DestinationDetailsScreen uses the gallery while preserving favorites, visit tracking, sharing, and Add to trip.
4. TripOverviewScreen adds a rounded gallery above the trip summary, drawing photos from destinations linked to itinerary stops or an exact destination match, plus the linked package photo. Trip loading, editing, budget calculation, and activity search retain their existing logic.

Optional Firestore field on existing destinations:

```text
imageUrls: [<destination photo URL>, <another destination photo URL>]
```

The existing imageUrl remains the cover photo and is included first. Blank and duplicate gallery URLs are removed. No migration is required. A record with one photo displays that photo without slideshow controls. No unrelated or fabricated destination images are introduced. To display multiple photos, populate imageUrls with photos of that destination. No Firestore writes or rules changes are made by this update.

Booking, Profile, and Plan a Trip button changes are implemented in the next step; see BOOKING_PROFILE_PLANNER.md.
