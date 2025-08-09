const express = require('express');
const fs = require('fs');
const crypto = require('crypto');


const app = express();
const port = 8080;
const filePath = './test.bin';

// Create a test file if it doesn't exist
if (!fs.existsSync(filePath)) {
    fs.writeFileSync(filePath, crypto.randomBytes(1024)); // 1KB file
}


app.get('/', (req, res) => {
    res.send('Server is running! Go to /file to download the test file.');
});

app.get('/file', (req, res) => {
    const fileBuffer = fs.readFileSync(filePath);
    const checksum = crypto.createHash('sha256').update(fileBuffer).digest('hex');

    res.setHeader('X-Checksum', checksum);
    res.sendFile(filePath, { root: '.' });
});

app.listen(port, () => {
    console.log(`Server running at http://localhost:${port}`);
});
