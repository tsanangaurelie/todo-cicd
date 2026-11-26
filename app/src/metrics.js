// Métriques exposées à Prometheus sur /metrics
const client = require('prom-client');
const db = require('./persistence');

client.collectDefaultMetrics(); // CPU, mémoire, event loop de Node.js

const requests = new client.Counter({
    name: 'http_requests_total',
    help: 'Nombre de requêtes HTTP',
    labelNames: ['method', 'route', 'status'],
});

const duration = new client.Histogram({
    name: 'http_request_duration_seconds',
    help: 'Durée des requêtes HTTP en secondes',
    labelNames: ['method', 'route', 'status'],
    buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5],
});

new client.Gauge({
    name: 'todo_items',
    help: 'Nombre de tâches enregistrées',
    labelNames: ['state'],
    async collect() {
        const items = await db.getItems();
        const done = items.filter(item => item.completed).length;
        this.set({ state: 'done' }, done);
        this.set({ state: 'pending' }, items.length - done);
    },
});

function middleware(req, res, next) {
    const end = duration.startTimer();
    res.on('finish', () => {
        const labels = {
            method: req.method,
            // le modèle de route (/items/:id) évite une série par identifiant
            route: req.route ? req.route.path : 'static',
            status: res.statusCode,
        };
        requests.inc(labels);
        end(labels);
    });
    next();
}

async function handler(req, res) {
    try {
        res.set('Content-Type', client.register.contentType);
        res.end(await client.register.metrics());
    } catch (err) {
        res.status(500).end(String(err));
    }
}

module.exports = { middleware, handler };
