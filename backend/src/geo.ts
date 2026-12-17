// Google Maps Platform calls. The key stays on the server, so the app never holds it.
import { ApiError } from './errors.ts';
import type { Point } from './validation.ts';

/** Straight-line distance in km. */
export function kmBetween(a: Point, b: Point) {
  const rad = Math.PI / 180;
  const h =
    Math.sin(((b.lat - a.lat) * rad) / 2) ** 2 +
    Math.cos(a.lat * rad) * Math.cos(b.lat * rad) * Math.sin(((b.lng - a.lng) * rad) / 2) ** 2;
  return 12_742 * Math.asin(Math.sqrt(h));
}

const key = () => process.env.GOOGLE_MAPS_SERVER_KEY;

async function google(url: string, fieldMask: string, body?: object) {
  if (!key()) throw new ApiError(503, 'MAPS_NOT_CONFIGURED');
  const response = await fetch(url, {
    method: body ? 'POST' : 'GET',
    headers: {
      'content-type': 'application/json',
      'x-goog-api-key': key()!,
      'x-goog-fieldmask': fieldMask,
    },
    body: body && JSON.stringify(body),
    signal: AbortSignal.timeout(10_000),
  });
  if (!response.ok) {
    console.error('Google Maps', response.status, await response.text());
    throw new ApiError(502, 'MAPS_UNAVAILABLE');
  }
  return response.json();
}

const waypoint = ({ lat, lng }: Point) => ({
  location: { latLng: { latitude: lat, longitude: lng } },
});

/** Driving distance in km from the pickup to the shop and back. */
export async function roundTripKm(pickup: Point, shop: Point) {
  // shortcut: without a key (tests, local runs) this is the straight line there
  // and back, which under-prices real roads; set GOOGLE_MAPS_SERVER_KEY in production.
  if (!key()) return 2 * kmBetween(pickup, shop);
  const data = await google(
    'https://routes.googleapis.com/directions/v2:computeRoutes',
    'routes.distanceMeters',
    {
      origin: waypoint(pickup),
      destination: waypoint(pickup),
      intermediates: [waypoint(shop)],
      travelMode: 'DRIVE',
    },
  );
  const meters = data.routes?.[0]?.distanceMeters;
  if (typeof meters !== 'number') throw new ApiError(422, 'NO_ROUTE');
  return meters / 1000;
}

const amman = { latitude: 31.9539, longitude: 35.9106 };

type Prediction = {
  placeId: string;
  structuredFormat?: { mainText?: { text: string }; secondaryText?: { text: string } };
};

/** Address suggestions in Jordan, nearest Amman first. */
export async function searchPlaces(input: string, language: string) {
  const data = await google(
    'https://places.googleapis.com/v1/places:autocomplete',
    'suggestions.placePrediction.placeId,suggestions.placePrediction.structuredFormat',
    {
      input,
      includedRegionCodes: ['jo'],
      languageCode: language,
      locationBias: { circle: { center: amman, radius: 30_000 } },
    },
  );
  const predictions: Prediction[] = (data.suggestions ?? [])
    .map((s: { placePrediction?: Prediction }) => s.placePrediction)
    .filter(Boolean);
  return predictions.map((p) => ({
    id: p.placeId,
    main: p.structuredFormat?.mainText?.text ?? '',
    secondary: p.structuredFormat?.secondaryText?.text ?? '',
  }));
}

export async function placeLocation(id: string, language: string) {
  const data = await google(
    `https://places.googleapis.com/v1/places/${encodeURIComponent(id)}?languageCode=${language}`,
    'location,formattedAddress',
  );
  const { latitude, longitude } = data.location ?? {};
  if (typeof latitude !== 'number' || typeof longitude !== 'number') {
    throw new ApiError(502, 'MAPS_UNAVAILABLE');
  }
  return { lat: latitude, lng: longitude, address: String(data.formattedAddress ?? '') };
}
