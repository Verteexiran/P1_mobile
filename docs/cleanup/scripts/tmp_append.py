p="docs/cleanup/raw/01c-backend-functions.txt"
f=open(p,"a",encoding="utf-8",newline="\n")
f.write("\n=== ALEMBIC ===\n")
f.write("alembic/versions/ files are EXCLUDED from APP counts above (migrations, not app code).\n")
f.write("Long functions in alembic/versions/:\n")
f.write("  132  backend/alembic/versions/d67dc254f790_a2_canonical_domain_model.py :: upgrade\n")
f.write("  108  backend/alembic/versions/d67dc254f790_a2_canonical_domain_model.py :: downgrade\n")
f.close()
print("done")
