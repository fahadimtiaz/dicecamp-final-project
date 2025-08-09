const fs = require('fs'), path = require('path'), crypto = require('crypto'), axios = require('axios');
const DATA_DIR = '/clientdata';
if(!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR,{recursive:true});
(async()=>{
  const url = process.env.SERVER_URL || 'http://server:8080/file';
  console.log('Fetching from', url);
  const resp = await axios.get(url, {responseType:'arraybuffer', timeout:15000});
  const buf = Buffer.from(resp.data);
  const filePath = path.join(DATA_DIR,'received.bin');
  fs.writeFileSync(filePath, buf);
  const local = crypto.createHash('sha256').update(buf).digest('hex');
  const remote = resp.headers['x-checksum'];
  console.log('local:', local);
  console.log('remote:', remote);
  console.log('match:', local === remote);
})();
