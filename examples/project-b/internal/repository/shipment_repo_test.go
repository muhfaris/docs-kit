package repository_test

import (
	"context"
	"testing"

	"example.com/project-b/internal/repository"
	"example.com/project-b/internal/testutil"
)

// The style docs/WORKFLOW.md asks for: a real database, no mocks.
func TestShipmentRepo_FindByAWB(t *testing.T) {
	db := testutil.NewPostgres(t)
	repo := repository.NewShipmentRepo(db)
	ctx := context.Background()

	if err := repo.Create(ctx, repository.Shipment{AWB: "AWB123", Status: "CREATED"}); err != nil {
		t.Fatalf("Create: %v", err)
	}

	got, err := repo.FindByAWB(ctx, "AWB123")
	if err != nil {
		t.Fatalf("FindByAWB: %v", err)
	}
	if got.Status != "CREATED" {
		t.Errorf("Status = %q, want CREATED", got.Status)
	}
}
