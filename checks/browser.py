import sys,json,os
from playwright.sync_api import sync_playwright
url=sys.argv[1]
with sync_playwright() as api:
    browser=api.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'),headless=True,args=['--disable-background-networking','--disable-sync'])
    try:
        context=browser.new_context(viewport={'width':1360,'height':920})
        external=[];errors=[]
        def route(r):
            if r.request.url.startswith(url+'/'):r.continue_()
            else:external.append(r.request.resource_type);r.abort()
        context.route('**/*',route)
        def page():
            p=context.new_page()
            p.on('pageerror',lambda e:errors.append(str(e)))
            p.set_default_timeout(4500)
            p.goto(url)
            p.locator('.market-strip').wait_for()
            return p
        def click(p,label):p.get_by_role('button',name=label,exact=True).first.click()
        p=page()
        print('PASS dashboard',flush=True)
        click(p,'Activity')
        click(p,'Check now')
        p.get_by_text('Mark read',exact=True).wait_for()
        click(p,'Check now')
        p.get_by_text('Review complete. No new alert created.',exact=True).wait_for()
        assert p.get_by_text('Mark read',exact=True).count()==1
        click(p,'Mark read')
        p.get_by_text('Mark read',exact=True).wait_for(state='hidden')
        print('PASS retry and inbox',flush=True)
        click(p,'Swap calculator')
        for field,value in zip(p.locator('.calculator-input input').all(),['1','2900','32','20'],strict=True):
            field.fill(value)
        p.get_by_text('One-ounce pieces',exact=False).wait_for()
        assert '90' in p.locator('.swap-result').inner_text()
        print('PASS offer',flush=True)
        second=page()
        for tab in [p,second]:
            click(tab,'Holdings')
            click(tab,'Edit Sample half ounce')
            tab.get_by_label('Number of bars or coins').fill('3' if tab==p else '5')
        p.locator('dialog[open] textarea').fill('test-note')
        click(p,'Save changes')
        p.get_by_text('Holding updated.',exact=True).wait_for()
        click(second,'Save changes')
        second.get_by_text('Your portfolio changed in another window',exact=False).first.wait_for()
        print('PASS concurrent edit',flush=True)
        p.reload()
        p.locator('.market-strip').wait_for()
        click(p,'Holdings')
        with p.expect_download() as event:click(p,'Export')
        sample=json.loads(event.value.path().read_text())
        assert sample['holdings'][0]['quantity']==3 and sample['holdings'][0]['notes']=='' and sample['synthetic']
        print('PASS reload and export',flush=True)
        p.set_viewport_size({'width':390,'height':844})
        p.evaluate("() => new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done(true))))")
        for width in (390,360,430):
            p.set_viewport_size({'width':width,'height':844})
            wrap=p.locator('.holdings-table-wrap')
            assert wrap.evaluate('e=>e.scrollWidth>e.clientWidth')
            assert wrap.evaluate('e=>{e.scrollLeft=e.scrollWidth;return e.scrollLeft>0}')
            assert p.evaluate('document.documentElement.scrollWidth<=innerWidth')
            assert p.get_by_role('button',name='Edit Sample half ounce').count()==1
            print('PASS page width and table scroll',width,flush=True)
        tab=page()
        tab.keyboard.press('Tab')
        assert tab.locator('.skip-link').evaluate('el=>el===document.activeElement')
        tab.keyboard.press('Enter')
        tab.wait_for_url('**/#main-content')
        tab.close()
        print('PASS Reach the main content link with the keyboard',flush=True)

        click(p,'Edit Sample half ounce')
        p.get_by_label('Number of bars or coins').fill('7')
        p.keyboard.press('Escape')
        p.locator('dialog[open]').wait_for(state='hidden')
        click(p,'Edit Sample half ounce')
        assert p.get_by_label('Number of bars or coins').input_value()=='3'
        click(p,'Close holding form')
        print('PASS Dismiss a draft without altering the saved quantity',flush=True)

        click(p,'Remove Sample half ounce')
        p.get_by_role('heading',name='Remove this holding?').wait_for()
        click(p,'Cancel removal')
        p.get_by_role('button',name='Edit Sample half ounce').wait_for()
        print('PASS Cancel a removal without losing the visible row',flush=True)

        click(p,'Review rules')
        switch=p.get_by_role('switch')
        assert switch.get_attribute('aria-checked')=='true'
        switch.click()
        assert switch.get_attribute('aria-checked')=='false'
        tab=page()
        click(tab,'Review rules')
        assert tab.get_by_role('switch').get_attribute('aria-checked')=='true'
        tab.close()
        print('PASS Keep unsaved rule edits out of a fresh tab',flush=True)

        assert not external and not errors,(external,errors)
        print('PASS narrow holdings layout and no external page requests',flush=True)
    finally:browser.close()
