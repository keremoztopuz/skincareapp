-- Articles cleanup, 2026-12-10
-- Backup branch before this ran: pre-articles-cleanup-2026-12-10 (br-holy-feather-b2nfkugo)
-- Removed articles are deactivated, not deleted: set is_active = true to bring one back.
begin;

-- 1. Deactivate articles whose meaning another active article already covers
update public.articles set is_active = false where id = '591759a7-51a1-5802-9349-d6dcd36f1d81'; -- Moisturisers With SPF And What They Miss
update public.articles set is_active = false where id = '63c1b295-a759-575c-bc22-226ef937087d'; -- More Products Does Not Mean Better Skin
update public.articles set is_active = false where id = '2eabc216-be86-50b8-9ccf-5558dbe2a335'; -- The Order You Apply Things Actually Matters
update public.articles set is_active = false where id = '5542f32d-9958-5208-8843-50ac335fb8ba'; -- Oily Skin Still Needs Moisturiser
update public.articles set is_active = false where id = '349b3c82-577d-54a9-91db-60fc4d831949'; -- Salicylic Acid And Clogged Pores

-- 2. Wording fixes: Turkish mistranslations and claims corrected against the cited sources
update public.articles set content_tr = replace(content_tr, $t$Kademeli olarak alışılacak bir şey ve alışma dönemi yok.$t$, $t$Yavaş yavaş alıştırman gereken bir şey değiller, alışma dönemi de yok.$t$) where id = '50b6f967-e70e-5d94-abf7-3ae9df29eb84' and strpos(content_tr, $t$Kademeli olarak alışılacak bir şey ve alışma dönemi yok.$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$yaşla birlikte çevredeki ciltte sıkılığın azalıp ağzın gevşemesi.$t$, $t$yaşla birlikte çevredeki cildin sıkılığını kaybetmesi ve gözenek ağzının gevşemesi.$t$) where id = '2ab58722-0f10-5e03-83fa-db8341c36df9' and strpos(content_tr, $t$yaşla birlikte çevredeki ciltte sıkılığın azalıp ağzın gevşemesi.$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$en güvenilir tahriş edicilerin bir kısmı bitki kaynaklı$t$, $t$en sık tahriş yapan içeriklerin bir kısmı bitki kaynaklı$t$) where id = '7c3622c7-725e-531e-a1f8-51ded4d53707' and strpos(content_tr, $t$en güvenilir tahriş edicilerin bir kısmı bitki kaynaklı$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$Daha azını yapıyor ve bir şey yapıyor.$t$, $t$Retinol kadar güçlü değil ama yine de bir işe yarıyor.$t$) where id = '20447756-a544-58c0-b8a7-de098c045e88' and strpos(content_tr, $t$Daha azını yapıyor ve bir şey yapıyor.$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$Yüzde 5 niasinamid, sekiz euroya da seksen euroya da aynı şekilde çalışıyor.$t$, $t$Yüzde 5 niasinamid, ucuz bir şişede de on kat pahalısında da aynı şekilde çalışıyor.$t$) where id = 'bf08e51c-d10e-57bc-96f4-89ef88877ba9' and strpos(content_tr, $t$Yüzde 5 niasinamid, sekiz euroya da seksen euroya da aynı şekilde çalışıyor.$t$) > 0;
update public.articles set content = replace(content, $t$Twenty six specific allergens have to be named individually when above a threshold, so you may also see$t$, $t$Specific fragrance allergens have to be named individually when above a threshold, and a 2023 EU update added 56 more to that list for products placed on the market from July 2026. So you may also see$t$) where id = 'df9f3c89-2706-51c3-9cd5-692c513804e9' and strpos(content, $t$Twenty six specific allergens have to be named individually when above a threshold, so you may also see$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$Yirmi altı belirli alerjen, bir eşiğin üzerindeyse ayrı ayrı yazılmak zorunda; bu yüzden$t$, $t$Belirli parfüm alerjenleri bir eşiğin üzerindeyse ayrı ayrı yazılmak zorunda; 2023'teki bir AB güncellemesi, Temmuz 2026'dan itibaren piyasaya çıkan ürünler için bu listeye 56 alerjen daha ekledi. Bu yüzden$t$) where id = 'df9f3c89-2706-51c3-9cd5-692c513804e9' and strpos(content_tr, $t$Yirmi altı belirli alerjen, bir eşiğin üzerindeyse ayrı ayrı yazılmak zorunda; bu yüzden$t$) > 0;
update public.articles set content = replace(content, $t$Inner forearm, twice a day, for five days.$t$, $t$The underside of your arm or the bend of your elbow, twice a day, for seven to ten days.$t$) where id = 'b21da51b-6405-57bc-929c-6d372248593b' and strpos(content, $t$Inner forearm, twice a day, for five days.$t$) > 0;
update public.articles set content = replace(content, $t$finding out on your forearm$t$, $t$finding out on your arm$t$) where id = 'b21da51b-6405-57bc-929c-6d372248593b' and strpos(content, $t$finding out on your forearm$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$İç ön kol, günde iki kez, beş gün.$t$, $t$Kolunun iç yüzü ya da dirsek içi, günde iki kez, yedi ila on gün.$t$) where id = 'b21da51b-6405-57bc-929c-6d372248593b' and strpos(content_tr, $t$İç ön kol, günde iki kez, beş gün.$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$bunu ön kolunda öğrenmek$t$, $t$bunu kolunda öğrenmek$t$) where id = 'b21da51b-6405-57bc-929c-6d372248593b' and strpos(content_tr, $t$bunu ön kolunda öğrenmek$t$) > 0;
update public.articles set content = replace(content, $t$A blade that has done more than five or six shaves drags rather than cuts$t$, $t$A blade that has done five to seven shaves starts to drag rather than cut$t$) where id = '7122490d-26b1-5bb6-a94f-f5161b348550' and strpos(content, $t$A blade that has done more than five or six shaves drags rather than cuts$t$) > 0;
update public.articles set content_tr = replace(content_tr, $t$Beş altı tıraştan fazlasını görmüş bir bıçak kesmek yerine sürüklüyor$t$, $t$Beş ila yedi tıraşı görmüş bir bıçak kesmek yerine sürüklemeye başlıyor$t$) where id = '7122490d-26b1-5bb6-a94f-f5161b348550' and strpos(content_tr, $t$Beş altı tıraştan fazlasını görmüş bir bıçak kesmek yerine sürüklüyor$t$) > 0;

-- 3. Verified sources appended to the end of each article
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, How to safely exfoliate at home: https://www.aad.org/public/everyday-care/skin-care-secrets/routine/safely-exfoliate-at-home$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), How to safely exfoliate at home: https://www.aad.org/public/everyday-care/skin-care-secrets/routine/safely-exfoliate-at-home$t$ where id = '5c5cf5e8-f80a-520f-b21c-1f5872331e51' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- Bylka W et al. (2013), Centella asiatica in cosmetology. Postepy Dermatol Alergol: https://pmc.ncbi.nlm.nih.gov/articles/PMC3834700/$t$, content_tr = content_tr || $t$

Kaynaklar:
- Bylka W ve ark. (2013), Centella asiatica in cosmetology. Postepy Dermatol Alergol: https://pmc.ncbi.nlm.nih.gov/articles/PMC3834700/$t$ where id = '782e25ce-b572-50a2-8d93-01e36bdf2cc0' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- Papakonstantinou E et al. (2012), Hyaluronic acid: A key molecule in skin aging. Dermatoendocrinol: https://pmc.ncbi.nlm.nih.gov/articles/PMC3583886/$t$, content_tr = content_tr || $t$

Kaynaklar:
- Papakonstantinou E ve ark. (2012), Hyaluronic acid: A key molecule in skin aging. Dermatoendocrinol: https://pmc.ncbi.nlm.nih.gov/articles/PMC3583886/$t$ where id = 'd485837b-5eff-51e7-bca3-36d09be32ab4' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- DermNet, Nicotinamide: https://dermnetnz.org/topics/nicotinamide$t$, content_tr = content_tr || $t$

Kaynaklar:
- DermNet, Nicotinamide: https://dermnetnz.org/topics/nicotinamide$t$ where id = '6bc83a97-e07a-594e-bef0-5705e8797d2c' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- Schagen SK (2017), Topical Peptide Treatments with Effective Anti-Aging Results. Cosmetics: https://www.mdpi.com/2079-9284/4/2/16$t$, content_tr = content_tr || $t$

Kaynaklar:
- Schagen SK (2017), Topical Peptide Treatments with Effective Anti-Aging Results. Cosmetics: https://www.mdpi.com/2079-9284/4/2/16$t$ where id = '20447756-a544-58c0-b8a7-de098c045e88' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- U.S. Food and Drug Administration, Sunscreen: How to Help Protect Your Skin from the Sun: https://www.fda.gov/drugs/understanding-over-counter-medicines/sunscreen-how-help-protect-your-skin-sun
- European Commission, Recommendation 2006/647/EC on the efficacy of sunscreen products: https://eur-lex.europa.eu/eli/reco/2006/647/oj$t$, content_tr = content_tr || $t$

Kaynaklar:
- ABD Gıda ve İlaç Dairesi (FDA), Sunscreen: How to Help Protect Your Skin from the Sun: https://www.fda.gov/drugs/understanding-over-counter-medicines/sunscreen-how-help-protect-your-skin-sun
- Avrupa Komisyonu, Recommendation 2006/647/EC on the efficacy of sunscreen products: https://eur-lex.europa.eu/eli/reco/2006/647/oj$t$ where id = 'd5107e2d-61ad-5d82-9576-cb28e83c26bf' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Retinoid or retinol?: https://www.aad.org/public/everyday-care/skin-care-secrets/anti-aging/retinoid-retinol$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Retinoid or retinol?: https://www.aad.org/public/everyday-care/skin-care-secrets/anti-aging/retinoid-retinol$t$ where id = '942fb7a3-5f35-511c-b4c5-b9a55ecf5a76' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- Al-Niaimi F, Chiang NYZ (2017), Topical Vitamin C and the Skin: Mechanisms of Action and Clinical Applications. J Clin Aesthet Dermatol: https://pmc.ncbi.nlm.nih.gov/articles/PMC5605218/$t$, content_tr = content_tr || $t$

Kaynaklar:
- Al-Niaimi F, Chiang NYZ (2017), Topical Vitamin C and the Skin: Mechanisms of Action and Clinical Applications. J Clin Aesthet Dermatol: https://pmc.ncbi.nlm.nih.gov/articles/PMC5605218/$t$ where id = '00abdb4a-4e39-50ff-8a59-5343206f71c2' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- U.S. Food and Drug Administration, Fragrances in Cosmetics: https://www.fda.gov/cosmetics/cosmetic-ingredients/fragrances-cosmetics
- European Commission, Fragrance allergens labelling: https://single-market-economy.ec.europa.eu/sectors/cosmetics/cosmetic-products-specific-topics/fragrance-allergens-labelling_en$t$, content_tr = content_tr || $t$

Kaynaklar:
- ABD Gıda ve İlaç Dairesi (FDA), Fragrances in Cosmetics: https://www.fda.gov/cosmetics/cosmetic-ingredients/fragrances-cosmetics
- Avrupa Komisyonu, Fragrance allergens labelling: https://single-market-economy.ec.europa.eu/sectors/cosmetics/cosmetic-products-specific-topics/fragrance-allergens-labelling_en$t$ where id = 'df9f3c89-2706-51c3-9cd5-692c513804e9' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Face washing 101: https://www.aad.org/public/everyday-care/skin-care-basics/care/face-washing-101$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Face washing 101: https://www.aad.org/public/everyday-care/skin-care-basics/care/face-washing-101$t$ where id = 'f9a39b98-b3f8-5805-9ffe-950c54200d42' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, How to safely exfoliate at home: https://www.aad.org/public/everyday-care/skin-care-secrets/routine/safely-exfoliate-at-home$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), How to safely exfoliate at home: https://www.aad.org/public/everyday-care/skin-care-secrets/routine/safely-exfoliate-at-home$t$ where id = 'db1df1a3-7bde-523c-bb18-9b642248fbdf' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Dermatologists' top tips for relieving dry skin: https://www.aad.org/public/everyday-care/skin-care-basics/dry/dermatologists-tips-relieve-dry-skin$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Dermatologists' top tips for relieving dry skin: https://www.aad.org/public/everyday-care/skin-care-basics/dry/dermatologists-tips-relieve-dry-skin$t$ where id = '61f9060a-47a0-5a02-8d4a-f6fc47d2b10f' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Dermatologists' top tips for relieving dry skin: https://www.aad.org/public/everyday-care/skin-care-basics/dry/dermatologists-tips-relieve-dry-skin$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Dermatologists' top tips for relieving dry skin: https://www.aad.org/public/everyday-care/skin-care-basics/dry/dermatologists-tips-relieve-dry-skin$t$ where id = '0be43923-0123-5fb7-88d0-b1d17d55ee32' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, How to test skin care products: https://www.aad.org/public/everyday-care/skin-care-secrets/prevent-skin-problems/test-skin-care-products$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), How to test skin care products: https://www.aad.org/public/everyday-care/skin-care-secrets/prevent-skin-problems/test-skin-care-products$t$ where id = 'b21da51b-6405-57bc-929c-6d372248593b' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Hair removal: How to shave: https://www.aad.org/public/everyday-care/skin-care-basics/hair/how-to-shave$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Hair removal: How to shave: https://www.aad.org/public/everyday-care/skin-care-basics/hair/how-to-shave$t$ where id = '7122490d-26b1-5bb6-a94f-f5161b348550' and strpos(content, 'Sources:') = 0;
update public.articles set content = content || $t$

Sources:
- American Academy of Dermatology, Face washing 101: https://www.aad.org/public/everyday-care/skin-care-basics/care/face-washing-101$t$, content_tr = content_tr || $t$

Kaynaklar:
- Amerikan Dermatoloji Akademisi (AAD), Face washing 101: https://www.aad.org/public/everyday-care/skin-care-basics/care/face-washing-101$t$ where id = 'cb9a12be-f7f4-50f0-ab1f-e9b6aba04cd0' and strpos(content, 'Sources:') = 0;

-- 4. News article: FDA adds bemotrizinol (June 2026)
insert into public.articles (title, title_tr, content, content_tr, image_url, article_type, is_active, is_fixed)
select $t$The US Finally Gets A Sunscreen Filter Europe Has Used For Years$t$, $t$ABD, Avrupa'nın Yıllardır Kullandığı Güneş Filtresine Sonunda Onay Verdi$t$,
  $t$In June 2026 the US Food and Drug Administration added bemotrizinol to the list of ingredients American sunscreens are allowed to use. It is the first new active ingredient added to that list since the late 1990s.

If you buy sunscreen in Europe, this probably sounds odd, and that's fair. The FDA itself notes that bemotrizinol has been sold as a sunscreen ingredient in Europe and many other countries for years. The news is less "new filter discovered" and more "the US catches up".

Why dermatologists care about it:

- Broad coverage. It protects against both UVB, which burns, and UVA, which ages skin and drives pigmentation. Stanford dermatologists describe it as covering the whole UVA range out to 400 nanometres, which is where many older US filters fall short.
- Stability. It holds up well in sunlight instead of breaking down while you're outside.
- Low absorption. Very little of it gets through the skin.

The US rules allow it at up to 6 percent, for adults and children from 6 months old. EU rules allow up to 10 percent.

What it means for you: on an EU-style ingredient list it won't say bemotrizinol. Look for its INCI name, Bis-Ethylhexyloxyphenol Methoxyphenyl Triazine. Finding it there is a good sign for UVA protection, but it doesn't replace the basics. A broad-spectrum label, enough product, and reapplying every two hours outdoors still matter more than any single filter.

Sources:
- U.S. Food and Drug Administration, FDA Expands Sunscreen Options for the First Time in 20 Years: https://www.fda.gov/news-events/press-announcements/fda-expands-sunscreen-options-first-time-20-years
- Stanford Medicine, A sunscreen 'gamechanger'? What the science says about bemotrizinol: https://med.stanford.edu/news/insights/2026/08/new-sunscreen-ingredient-bemotrizinol-science-behind-it.html
- Cosmile Europe, Bis-Ethylhexyloxyphenol Methoxyphenyl Triazine: https://cosmileeurope.eu/inci/detail/1745/bis-ethylhexyloxyphenol-methoxyphenyl-triazine/$t$,
  $t$ABD Gıda ve İlaç Dairesi (FDA), Haziran 2026'da bemotrizinol'ü Amerika'da güneş kremlerinde kullanılabilecek içerikler listesine ekledi. Bu listeye 1990'ların sonundan beri eklenen ilk yeni aktif içerik.

Türkiye'den bakınca bu haber biraz garip gelebilir. FDA'nın kendi açıklamasına göre bemotrizinol Avrupa'da ve birçok ülkede yıllardır güneş kremlerinde kullanılıyor. Yani olay "yeni bir filtre bulundu" değil, "ABD sonunda yetişti".

Dermatologların bu filtreyi önemsemesinin üç nedeni var:

- Geniş koruma: Hem yanığa yol açan UVB'ye hem de cildi yaşlandıran ve leke yapan UVA'ya karşı koruyor. Stanford'daki dermatologlara göre UVA aralığının tamamını, 400 nanometreye kadar kapsıyor. ABD'deki eski filtrelerin çoğu tam da burada yetersiz kalıyordu.
- Dayanıklılık: Güneş altında kolay kolay bozulmuyor, yani dışarıdayken etkisini kaybetmiyor.
- Düşük emilim: Cilt tarafından çok az emiliyor.

ABD'de en fazla yüzde 6 oranında ve 6 aylıktan büyük çocuklarla yetişkinler için izin verildi. AB'de izin verilen üst sınır yüzde 10.

Sana ne kazandırır? İçerik listesinde "bemotrizinol" yazmaz. INCI adını ara: Bis-Ethylhexyloxyphenol Methoxyphenyl Triazine. Listede görmek UVA koruması için iyi bir işaret. Ama temel kuralların yerini tutmaz: geniş spektrum ibaresi, yeterli miktar ve dışarıdaysan iki saatte bir tazelemek, tek bir filtreden çok daha belirleyici.

Kaynaklar:
- ABD Gıda ve İlaç Dairesi (FDA), FDA Expands Sunscreen Options for the First Time in 20 Years: https://www.fda.gov/news-events/press-announcements/fda-expands-sunscreen-options-first-time-20-years
- Stanford Medicine, A sunscreen 'gamechanger'? What the science says about bemotrizinol: https://med.stanford.edu/news/insights/2026/08/new-sunscreen-ingredient-bemotrizinol-science-behind-it.html
- Cosmile Europe, Bis-Ethylhexyloxyphenol Methoxyphenyl Triazine: https://cosmileeurope.eu/inci/detail/1745/bis-ethylhexyloxyphenol-methoxyphenyl-triazine/$t$,
  (select image_url from public.articles where id = '591759a7-51a1-5802-9349-d6dcd36f1d81'), 'Product News', true, false
where not exists (select 1 from public.articles where title = $t$The US Finally Gets A Sunscreen Filter Europe Has Used For Years$t$);

-- 5. read_time from the English word count (sources excluded) at 200 words per minute
update public.articles set read_time = greatest(1, ceil(array_length(regexp_split_to_array(trim(split_part(content, E'\n\nSources:', 1)), '\s+'), 1) / 200.0))::int;

commit;
