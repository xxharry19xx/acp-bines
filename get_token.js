const { GoogleAuth } = require('google-auth-library');

async function getToken() {
  const auth = new GoogleAuth({
    keyFile: './acp-bines.json',
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  const client = await auth.getClient();
  const token = await client.getAccessToken();
  console.log('FCM_ACCESS_TOKEN:', token.token);
}

getToken();
