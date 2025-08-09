import express from 'express';
import fetch from 'node-fetch';
import crypto from 'crypto';
import client from 'prom-client';
import bodyParser from 'body-parser';

const app = express();
const port = 3000;

// Middleware to handle POST requests
app.use(bodyParser.urlencoded({ extended: true }));

// Prometheus metrics setup
const register = new client.Registry();
client.collectDefaultMetrics({ register });

const matchGauge = new client.Gauge({
    name: 'checksum_match',
    help: '1 if checksum matches, 0 otherwise'
});
register.registerMetric(matchGauge);

const checkDuration = new client.Histogram({
    name: 'file_check_duration_seconds',
    help: 'Time taken to check file checksum',
    buckets: [0.1, 0.5, 1, 2, 5]
});
register.registerMetric(checkDuration);

// Server file URL (passed via ENV)
const serverUrl = process.env.SERVER_URL || 'http://34.229.21.89:8080/file';

// Store latest result
let lastResult = { serverChecksum: '', clientChecksum: '', match: false, time: '' };

// Function to fetch file & compare checksum
async function checkFile() {
    const end = checkDuration.startTimer();
    try {
        const res = await fetch(serverUrl);
        const serverChecksum = res.headers.get('x-checksum') || 'unknown';

        const buffer = await res.buffer();
        const clientChecksum = crypto.createHash('sha256').update(buffer).digest('hex');

        lastResult = {
            serverChecksum,
            clientChecksum,
            match: serverChecksum === clientChecksum,
            time: new Date().toLocaleString()
        };

        matchGauge.set(lastResult.match ? 1 : 0);
    } catch (err) {
        console.error('Error fetching file:', err);
        matchGauge.set(0);
    } finally {
        end();
    }
}

// GUI Page
app.get('/', (req, res) => {
    res.send(`
        <html>
        <head>
            <title>Client Checksum Monitor</title>
            <style>
                body { font-family: Arial; padding: 20px; }
                .match { color: green; font-weight: bold; }
                .mismatch { color: red; font-weight: bold; }
                button { padding: 10px 15px; font-size: 16px; cursor: pointer; }
            </style>
        </head>
        <body>
            <h1>Final Project Submitted by Fahad Imtiaz</h1>
            <h2>File Checksum Monitor</h2>
            <p><b>Server checksum:</b> ${lastResult.serverChecksum}</p>
            <p><b>Client checksum:</b> ${lastResult.clientChecksum}</p>
            <p><b>Status:</b> <span class="${lastResult.match ? 'match' : 'mismatch'}">
                ${lastResult.match ? 'MATCH ✅' : 'MISMATCH ❌'}
            </span></p>
            <p><small>Last checked: ${lastResult.time}</small></p>
            <form action="/check" method="post">
                <button type="submit">Check File</button>
            </form>
        </body>
        </html>
    `);
});

// Handle button click
app.post('/check', async (req, res) => {
    await checkFile();
    res.redirect('/');
});

// Metrics endpoint
app.get('/metrics', async (req, res) => {
    res.set('Content-Type', register.contentType);
    res.end(await register.metrics());
});

app.listen(port, '0.0.0.0', () => {
    console.log(`Client GUI running at http://0.0.0.0:${port}`);
});
