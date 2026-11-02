import json
import time

import requests as r

url = "https://geogdansk.pl/server/rest/services/Mapa_zasadnicza/EMUiA/MapServer/2/query?" \
	"f=json&resultOffset={}&resultRecordCount={}&orderByFields=&outFields=*&returnGeometry=false&spatialRel=esriSpatialRelIntersects"


with r.Session() as session:
	offset, count = 0, 2000
	data = []

	while True:
		r = session.get(url.format(offset, count))
		output = r.json()
		features = output.get("features", [])
		data += features

		offset += count
		if output.get("exceededTransferLimit", False) == False or len(features) < count:
			break
		print("Fetched: ", len(features), "Addresses")
		print("Offset: ", offset)
		print("Sleeping as not to abuse the poor API.")
		time.sleep(1)


with open("../input/addresses.json", "w") as f:
	json.dump(data, f, indent=4)

