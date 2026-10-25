import os

from alembic import command
from alembic.config import Config

os.chdir("C:/Users/Salar_vljd/Desktop/1/Test-P1/backend")

cfg = Config("alembic.ini")
print("script_location:", cfg.get_main_option("script_location"))
print("url:", cfg.get_main_option("sqlalchemy.url"))
command.upgrade(cfg, "head")
print("Upgrade completed successfully")