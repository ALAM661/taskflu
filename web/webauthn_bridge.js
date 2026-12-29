(() => {
  const decode = (value) => {
    const base64 = value.replace(/-/g, '+').replace(/_/g, '/');
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, '=');
    const binary = atob(padded);
    return Uint8Array.from(binary, (character) => character.charCodeAt(0));
  };

  const encode = (value) => {
    const bytes = new Uint8Array(value);
    let binary = '';
    for (const byte of bytes) binary += String.fromCharCode(byte);
    return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
  };

  const credentialOptions = (options, registration) => {
    const result = {...options, challenge: decode(options.challenge)};
    if (registration) {
      result.user = {...options.user, id: decode(options.user.id)};
      result.excludeCredentials = (options.excludeCredentials || []).map((item) => ({
        ...item,
        id: decode(item.id),
      }));
    } else {
      result.allowCredentials = (options.allowCredentials || []).map((item) => ({
        ...item,
        id: decode(item.id),
      }));
    }
    return result;
  };

  const responsePayload = (credential, registration) => {
    const response = credential.response;
    const payload = {
      id: credential.id,
      rawId: encode(credential.rawId),
      type: credential.type,
      response: {
        clientDataJSON: encode(response.clientDataJSON),
      },
    };
    if (registration) {
      payload.response.attestationObject = encode(response.attestationObject);
      if (typeof response.getTransports === 'function') {
        payload.response.transports = response.getTransports();
      }
    } else {
      payload.response.authenticatorData = encode(response.authenticatorData);
      payload.response.signature = encode(response.signature);
      payload.response.userHandle = response.userHandle ? encode(response.userHandle) : null;
    }
    return JSON.stringify(payload);
  };

  const isAvailable = () => Boolean(
    window.isSecureContext &&
    window.PublicKeyCredential &&
    navigator.credentials &&
    typeof navigator.credentials.create === 'function' &&
    typeof navigator.credentials.get === 'function'
  );

  window.CarrezPasskeys = Object.freeze({
    isAvailable,
    async createCredential(optionsJson) {
      if (!isAvailable()) throw new Error('WebAuthn indisponible sur ce navigateur.');
      const options = credentialOptions(JSON.parse(optionsJson), true);
      const credential = await navigator.credentials.create({publicKey: options});
      if (!credential) throw new Error('Création de passkey annulée.');
      return responsePayload(credential, true);
    },
    async getCredential(optionsJson) {
      if (!isAvailable()) throw new Error('WebAuthn indisponible sur ce navigateur.');
      const options = credentialOptions(JSON.parse(optionsJson), false);
      const credential = await navigator.credentials.get({publicKey: options});
      if (!credential) throw new Error('Authentification par passkey annulée.');
      return responsePayload(credential, false);
    },
  });
})();
