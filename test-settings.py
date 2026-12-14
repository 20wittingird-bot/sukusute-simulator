import asyncio,json
from pathlib import Path
ROOT=Path(__file__).resolve().parent
from playwright.async_api import async_playwright
async def main():
 async with async_playwright() as p:
  b=await p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
  async def test(era):
   page=await b.new_page(viewport={'width':390,'height':844}); errors=[]; page.on('pageerror',lambda e:errors.append(str(e)))
   await page.route('**/*',lambda r:r.continue_() if r.request.url.startswith('http://127.0.0.1:8765') else r.abort())
   await page.add_init_script('''let fake=performance.now(); window.requestAnimationFrame=fn=>setTimeout(()=>{fake+=100;fn(fake)},0);''')
   await page.set_content((ROOT/'index.html').read_text(encoding='utf-8').replace('<script src="./ranking.js?v=0.99.3"></script>','<script>'+(ROOT/'ranking.js').read_text(encoding='utf-8')+'</script>'),wait_until='domcontentloaded'); await page.evaluate('() => {let fake=performance.now(); window.requestAnimationFrame=fn=>setTimeout(()=>{fake+=100;fn(fake)},0)}'); await page.click('#choose'); await page.click(f'[data-era="{era}"]'); await page.click('#launch'); assert await page.locator('#ah').evaluate("e=>e.classList.contains('on')")== (era!='104'); await page.click('#ah'); await page.evaluate('''() => {window.feverSeen=false;new MutationObserver(()=>{if(!document.querySelector("#feverLabel").hidden)window.feverSeen=true}).observe(document.querySelector('#feverLabel'),{attributes:true})}'''); await page.click('#tap');
   if era=='105':
    if await page.locator('#aw').evaluate("e=>e.classList.contains('on')"): await page.click('#aw')
   await page.wait_for_selector('#report23',timeout=60000); await page.wait_for_timeout(2300); assert await page.evaluate('window.feverSeen'); assert await page.locator('#feverLabel').is_hidden(); assert await page.locator('#feverLabel').evaluate('e=>e.previousElementSibling.id==="moodValue"'); await page.click('#report23'); assert await page.locator('.report23 svg text[y="190"]').all_text_contents()==['S1','S2','S3','FEVER','S4']; assert await page.locator('.report23 tbody tr td:first-child').all_text_contents()==['S1','S2','S3','FEVER','S4']; await page.click('#backResult23'); await page.click('#retry23'); await page.wait_for_selector('#tap');
   assert await page.locator('#ah').evaluate("e=>e.classList.contains('on')")== (era=='104');
   if era=='105': assert not await page.locator('#aw').evaluate("e=>e.classList.contains('on')")
   assert not errors, errors; print(era,'finish/report/retry',errors,flush=True); await page.close()
  await asyncio.gather(*(test(e) for e in ['103','104','105'])); await b.close()
asyncio.run(main())
