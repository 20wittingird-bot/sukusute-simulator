import asyncio
from pathlib import Path
from playwright.async_api import async_playwright
ROOT=Path(__file__).resolve().parent
async def main():
 async with async_playwright() as p:
  b=await p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
  for width in [390,1280]:
   page=await b.new_page(viewport={'width':width,'height':844}); errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
   await page.route('**/*',lambda r:r.abort())
   await page.set_content((ROOT/'index.html').read_text().replace('<script src="./ranking.js?v=1.0.0"></script>','<script>'+(ROOT/'ranking.js').read_text()+'</script>'),wait_until='domcontentloaded')
   assert 'Ver.1.0.0' in await page.locator('footer').inner_text()
   await page.click('#about'); assert await page.get_by_text('プライバシー',exact=True).is_visible(); assert await page.get_by_text('ランキング利用上の注意',exact=True).is_visible(); assert await page.locator('a[href$="/issues"]').count()==1
   assert await page.evaluate('document.documentElement.scrollWidth <= innerWidth')
   await page.click('#back');await page.click('#rankTitle');assert await page.locator('a[href$="/issues"]').count()==1;await page.click('#rankBack');assert not errors,errors
   print(width,'title/about/ranking links OK');await page.close()
  await b.close()
asyncio.run(main())
