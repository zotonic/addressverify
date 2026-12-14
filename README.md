# Address verification site

Deploy this Zotonic website within your own infrastructure. Install
[`zotonic_mod_address_verify`](https://github.com/zotonic/zotonic_mod_address_verify)
alongside it under `apps_user`. The module owns
the data, imports, scheduled downloads and matching algorithm. The website
manages access and counts calls. No verification queries go to ZIP-Codes.com.

## Setup

1. Configure a separate database schema with the PostgreSQL `pg_trgm` extension
   available in `public`. Set `hostname`, `dbschema`, a strong `admin_password`
   and `{enabled, true}` in private site configuration. Serve the site over
   HTTPS with a trusted certificate. The checked-in site is disabled.
2. Sign in as administrator at `/`. Under **Manage datasets and updates**, import
   licensed ZIP+4 ranges and their ZIP/city companion, then activate the release.
   Set up automatic downloads there. Check the last success and next run at `/`.
3. On each calling Zotonic website, install and enable
   [`zotonic_mod_address_verify_client`](https://github.com/zotonic/zotonic_mod_address_verify_client).
   On the verification site, choose **Add user and OAuth2 key** once per website.
   The key appears only once. Copy it and the hostname into **System → Address
   verification service** on the calling website. Test the connection before
   enabling checks.
4. **Edit** can rename a user, pause access, revoke keys or issue a replacement.
   Rotation invalidates the previous key immediately. Update the calling site
   and test again. **Delete** removes the OAuth2 application and its dedicated
   user when no other OAuth2 application or key uses it.

## API

Supply an OAuth2 bearer token in the Authorization header. Service accounts
have `use.addressverify`. They cannot administer data or access the module’s
resource checks. Keep admin credentials separate.

- `GET /api/model/addressverify/get/available` returns dataset readiness.
- `POST /api/model/addressverify/post/check` accepts a JSON object with
  `street_1`, `street_2`, `city`, `state`, `postcode` and `country` (us).
  The Zotonic response wraps the existing address_verify result in `result`.
  Only apply a suggestion after review when `can_apply` is true.

Daily counters use UTC and store user ID, counts and the last request time.
Keep request bodies and Authorization headers out of proxy logs. When migrating,
verify both clients first, then disable imports on the old site. Keep the old
dataset until rollback is no longer needed.
