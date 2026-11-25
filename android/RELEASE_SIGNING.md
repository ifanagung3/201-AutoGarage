# Android release signing

Release builds require a private upload keystore. Never commit the keystore or
`key.properties`; both paths are excluded by the repository `.gitignore`.

Create `android/key.properties` with the following fields:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=app/upload-keystore.jks
```

Place the keystore at the path in `storeFile` (relative to `android/`). The
release build fails explicitly when `key.properties` is absent and will never
fall back to the debug key. Keep a secure backup of the keystore and passwords;
they are required for future app updates.
