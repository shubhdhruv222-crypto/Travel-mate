# Browser navigation

Bottom-navigation tabs update `/home?tab=...`; the home shell retains its IndexedStack and visited-tab state when browser history changes the selected tab.

Full screens use GoRouter routes beneath `/home`: destination details, discovery, wishlist, visited places, bookings, trip lists, trip overview and the itinerary editor. Catalogue-backed routes restore their content by ID from existing providers, including after Forward or refresh. Search/category filters and editor place/package templates are encoded in the URL.

Startup replaces the temporary splash history entry and carries a protected destination URL through session restoration. Authentication and booking/repository operations are unchanged.

`test/browser_history_test.dart` exercises tab URLs, platform route-information events, state retention, detail pushes/pops and restoring a destination from its URL.
