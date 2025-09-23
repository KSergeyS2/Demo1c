do $$
declare
	conf_desc varchar(100) = 'Розница. Аптека, редакция 3.0';
	deleted_row_count int = 0;
	rec record;
begin

	raise info 'Delete summary:';
	raise info '================';

	-- Find "configurations"
	create temp table found_configurations on commit drop as 
	select configurations.id as configuration_id from public.configurations as configurations 
	where configurations.name = conf_desc;

	-- Find "infobases"
	create temp table found_infobases on commit drop as 
	select infobases.id as infobase_id from public.infobases as infobases inner join found_configurations as found_conf 
		on infobases.configuration = found_conf.configuration_id;

	-- 1. Delete "subscriptions"
	create temp table deleted_subscriptions on commit drop as 
	with deleted_rows as (
		delete from public.subscriptions as sub using found_infobases as found_ib where sub.infobase = found_ib.infobase_id
		returning sub.id as sub_id, sub.site_id as sub_site_id, sub.client as client_id, sub.infobase as infobase_id)
	select * from deleted_rows order by sub_id, sub_site_id;
	
	select count(*) into deleted_row_count from deleted_subscriptions;
	raise info '';
	raise notice '1. Deleted % rows from table "subscriptions"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_subscriptions loop
		raise notice 'Deleted row "subscription" id: %; site_id: %; client id: %; infobase id: %.', rec.sub_id, 
			rec.sub_site_id, rec.client_id, rec.infobase_id;
	end loop;

	-- 2. Delete "infobases"
	create temp table deleted_infobases on commit drop as 
	with deleted_rows as (
		delete from public.infobases as ib using found_infobases as found_ib where ib.id = found_ib.infobase_id
		returning ib.id as infobase_id, ib.name as infobase_name, ib.client as client_id, 
			ib.configuration as configuration_id, ib.version as version_id, ib.application_server as application_server_id, 
			ib.database_server as database_server_id)
	select * from deleted_rows order by client_id, configuration_id, infobase_name;
	
	select count(*) into deleted_row_count from deleted_infobases;
	raise info '';
	raise notice '2. Deleted % rows from table "infobases"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_infobases loop
		raise notice 'Deleted row "infobases" id: %; name: %; client id: %; configuration id: %; version id: %; 
			application server id: %; database server id: %.', rec.infobase_id, rec.infobase_name, rec.client_id, 
				rec.configuration_id, rec.version_id, rec.application_server_id, rec.database_server_id;
	end loop;

	-- 3. Delete "latest_versions_of_configurations"
	create temp table deleted_latest_ver_configurations on commit drop as 
	with deleted_rows as (
		delete from public.latest_versions_of_configurations as lvc using found_configurations as found_conf 
		where lvc.configuration = found_conf.configuration_id
		returning lvc.configuration as configuration_id, lvc.version as conf_ver_id)
	select * from deleted_rows order by configuration_id, conf_ver_id;
	
	select count(*) into deleted_row_count from deleted_latest_ver_configurations;
	raise info '';
	raise notice '3. Deleted % rows from table "latest_versions_of_configurations"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_latest_ver_configurations loop
		raise notice 'Deleted row "latest_versions_of_configurations" configuration id: %; version id: %.', 
			rec.configuration_id, rec.conf_ver_id;
	end loop;

	-- 4. Delete "latest_versions_of_branches"
	create temp table deleted_latest_ver_branches on commit drop as 
	with deleted_rows as (
		delete from public.latest_versions_of_branches as lvb 
		using public.version_branches as branches, found_configurations as found_conf
		where lvb.branch = branches.id and branches.configuration = found_conf.configuration_id
		returning lvb.branch as branch_id, lvb.version as conf_ver_id)
	select * from deleted_rows order by branch_id, conf_ver_id;
	
	select count(*) into deleted_row_count from deleted_latest_ver_branches;
	raise info '';
	raise notice '4. Deleted % rows from table "latest_versions_of_branches"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_latest_ver_branches loop
		raise notice 'Deleted row "latest_versions_of_branches" branch id: %; version id: %.', rec.branch_id, 
			rec.conf_ver_id;
	end loop;

	-- 5. Delete "configuration_versions"
	create temp table deleted_configuration_versions on commit drop as 
	with deleted_rows as (
		delete from public.configuration_versions as cv using deleted_latest_ver_branches as del_latest_vb
		where cv.branch = del_latest_vb.branch_id
		returning cv.id as conf_version_id, cv.branch as branch_id, cv.full_version_sort_key as full_version_sort_key, 
			format('%s.%s.%s.%s', cv.release, cv.subrelease, cv.version, cv.build) as full_version)
	select * from deleted_rows order by branch_id, full_version_sort_key;
	
	select count(*) into deleted_row_count from deleted_configuration_versions;
	raise info '';
	raise notice '5. Deleted % rows from table "configuration_versions"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_configuration_versions loop
		raise notice 'Deleted row "configuration_versions" id: %; branch id: %; full version: %.', rec.conf_version_id, 
			rec.branch_id, rec.full_version;
	end loop;

	-- 6. Delete "version_branches"
	create temp table deleted_ver_branches on commit drop as 
	with deleted_rows as (
		delete from public.version_branches as vb using deleted_latest_ver_branches as del_latest_vb
		where vb.id = del_latest_vb.branch_id
		returning vb.id as branch_id, vb.name as branch_name, vb.configuration as configuration_id)
	select * from deleted_rows order by branch_name, configuration_id;
	
	select count(*) into deleted_row_count from deleted_ver_branches;
	raise info '';
	raise notice '6. Deleted % rows from table "version_branches"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_ver_branches loop
		raise notice 'Deleted row "version_branches" id: %; name: %; configuration id: %.', rec.branch_id, rec.branch_name,
			rec.configuration_id;
	end loop;

	-- 7. Delete "configurations"
	create temp table deleted_configurations on commit drop as 
	with deleted_rows as (
		delete from public.configurations as conf using found_configurations as found_conf 
		where conf.id = found_conf.configuration_id
		returning conf.id as configuration_id, conf.name as configuration_name, 
			conf.internal_name as configuration_int_name, conf.vendor as configuration_vendor)
	select * from deleted_rows order by configuration_int_name, configuration_name, configuration_vendor;
	
	select count(*) into deleted_row_count from deleted_configurations;
	raise info '';
	raise notice '7. Deleted % rows from table "configurations"', deleted_row_count;
	raise info '--------------------------------------------------';
	for rec in select * from deleted_configurations loop
		raise notice 'Deleted row "configurations" id: %; name: %; internal name: %; vendor: %.', rec.configuration_id, 
			rec.configuration_name, rec.configuration_int_name, rec.configuration_vendor;
	end loop;

	raise info '================';
	raise info 'Success.';

exception when others then
	raise exception 'Error: %', sqlerrm;

end $$;