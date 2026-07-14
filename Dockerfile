FROM thijsvanloef/palworld-server-docker:latest

# Copy existing save into the image so it's self-contained.
# The server expects saves at /palworld/Pal/Saved/SaveGames/0/<WorldUID>/
COPY SaveGames/ /palworld/Pal/Saved/SaveGames/
