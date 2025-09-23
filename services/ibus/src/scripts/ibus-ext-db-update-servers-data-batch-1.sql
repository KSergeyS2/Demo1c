do 
	$$
	declare
		rows_count int = 0;
		rec record;
		sub public.subscriptions%rowtype;
		result_json varchar(500);
	begin
		raise info 'Update summary:';
		raise info '================';

		-- 1. Update subscribes
		rows_count = 0;
		raise info '';
		raise notice '1. Updating rows of table "Subscriptions". Column "is_active": false ...';
		raise info '--------------------------------------------------';
		for rec in select id, name from public.infobases where name in ('sc0948726_0f989520-6e0d-4954-872a-7d092c81a477')
		loop
			rows_count = rows_count + 1;
			update public.subscriptions set is_active = false, updated = current_timestamp where infobase = rec.id
			returning * into sub;

			raise notice 'Updated row of table "Subscriptions" id: %; site_id: %; ib.name: %.', sub.id, sub.site_id, rec.name;
		end loop;
		raise notice 'Total updated: % row(s) of table "Subscriptions"', rows_count;

		-- 2. Update infobases
		rows_count = 0;
		raise info '';
		raise notice '2. Updating rows of table "Infobases" ...';
		raise info '--------------------------------------------------';

		for rec in select * from 
			(values
				('sc0433452_3ac9596a-727b-45a9-8fcd-c9bc9a24ebf3', 'sql-pg-ns23-6.foss.scloud.local'),
				('sc1130734_362057c3-0287-4802-97b9-2afd547f1437', 'sql-pg-ns23-6.foss.scloud.local'),
				('kskp_118c5f06-addb-414b-b04d-8e0f6c6acaaf', 'sql-pg-ns23-5.foss.scloud.local'),
				('kskp_11e4adb3-bd56-460a-924d-32961f9bd9ee', 'sql-pg-ns23-5.foss.scloud.local'),
				('kskp_c7d022ab-4911-4e96-939d-f68dd7e2c52a', 'sql-pg-ns23-5.foss.scloud.local'),
				('sc0920970_03d9bda7-7ec1-4e0c-8daa-bcd44191a273', 'sql-pg-ns23-5.foss.scloud.local'),
				('naklejkaru_3debc792-fd20-410c-9c54-41457c77ee7c', 'sql-pg-ns23-16.foss.scloud.local'),
				('sc45626_22a54c2e-2e78-4602-b46c-76f145043c30', 'sql-pg-ns19-9.foss.scloud.local'),
				('finistl_65c5e612-1b73-455e-9dea-c6e47c3da7de', 'sql-pg-ns19-8.foss.scloud.local'),
				('infogetfilterru_7ed606ba-7621-4556-94e6-3cedeae7b53c', 'sql-pg-ns19-8.foss.scloud.local'),
				('kobzevaoksana0512ya_f36023fe-490d-41a1-b703-a3509dc607d2', 'sql-pg-ns19-8.foss.scloud.local'),
				('prodm_d81cd370-b3fc-4470-b05c-97d096d3d4c2', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc0306357_f86450c6-2bee-4395-8e49-0ac280f28664', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc105965_999fa531-0489-4dfb-93f6-49906635f6f4', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc115319_e9b88d24-4b3e-480a-8006-98907d923167', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc15876_c8b8678d-6bf7-4817-8e09-b9fa69038d92', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc17231_597ba79f-c49f-4a00-a050-da274280450c', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc17231_fe27f10a-d207-4465-aa6d-100e88218e61', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc33311_85ce7eb3-4db9-4a5f-90cd-5d4bb3eddd6f', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc43086_2dfbe851-3d15-4d24-b1b2-6c5fb03177e4', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc43086_ed8a04ef-fb96-4d5f-a671-75356583213c', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc79828_1b193e1e-292f-4796-94c5-b261c4c49e57', 'sql-pg-ns19-8.foss.scloud.local'),
				('ubksvet_bdc37bf3-9161-4a8e-94ee-7336a88dafc7', 'sql-pg-ns19-8.foss.scloud.local'),
				('ubksvet_e71d7bae-62b4-435b-8b1d-65717e79efb2', 'sql-pg-ns19-8.foss.scloud.local'),
				('userscloud11533_40bf6c98-948a-4eb1-b655-b6f26e8d4927', 'sql-pg-ns19-8.foss.scloud.local'),
				('sc0209129_fc0e011b-7350-4208-8241-60edb516c321', 'sql-pg-ns19-10.foss.scloud.local'),
				('sc16890_base009', 'sql-pg-ns13-2.foss.scloud.local'),
				('PashkevichS_apub15001', 'sql-pg-ns10-1.foss.scloud.local'),
				('OOOmcb_base002', 'sql-pg-ns8-1.foss.scloud.local'),
				('TradeUnionAPK_apub19001', 'sql-pg-ns7-5.foss.scloud.local'),
				('sc0411247_base012', 'sql-pg-ns12-2.foss.scloud.local'),
				('18AnodPl_apub36001', 'sql-pg-ns9-4.foss.scloud.local'),
				('Medicine_base02', 'sql-pg-ns17-3.foss.scloud.local'),
				('Eteron1_apub35001', 'sql-pg-ns15-2.foss.scloud.local'),
				('UslaminaAV_20f78f99-1511-4219-8165-c3a1ce36c481', 'sql-pg-ns12-2.foss.scloud.local'),
				('Intur_base01', 'sql-pg-ns2-3.foss.scloud.local'),
				('DonShtinBuh1_base002', 'sql-pg-ns2-3.foss.scloud.local'),
				('sc0404376_apub31004', 'sql-pg-ns12-2.foss.scloud.local'),
				('21Malyh35_base001', 'sql-pg-ns3-3.foss.scloud.local'),
				('UslaminaAV_apub15001', 'sql-pg-ns12-3.foss.scloud.local'),
				('UserScloud9903_base002', 'sql-pg-ns13-3.foss.scloud.local'),
				('OOOCAT_base01', 'sql-pg-ns2-6.foss.scloud.local'),
				('TRAST777_base02', 'sql-pg-ns19-1.foss.scloud.local'),
				('GenTeh1_apub35004', 'sql-pg-ns12-4.foss.scloud.local'),
				('SSK_apub19001', 'sql-pg-ns15-2.foss.scloud.local'),
				('UserScloud2326_base003', 'sql-pg-ns2-5.foss.scloud.local'),
				('Snekhouse_apub13001', 'sql-pg-ns7-2.foss.scloud.local'),
				('STROIT_base005', 'sql-pg-ns13-3.foss.scloud.local'),
				('Red18av1_apub14001', 'sql-pg-ns8-3.foss.scloud.local'),
				('sc0511286_base003', 'sql-pg-ns12-2.foss.scloud.local'),
				('TdProm_base001', 'sql-pg-ns3-3.foss.scloud.local'),
				('sc0717163_base003', 'sql-pg-ns12-2.foss.scloud.local'),
				('Fakt_apub35005', 'sql-pg-ns13-3.foss.scloud.local'),
				('Tservis2020_base002', 'sql-pg-ns4-2.foss.scloud.local'),
				('UslaminaAV_base001', 'sql-pg-ns12-4.foss.scloud.local'),
				('TREID_base002', 'sql-pg-ns12-4.foss.scloud.local'),
				('PTadm_base01', 'sql-pg-ns19-3.foss.scloud.local'),
				('Skid_base001', 'sql-pg-ns14-1.foss.scloud.local'),
				('sc0501613_base004', 'sql-pg-ns12-2.foss.scloud.local'),
				('KrasEverest_base002', 'sql-pg-ns5-1.foss.scloud.local'),
				('sc0912856_base002', 'sql-pg-ns12-2.foss.scloud.local'),
				('GenTeh1_apub35005', 'sql-pg-ns12-4.foss.scloud.local'),
				('UserScloud10237_base004', 'sql-pg-ns15-4.foss.scloud.local'),
				('Vitj2004_base001', 'sql-pg-ns10-4.foss.scloud.local'),
				('TatianaVagina_apub19001', 'sql-pg-ns15-4.foss.scloud.local'),
				('BKalandarov_apub16001', 'sql-pg-ns9-2.foss.scloud.local'),
				('19Forfor_apub36001', 'sql-pg-ns9-4.foss.scloud.local'),
				('UserScloud4474_base004', 'sql-pg-ns7-2.foss.scloud.local'),
				('Sistema_base017', 'sql-pg-ns11-4.foss.scloud.local'),
				('HAIZENBERG_apub35002', 'sql-pg-ns10-3.foss.scloud.local'),
				('MorDor_apub12001', 'sql-pg-ns6-1.foss.scloud.local'),
				('SobolevAV_base002', 'sql-pg-ns15-4.foss.scloud.local'),
				('21Raduga_apub36002', 'sql-pg-ns12-4.foss.scloud.local'),
				('IgmaKargo_apub13005', 'sql-pg-ns8-1.foss.scloud.local'),
				('ipGEM_apub34001', 'sql-pg-ns10-3.foss.scloud.local'),
				('13Rosres_apub12001', 'sql-pg-ns7-1.foss.scloud.local'),
				('Uniday_base002', 'sql-pg-ns18-2.foss.scloud.local'),
				('OPTK_apub11001', 'sql-pg-ns11-2.foss.scloud.local'),
				('PMClinic_base006', 'sql-pg-ns4-1.foss.scloud.local'),
				('Elkom_base001', 'sql-pg-ns18-3.foss.scloud.local'),
				('DoktorAnna_base003', 'sql-pg-ns2-4.foss.scloud.local'),
				('TPDZR2022_base002', 'sql-pg-ns18-2.foss.scloud.local'),
				('agroleonS_apub15001', 'sql-pg-ns10-1.foss.scloud.local'),
				('Selyanov_base001', 'sql-pg-ns17-1.foss.scloud.local'),
				('HotLot_base001', 'sql-pg-ns6-3.foss.scloud.local'),
				('Drive777_apub35004', 'sql-pg-ns8-5.foss.scloud.local'),
				('agroleonS_apub001', 'sql-pg-ns10-3.foss.scloud.local'),
				('ElenaTortik39ru_base02', 'sql-pg-ns2-2.foss.scloud.local'),
				('D2Alt_base003', 'sql-pg-ns12-3.foss.scloud.local'),
				('GreyShop_apub11001', 'sql-pg-ns11-3.foss.scloud.local'),
				('KaryapinaOE_base001', 'sql-pg-ns7-5.foss.scloud.local'),
				('KFTZAP_base002', 'sql-pg-ns5-2.foss.scloud.local'),
				('Favorit2020_apub35004', 'sql-pg-ns10-4.foss.scloud.local'),
				('TREID_base004', 'sql-pg-ns12-4.foss.scloud.local'),
				('dari10Sh_base006', 'sql-pg-ns11-3.foss.scloud.local'),
				('DDavorota1_apub13001', 'sql-pg-ns11-2.foss.scloud.local'),
				('19ItaliKA_base02', 'sql-pg-ns1-3.foss.scloud.local'),
				('ONMED_apub16001', 'sql-pg-ns8-3.foss.scloud.local'),
				('BKalandarov_apub16002', 'sql-pg-ns9-1.foss.scloud.local'),
				('Drive777_apub12001', 'sql-pg-ns8-3.foss.scloud.local'),
				('PTadm_base02', 'sql-pg-ns19-1.foss.scloud.local'),
				('OOOSEMT_base001', 'sql-pg-ns18-2.foss.scloud.local'),
				('sc0710541_apub30001', 'sql-pg-ns12-2.foss.scloud.local'),
				('MTPuser1_base002', 'sql-pg-ns2-3.foss.scloud.local'),
				('19ItaliKA_base04', 'sql-pg-ns1-3.foss.scloud.local'),
				('PiterStroy19_apub33001', 'sql-pg-ns8-6.foss.scloud.local'),
				('sc0810749_apub15001', 'sql-pg-ns12-2.foss.scloud.local'),
				('19Kat46_base02', 'sql-pg-ns2-6.foss.scloud.local'),
				('ARTTECH1_base001', 'sql-pg-ns8-3.foss.scloud.local'),
				('21Raduga_apub36003', 'sql-pg-ns12-4.foss.scloud.local'),
				('20Radial_base003', 'sql-pg-ns2-3.foss.scloud.local'),
				('IgmaKargo_apub13003', 'sql-pg-ns8-2.foss.scloud.local'),
				('Drive777_apub35005', 'sql-pg-ns8-5.foss.scloud.local'),
				('EreminA_apub35002', 'sql-pg-ns7-2.foss.scloud.local'),
				('Interfurnitura_base001', 'sql-pg-ns18-1.foss.scloud.local'),
				('ComfWay_base001', 'sql-pg-ns11-2.foss.scloud.local'),
				('Benzin98_apub36001', 'sql-pg-ns9-3.foss.scloud.local'),
				('18AnodPl_apub36002', 'sql-pg-ns9-4.foss.scloud.local'),
				('18Prestig_apub12001', 'sql-pg-ns7-3.foss.scloud.local'),
				('VRR7801356072_apub19001', 'sql-pg-ns17-1.foss.scloud.local'),
				('GenTeh1_apub35007', 'sql-pg-ns12-4.foss.scloud.local'),
				('MasloPolis_base02', 'sql-pg-ns1-3.foss.scloud.local'),
				('Apk16ru_base007', 'sql-pg-ns2-4.foss.scloud.local'),
				('AKZ_base002', 'sql-pg-ns8-1.foss.scloud.local'),
				('VashStil_base006', 'sql-pg-ns13-1.foss.scloud.local'),
				('sc121845_base003', 'sql-pg-ns12-2.foss.scloud.local'),
				('ITK01_apub34001', 'sql-pg-ns10-3.foss.scloud.local'),
				('naoKGF1_base002', 'sql-pg-ns4-2.foss.scloud.local'),
				('SMIT2020_apub20002', 'sql-pg-ns12-2.foss.scloud.local'),
				('SzForma_base001', 'sql-pg-ns4-3.foss.scloud.local'),
				('UserPac_base003', 'sql-pg-ns2-3.foss.scloud.local'),
				('21Raduga_apub36004', 'sql-pg-ns12-4.foss.scloud.local'),
				('UserScloud2326_base02', 'sql-pg-ns2-1.foss.scloud.local'),
				('Favorit2020_apub35003', 'sql-pg-ns10-1.foss.scloud.local'),
				('Sibcons_apub20002', 'sql-pg-ns9-2.foss.scloud.local'),
				('UserScloud2161_apub16001', 'sql-pg-ns8-1.foss.scloud.local'),
				('Art1C_base001', 'sql-pg-ns18-2.foss.scloud.local'),
				('PsArd_base05', 'sql-pg-ns2-1.foss.scloud.local'),
				('LISTRA_base003', 'sql-pg-ns14-3.foss.scloud.local'),
				('Vecby_apub11002', 'sql-pg-ns9-3.foss.scloud.local'),
				('GenTeh1_apub35002', 'sql-pg-ns12-4.foss.scloud.local'),
				('GenTeh1_07272a6b-b879-4891-8cec-719867905ad1', 'sql-pg-ns12-2.foss.scloud.local'),
				('PsArd_base01', 'sql-pg-ns2-3.foss.scloud.local'),
				('20MCKMastrer_base001', 'sql-pg-ns5-2.foss.scloud.local'),
				('Stexpertiza_apub19004', 'sql-pg-ns7-5.foss.scloud.local'),
				('Orton_apub14002', 'sql-pg-ns7-3.foss.scloud.local'),
				('DynamicsFinance_apub35004', 'sql-pg-ns13-4.foss.scloud.local'),
				('ShevchenkoA_base001', 'sql-pg-ns4-1.foss.scloud.local'),
				('MeyBag_apub11002', 'sql-pg-ns9-3.foss.scloud.local'),
				('Mywhitesecret_base001', 'sql-pg-ns17-2.foss.scloud.local'),
				('Belakos_base002', 'sql-pg-ns5-3.foss.scloud.local'),
				('IPMisharevVS_base01', 'sql-pg-ns2-1.foss.scloud.local'),
				('sc1125716_882f0f7a-02d1-49bf-ac77-767ad763f113', 'sql-pg-ns12-2.foss.scloud.local'),
				('Bashtrenlem_apub36001', 'sql-pg-ns5-2.foss.scloud.local'),
				('sc0710180_base002', 'sql-pg-ns12-2.foss.scloud.local'),
				('UserScloud3790_base03', 'sql-pg-ns2-3.foss.scloud.local'),
				('1OrionOVK_base02', 'sql-pg-ns2-5.foss.scloud.local'),
				('TKALMAZ_base002', 'sql-pg-ns11-2.foss.scloud.local'),
				('Kargoline_apub34001', 'sql-pg-ns7-5.foss.scloud.local'),
				('43oooButuz_base01', 'sql-pg-ns2-1.foss.scloud.local'),
				('UserScloud10464_apub15001', 'sql-pg-ns9-4.foss.scloud.local'),
				('RAIDO_apub33001', 'sql-pg-ns9-4.foss.scloud.local'),
				('Rebrova_apub33002', 'sql-pg-ns13-5.foss.scloud.local'),
				('43oooRossa_base03', 'sql-pg-ns13-5.foss.scloud.local'),
				('Avdeev_base005', 'sql-pg-ns9-2.foss.scloud.local'),
				('UslaminaAV_apub19006', 'sql-pg-ns12-4.foss.scloud.local'),
				('SFRR_apub20001', 'sql-pg-ns5-1.foss.scloud.local'),
				('Tehekspertiza_apub11001', 'sql-pg-ns9-3.foss.scloud.local'),
				('Mayak2020_base003', 'sql-pg-ns10-3.foss.scloud.local'),
				('tsgB43_apub19002', 'sql-pg-ns11-4.foss.scloud.local'),
				('Apk16ru_base01', 'sql-pg-ns2-3.foss.scloud.local'),
				('Artemoore_base005', 'sql-pg-ns3-3.foss.scloud.local'),
				('TREID_base006', 'sql-pg-ns12-4.foss.scloud.local'),
				('Rebrova_apub33003', 'sql-pg-ns13-3.foss.scloud.local'),
				('sc1121195_base002', 'sql-pg-ns12-2.foss.scloud.local'),
				('Favorit2020_apub35001', 'sql-pg-ns10-3.foss.scloud.local'),
				('Praktis_base003', 'sql-pg-ns2-3.foss.scloud.local'),
				('sc0515616_cedc49b4-2d44-41f4-9fd1-50dfde5809e8', 'sql-pg-ns12-2.foss.scloud.local'),
				('sc0704816_base004', 'sql-pg-ns12-2.foss.scloud.local'),
				('ShevchenkoA_base004', 'sql-pg-ns4-2.foss.scloud.local'),
				('Tokmakova_base001', 'sql-pg-ns18-1.foss.scloud.local'),
				('UserScloud10636_base003', 'sql-pg-ns1-5.foss.scloud.local'),
				('MeyBag_apub11001', 'sql-pg-ns9-1.foss.scloud.local'),
				('Sansanta4_apub11001', 'sql-pg-ns9-2.foss.scloud.local')
			) as ib(name, db_server_current) 
		loop
			rows_count = rows_count + 1;
			result_json = public.update_infobase_app_db_server(rec.name, null, rec.db_server_current);
			if (result_json::jsonb->'code')::int = 4302 then
				raise notice 'Updated row of table "Infobases" name: %; database_server: %.', rec.name, rec.db_server_current;
			else
				raise warning 'Error updating row of table "Infobases" name: %; database_server: %. Reason: %.', rec.name, 
					rec.db_server_current, result_json::json -> 'details';
			end if;
		end loop;
		raise notice 'Total updated: % row(s) of table "Infobases"', rows_count;

		raise info '';
		raise info '================';
		raise info 'Success.';
	exception 
		when others then
			raise exception 'Error: %', sqlerrm;
	end 
	$$;