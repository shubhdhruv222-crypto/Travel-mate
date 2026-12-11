/// Browser-sourced media only; destination metadata stays in Firestore.
class DestinationPhoto {
  const DestinationPhoto({
    required this.title,
    required this.url,
    required this.source,
    required this.credit,
    required this.license,
  });
  final String title, url, source, credit, license;
}

List<DestinationPhoto> photosForDestination(String name, String country) =>
    destinationPhotos['${name.trim().toLowerCase()}|${country.trim().toLowerCase()}'] ??
    const [];

String? photoForPackage(String destination) {
  final key = switch (destination.trim().toLowerCase()) {
    'santorini, greece' => 'santorini|greece',
    'bali, indonesia' => 'bali|indonesia',
    'kyoto & tokyo, japan' => 'kyoto|japan',
    'maldives' => 'maldives|maldives',
    'patagonia, argentina' => 'patagonia|argentina',
    'manali & kasol, india' => 'manali|india',
    'goa, india' => 'goa|india',
    'udaipur, india' => 'udaipur|india',
    _ => null,
  };
  return key == null ? null : destinationPhotos[key]?.first.url;
}

const destinationPhotos = <String, List<DestinationPhoto>>{
  "santorini|greece": [
    DestinationPhoto(
      title: "Landscape Scenery of Santorini",
      url:
          "https://images.pexels.com/photos/13900613/pexels-photo-13900613.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/landscape-scenery-of-santorini-13900613/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Beautiful Thira on the Greek Island Santorini",
      url:
          "https://images.pexels.com/photos/16771738/pexels-photo-16771738.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/beautiful-thira-on-the-greek-island-santorini-16771738/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Caldera Seen from Santorini",
      url:
          "https://images.pexels.com/photos/17919743/pexels-photo-17919743.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/caldera-seen-from-santorini-17919743/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Picturesque Santorini Architecture and Hotel Scene",
      url:
          "https://images.pexels.com/photos/30445888/pexels-photo-30445888.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/picturesque-santorini-architecture-and-hotel-scene-30445888/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Blue Sky over White Houses in Santorini, Greece",
      url:
          "https://images.pexels.com/photos/23928841/pexels-photo-23928841.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/blue-sky-over-white-houses-in-santorini-greece-23928841/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Terraces on Santorini, Greece",
      url:
          "https://images.pexels.com/photos/10347534/pexels-photo-10347534.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/terraces-on-santorini-greece-10347534/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "kyoto|japan": [
    DestinationPhoto(
      title: "Bridge on River in Village",
      url:
          "https://images.pexels.com/photos/19031632/pexels-photo-19031632.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/bridge-on-river-in-village-19031632/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Kiyomizu-dera Temple Overlooking Kyoto Cityscape",
      url:
          "https://images.pexels.com/photos/36717836/pexels-photo-36717836.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/kiyomizu-dera-temple-overlooking-kyoto-cityscape-36717836/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Kyoto Temple Pathway with Traveler",
      url:
          "https://images.pexels.com/photos/31302178/pexels-photo-31302178.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-kyoto-temple-pathway-with-traveler-31302178/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Kyoto Cityscape at Sunset with Mountains",
      url:
          "https://images.pexels.com/photos/31223319/pexels-photo-31223319.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/kyoto-cityscape-at-sunset-with-mountains-31223319/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Pathway through Traditional Kyoto Garden",
      url:
          "https://images.pexels.com/photos/31604486/pexels-photo-31604486.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-pathway-through-traditional-kyoto-garden-31604486/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Bamboo Forest Pathway in Kyoto, Japan",
      url:
          "https://images.pexels.com/photos/31721500/pexels-photo-31721500.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-bamboo-forest-pathway-in-kyoto-japan-31721500/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "amalfi coast|italy": [
    DestinationPhoto(
      title: "amalfi coast, Italy aerial view",
      url:
          "https://images.pexels.com/photos/27565287/pexels-photo-27565287.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/amalfi-coast-italy-aerial-view-27565287/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Landscape of Amalfi Coastline",
      url:
          "https://images.pexels.com/photos/35493327/pexels-photo-35493327.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-landscape-of-amalfi-coastline-35493327/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Amalfi Coast View with Cliffside Houses",
      url:
          "https://images.pexels.com/photos/33732740/pexels-photo-33732740.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-amalfi-coast-view-with-cliffside-houses-33732740/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Amalfi Coast in Summer",
      url:
          "https://images.pexels.com/photos/18030909/pexels-photo-18030909.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/amalfi-coast-in-summer-18030909/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of a Amalfi Coast and Mountains",
      url:
          "https://images.pexels.com/photos/17807444/pexels-photo-17807444.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-a-amalfi-coast-and-mountains-17807444/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of Amalfi Coast from Garden Terrace",
      url:
          "https://images.pexels.com/photos/35438898/pexels-photo-35438898.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-amalfi-coast-from-garden-terrace-35438898/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "goa|india": [
    DestinationPhoto(
      title: "Palm Trees by Sandy Beach on Ocean Shore",
      url:
          "https://images.pexels.com/photos/28368718/pexels-photo-28368718.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/goa-28368718/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Bridge on River in Forest in Countryside",
      url:
          "https://images.pexels.com/photos/19115417/pexels-photo-19115417.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/bridge-on-river-in-forest-in-countryside-19115417/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Peaceful sunset in Goa 01",
      url:
          "https://images.pexels.com/photos/27869485/pexels-photo-27869485.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/peaceful-sunset-in-goa-01-27869485/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Rocky Seafront in Goa, India",
      url:
          "https://images.pexels.com/photos/34178870/pexels-photo-34178870.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-rocky-seafront-in-goa-india-34178870/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Coastal View with Palm Trees in Goa",
      url:
          "https://images.pexels.com/photos/34326146/pexels-photo-34326146.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-coastal-view-with-palm-trees-in-goa-34326146/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Coastal View of Mandrem Beach, India",
      url:
          "https://images.pexels.com/photos/28368721/pexels-photo-28368721.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-coastal-view-of-mandrem-beach-india-28368721/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "maldives|maldives": [
    DestinationPhoto(
      title: "Landscape Photography of Beach Resort",
      url:
          "https://images.pexels.com/photos/1320686/pexels-photo-1320686.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/landscape-photography-of-beach-resort-1320686/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Landscape Photo of Seashore Under Blue Sky",
      url:
          "https://images.pexels.com/photos/1266833/pexels-photo-1266833.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/landscape-photo-of-seashore-under-blue-sky-1266833/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Landscape Photography of Trees on Shoreline",
      url:
          "https://images.pexels.com/photos/457882/pexels-photo-457882.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/landscape-photography-of-trees-on-shoreline-457882/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "People on Beach Near Island",
      url:
          "https://images.pexels.com/photos/6266323/pexels-photo-6266323.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/people-on-beach-near-island-6266323/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Maldives Beach with Palm Trees and Ocean View",
      url:
          "https://images.pexels.com/photos/35133706/pexels-photo-35133706.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-maldives-beach-with-palm-trees-and-ocean-view-35133706/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Tropical Beach in the Maldives",
      url:
          "https://images.pexels.com/photos/29289155/pexels-photo-29289155.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-tropical-beach-in-the-maldives-29289155/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "patagonia|argentina": [
    DestinationPhoto(
      title: "Rock Formations of Laguna de los Tres",
      url:
          "https://images.pexels.com/photos/21633123/pexels-photo-21633123.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/rock-formations-of-laguna-de-los-tres-21633123/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Fitz Roy Peak",
      url:
          "https://images.pexels.com/photos/21524817/pexels-photo-21524817.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/fitz-roy-peak-21524817/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Road Leading to Mountains",
      url:
          "https://images.pexels.com/photos/13203424/pexels-photo-13203424.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/road-leading-to-mountains-13203424/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Snowy Mountain Landscape in Patagonia, Argentina",
      url:
          "https://images.pexels.com/photos/33447741/pexels-photo-33447741.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/snowy-mountain-landscape-in-patagonia-argentina-33447741/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Majestic Fitz Roy and Laguna Sucia in Patagonia",
      url:
          "https://images.pexels.com/photos/33213836/pexels-photo-33213836.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-fitz-roy-and-laguna-sucia-in-patagonia-33213836/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Majestic Patagonian Landscape with Mountains",
      url:
          "https://images.pexels.com/photos/33714483/pexels-photo-33714483.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-patagonian-landscape-with-mountains-33714483/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "manali|india": [
    DestinationPhoto(
      title: "Serene Himalayan Landscape in Manali, India",
      url:
          "https://images.pexels.com/photos/36721857/pexels-photo-36721857.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-himalayan-landscape-in-manali-india-36721857/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Winter Landscape in Manali, India",
      url:
          "https://images.pexels.com/photos/36721862/pexels-photo-36721862.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-winter-landscape-in-manali-india-36721862/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Landscape of Manali's Mountainous Terrain",
      url:
          "https://images.pexels.com/photos/36721859/pexels-photo-36721859.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-landscape-of-manali-s-mountainous-terrain-36721859/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Forest in Mountains",
      url:
          "https://images.pexels.com/photos/15934092/pexels-photo-15934092.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/forest-in-mountains-15934092/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Landscape View in Manali, Himachal Pradesh",
      url:
          "https://images.pexels.com/photos/29136342/pexels-photo-29136342.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-landscape-view-in-manali-himachal-pradesh-29136342/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of Manali Village in the Himalayas",
      url:
          "https://images.pexels.com/photos/31776507/pexels-photo-31776507.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-manali-village-in-the-himalayas-31776507/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "kasol|india": [
    DestinationPhoto(
      title: "Majestic Mountain Stream in Kasol, India",
      url:
          "https://images.pexels.com/photos/37015004/pexels-photo-37015004.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-mountain-stream-in-kasol-india-37015004/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "River Surround by Trees",
      url:
          "https://images.pexels.com/photos/2961109/pexels-photo-2961109.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/river-surround-by-trees-2961109/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Trees in a Forest",
      url:
          "https://images.pexels.com/photos/23533608/pexels-photo-23533608.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/trees-in-a-forest-23533608/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Serene Pine Forest in Kasol, Himachal Pradesh",
      url:
          "https://images.pexels.com/photos/33014478/pexels-photo-33014478.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/serene-pine-forest-in-kasol-himachal-pradesh-33014478/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Mountain View in Kasol, India",
      url:
          "https://images.pexels.com/photos/34363686/pexels-photo-34363686.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-mountain-view-in-kasol-india-34363686/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Trees around Stream in Forest",
      url:
          "https://images.pexels.com/photos/16657999/pexels-photo-16657999.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/trees-around-stream-in-forest-16657999/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "udaipur|india": [
    DestinationPhoto(
      title: "Udaipur City Palace Reflected on Lake Pichola",
      url:
          "https://images.pexels.com/photos/35870476/pexels-photo-35870476.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/udaipur-city-palace-reflected-on-lake-pichola-35870476/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Aerial View of Udaipur's Scenic Landscape",
      url:
          "https://images.pexels.com/photos/30778279/pexels-photo-30778279.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/aerial-view-of-udaipur-s-scenic-landscape-30778279/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of Udaipur City and Lake",
      url:
          "https://images.pexels.com/photos/36963356/pexels-photo-36963356.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-udaipur-city-and-lake-36963356/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Udaipur City Palace View from Lake Pichola at Dusk",
      url:
          "https://images.pexels.com/photos/33658452/pexels-photo-33658452.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/udaipur-city-palace-view-from-lake-pichola-at-dusk-33658452/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Udaipur Lake Palace at Sunset in India",
      url:
          "https://images.pexels.com/photos/35266294/pexels-photo-35266294.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/udaipur-lake-palace-at-sunset-in-india-35266294/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of Udaipur City and Hills at Sunset",
      url:
          "https://images.pexels.com/photos/35338837/pexels-photo-35338837.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-udaipur-city-and-hills-at-sunset-35338837/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "rishikesh|india": [
    DestinationPhoto(
      title: "Scenic View of Rishikesh and Ganges River at Sunrise",
      url:
          "https://images.pexels.com/photos/38044216/pexels-photo-38044216.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-rishikesh-and-ganges-river-at-sunrise-38044216/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "A Scenic Shot of Rishikesh from the Ganga River",
      url:
          "https://images.pexels.com/photos/13918457/pexels-photo-13918457.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/a-scenic-shot-of-rishikesh-from-the-ganga-river-13918457/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Rishikesh riverfront",
      url:
          "https://images.pexels.com/photos/19511794/pexels-photo-19511794.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/town-by-river-ganges-in-india-19511794/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Riverfront Market Scene in Rishikesh, India",
      url:
          "https://images.pexels.com/photos/32441927/pexels-photo-32441927.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/riverfront-market-scene-in-rishikesh-india-32441927/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic View of Ganga River in Rishikesh",
      url:
          "https://images.pexels.com/photos/28570072/pexels-photo-28570072.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-view-of-ganga-river-in-rishikesh-28570072/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Hilltop View in Rishikesh, India",
      url:
          "https://images.pexels.com/photos/37010565/pexels-photo-37010565.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-hilltop-view-in-rishikesh-india-37010565/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "spiti valley|india": [
    DestinationPhoto(
      title: "Majestic Mountain Landscape in Spiti Valley",
      url:
          "https://images.pexels.com/photos/39003874/pexels-photo-39003874.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-mountain-landscape-in-spiti-valley-39003874/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Majestic Spiti Valley Landscape in Himachal Pradesh",
      url:
          "https://images.pexels.com/photos/31756521/pexels-photo-31756521.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-spiti-valley-landscape-in-himachal-pradesh-31756521/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Landscape of Spiti Valley, Himachal Pradesh",
      url:
          "https://images.pexels.com/photos/37484295/pexels-photo-37484295.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-landscape-of-spiti-valley-himachal-pradesh-37484295/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Majestic Snow-Capped Peaks of Spiti Valley",
      url:
          "https://images.pexels.com/photos/31874833/pexels-photo-31874833.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/majestic-snow-capped-peaks-of-spiti-valley-31874833/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Panoramic View of Spiti Valley in Himalayas",
      url:
          "https://images.pexels.com/photos/35441453/pexels-photo-35441453.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/panoramic-view-of-spiti-valley-in-himalayas-35441453/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Remote Road in the Rugged Spiti Valley Landscape",
      url:
          "https://images.pexels.com/photos/31874845/pexels-photo-31874845.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/remote-road-in-the-rugged-spiti-valley-landscape-31874845/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "gokarna|india": [
    DestinationPhoto(
      title: "Gokarna Kudle Beach in India",
      url:
          "https://images.pexels.com/photos/19993279/pexels-photo-19993279.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/gokarna-kudle-beach-in-india-19993279/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Scenic Beach Landscape in Gokarna, India",
      url:
          "https://images.pexels.com/photos/30176178/pexels-photo-30176178.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/scenic-beach-landscape-in-gokarna-india-30176178/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Sea Waves during Golden Hour",
      url:
          "https://images.pexels.com/photos/2068378/pexels-photo-2068378.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/sea-waves-during-golden-hour-2068378/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Sea Waves on the Beach at Sunset",
      url:
          "https://images.pexels.com/photos/16770442/pexels-photo-16770442.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/sea-waves-on-the-beach-at-sunset-16770442/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Aerial View of Gokarna Beach Landscape",
      url:
          "https://images.pexels.com/photos/30873476/pexels-photo-30873476.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/aerial-view-of-gokarna-beach-landscape-30873476/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Rock Formations on the Sea",
      url:
          "https://images.pexels.com/photos/11659295/pexels-photo-11659295.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/rock-formations-on-the-sea-11659295/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "bali|indonesia": [
    DestinationPhoto(
      title: "Kelingking Beach, Nusa Penida",
      url:
          "https://images.pexels.com/photos/4737702/pexels-photo-4737702.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/sea-and-cliff-4737702/",
      credit: "Guillaume Meurice",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Ulun Danu Bratan Temple",
      url:
          "https://images.pexels.com/photos/36561846/pexels-photo-36561846.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/pura-ulun-danu-bratan-temple-in-bali-landscape-36561846/",
      credit: "Bert Christiaens",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Bali rice terraces",
      url:
          "https://images.pexels.com/photos/36133242/pexels-photo-36133242.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/bali-rice-fields-with-palm-trees-in-bright-daylight-36133242/",
      credit: "Evert jan Hoek",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Tanah Lot Temple",
      url:
          "https://images.pexels.com/photos/36388160/pexels-photo-36388160.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/aerial-view-of-tanah-lot-temple-in-bali-sea-36388160/",
      credit: "Jeffry Surianto",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Uluwatu coastline",
      url:
          "https://images.pexels.com/photos/10880340/pexels-photo-10880340.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/uluwatu-beach-on-bali-indonesia-10880340/",
      credit: "Ahmed Abd Allah",
      license: "https://www.pexels.com/license/",
    ),
    DestinationPhoto(
      title: "Balinese water temple",
      url:
          "https://images.pexels.com/photos/5992583/pexels-photo-5992583.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source:
          "https://www.pexels.com/photo/lake-outside-of-a-temple-in-bali-5992583/",
      credit: "Alesia Kozik",
      license: "https://www.pexels.com/license/",
    ),
  ],
  "ziro|india": [
    DestinationPhoto(
      title: "Ziro Valley View.jpg",
      url:
          "https://upload.wikimedia.org/wikipedia/commons/3/3e/Ziro_Valley_View.jpg",
      source: "https://commons.wikimedia.org/wiki/File:Ziro_Valley_View.jpg",
      credit: "Arif Siddiqui (Arunachal2007)",
      license: "https://creativecommons.org/licenses/by-sa/4.0/",
    ),
    DestinationPhoto(
      title: "Ziro valley of Aruncahl in summer season.jpg",
      url:
          "https://upload.wikimedia.org/wikipedia/commons/6/61/Ziro_valley_of_Aruncahl_in_summer_season.jpg",
      source:
          "https://commons.wikimedia.org/wiki/File:Ziro_valley_of_Aruncahl_in_summer_season.jpg",
      credit: "Arif Siddiqui (Arunachal2007); edited by UnpetitproleX",
      license: "https://creativecommons.org/licenses/by-sa/4.0/",
    ),
    DestinationPhoto(
      title: "ZIRO in Arunachal Pradesh, India - June 2024.jpg",
      url:
          "https://upload.wikimedia.org/wikipedia/commons/b/b8/ZIRO_in_Arunachal_Pradesh%2C_India_-_June_2024.jpg",
      source:
          "https://commons.wikimedia.org/wiki/File:ZIRO_in_Arunachal_Pradesh%2C_India_-_June_2024.jpg",
      credit: "Palz2017",
      license: "https://creativecommons.org/licenses/by-sa/4.0/",
    ),
    DestinationPhoto(
      title: "Ziro and its green valley.jpg",
      url:
          "https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d0/Ziro_and_its_green_valley.jpg/1280px-Ziro_and_its_green_valley.jpg",
      source:
          "https://commons.wikimedia.org/wiki/File:Ziro_and_its_green_valley.jpg",
      credit: "Arif Siddiqui (Arunachal2007)",
      license: "https://creativecommons.org/licenses/by-sa/4.0/",
    ),
    DestinationPhoto(
      title: "Clean ziro green ziro.jpeg",
      url:
          "https://upload.wikimedia.org/wikipedia/commons/thumb/0/03/Clean_ziro_green_ziro.jpeg/1280px-Clean_ziro_green_ziro.jpeg",
      source:
          "https://commons.wikimedia.org/wiki/File:Clean_ziro_green_ziro.jpeg",
      credit: "Radhe tangu",
      license: "Public domain",
    ),
    DestinationPhoto(
      title: "Cosmos flowers in Ziro",
      url:
          "https://images.pexels.com/photos/34319085/pexels-photo-34319085.jpeg?auto=compress&cs=tinysrgb&w=1200",
      source: "https://www.pexels.com/photo/34319085/",
      credit: "Pexels",
      license: "https://www.pexels.com/license/",
    ),
  ],
};
