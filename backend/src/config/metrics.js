import client from "prom-client";

client.collectDefaultMetrics();

const httpRequests = new client.Counter({
  name: "http_requests_total",
  help: "Total HTTP requests",
  labelNames: ["method", "status_code"],
});

export const metricsMiddleware = (req, res, next) => {
  res.on("finish", () => {
    httpRequests.inc({ method: req.method, status_code: res.statusCode });
  });
  next();
};

export const metricsHandler = async (req, res) => {
  res.set("Content-Type", client.register.contentType);
  res.end(await client.register.metrics());
};
