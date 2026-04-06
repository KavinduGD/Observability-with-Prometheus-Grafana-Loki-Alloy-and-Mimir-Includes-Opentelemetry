# Telemetry

- Telemetry means collecting data automatically from a system and sending it somewhere else for monitoring and analysis.

- Telemetry means collecting things like:
  - Logs → text records of events (e.g., “user logged in”)
  - Metrics → numbers over time (CPU usage, memory, request count)
  - Traces → track a request across services (important in microservices)

- Flow
  - Application generates data
  - Telemetry system collects it
  - Data is sent to a monitoring tool
  - Engineers analyze it

<img src="./images/architecture.png" width="800">

<img src="./images/architecture2.png" width="800">

## Node Exporter

<img src="./images/node-exporter.png" width="600">
