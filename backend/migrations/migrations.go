// Package migrations embeds the SQL migration files.
// Naming: NNNN_description.up.sql / .down.sql. Never edit a migration that has run
// anywhere shared (dev/prod); add a new one instead.
package migrations

import "embed"

//go:embed *.sql
var FS embed.FS
