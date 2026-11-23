/// Default API server address.
///
/// The backend is deployed on Render and reachable over the internet, so
/// this works from any network (Wi-Fi or mobile data) — no LAN IP matching
/// or USB tunneling needed anymore.
///
/// Can still be changed at runtime from the login screen's "Server settings"
/// field (e.g. to point at a local dev server instead); the value below is
/// only the first-run default.
const String defaultApiBaseUrl = 'https://travel-8jqn.onrender.com';
