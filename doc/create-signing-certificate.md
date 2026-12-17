# Create the signing certificate

This step is optional. Skip it if you build PinWindow once and do not plan to update it. Without the certificate, `./build.sh` signs ad hoc, and you grant Screen Recording and Accessibility again after every build.

macOS ties each permission to the signature of the app. An ad hoc signature changes with every build. A certificate that you create keeps the signature requirement the same across builds, so you grant each permission once. Do this once per Mac. Any app that signs with the same certificate name uses it.

## Fast way

Run this command in the repository:

```
./build.sh setup-cert
```

The command creates a self-signed code signing certificate named `Local Self-Signed Code Signing`, valid for 3650 days, in the login keychain. It uses `/usr/bin/openssl`, marks the private key as not exportable, and deletes its temporary files when it finishes. If a valid certificate with that name exists, the command does nothing. An expired or revoked one does not count, so the command also renews.

The first build can ask whether `codesign` may use the key. Choose Always Allow. The build output then says `Signed with "Local Self-Signed Code Signing"`.

## Manual way

1. Open Keychain Access. In the menu bar choose Keychain Access > Certificate Assistant > Create a Certificate.

   <img src="images/signing-certificate/menu.png" alt="The Keychain Access menu with Certificate Assistant open and Create a Certificate selected" width="731">
2. Set Name to `Local Self-Signed Code Signing`. Set Identity Type to Self Signed Root. Set Certificate Type to Code Signing. Select "Let me override defaults", and press Continue.

   <img src="images/signing-certificate/name-and-type.png" alt="The Create Your Certificate screen with the name, identity type, certificate type, and override box filled in" width="728">
3. Set Validity Period to 3650 days, and press Continue. The default is shorter, and a new certificate voids every grant.

   <img src="images/signing-certificate/validity.png" alt="The Certificate Information screen with Validity Period set to 3650" width="728">
4. Press Continue on each remaining screen. Do not change a value. On the last screen, leave Keychain set to `login`. Press Create, then Done.
5. Run `./build.sh`. The output says `Signed with "Local Self-Signed Code Signing"`.

## Check the result

Run this command:

```
codesign -d -r- PinWindow.app
```

A `certificate leaf` clause means the grants survive a rebuild. A `cdhash` clause means the build is ad hoc, and the grants do not survive.

## Use another certificate

Set `PINWINDOW_SIGN_IDENTITY` to the name of any code signing certificate in your keychain, for example an `Apple Development` certificate:

```
PINWINDOW_SIGN_IDENTITY="Apple Development: Your Name (TEAMID)" ./build.sh
```

Set `PINWINDOW_KEYCHAIN` to the path of a keychain file to create and look up the certificate there instead of in the login keychain.

If two certificates share a name, `./build.sh` signs with the first valid one. It skips expired and revoked certificates.

## Replace or renew the certificate

A new certificate voids every grant once. Create it with the same steps, then grant the permissions again. The certificate does not renew itself. Create a new one before the 3650 days end.
