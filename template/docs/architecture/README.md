# Architecture

The backend exposes a REST API and publishes its OpenAPI schema.
The frontend calls the API through a client generated from that schema.
The backend validates input and stores data in PostgreSQL.
