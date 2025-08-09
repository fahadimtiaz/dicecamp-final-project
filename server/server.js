const fs = require('fs'), path = require('path'), crypto = require('crypto');
const express = require('express');
const app = express();
const DATA_DIR = '/serverdata';
const FILE_PATH = path.join(DATA_DIR,'random.bin');

if(!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, {recursive:true});

function createFile(){
  const b = crypto.randomBytes(1024);
  fs.writeFileSync(FILE_PATH, b);
}
if(!fs.existsSync(FILE_PATH) || fs.statSync(FILE_PATH).size !== 1024) createFile();

function checksum(filePath){
  return crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
}

app.get('/file', (req,res)=>{
  const chksum = checksum(FILE_PATH);
  res.set('X-Checksum', chksum);
  res.sendFile(FILE_PATH);
});

app.listen(8080, ()=> console.log(`Server running on port 8080`));
