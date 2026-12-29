#!/bin/bash

nc -vz hal2025.trout-tortoise.ts.net 3010
curl -I https://hal2025.trout-tortoise.ts.net:3010/
curl -I https://hal2025.trout-tortoise.ts.net:3010/api/
curl -I https://hal2025.trout-tortoise.ts.net:3010/api/schema/view/


# curl -vk https://hal2025.trout-tortoise.ts.net:3010/ 2>&1 | head -n 30
# curl -I https://hal2025.trout-tortoise.ts.net:3010/ | sed -n '1,20p'
