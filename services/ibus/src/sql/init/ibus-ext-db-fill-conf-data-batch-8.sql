-------------------------------------------------------------------
-- Configuration versions --
-------------------------------------------------------------------

DO 
$$declare
	conf_name varchar(100);
	conf_desc varchar(100);
	conf_vendor varchar(200);
	last_ver int;
	conf_id int;
	branch_id int;
begin

	-- 1.RetailPharmacy
	conf_name = 'РозницаАптека';
	conf_desc = 'Розница 8. Аптека, редакция 3.0';
	conf_vendor = 'Фирма "1С-Рарус"';

	select conf.id into conf_id from public.configurations as conf where conf.name = conf_desc;
	if not found then
		insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
			(default, conf_name, conf_desc, true, default, conf_vendor) 
			returning id into conf_id;
		
		insert into public.version_branches (id, name, configuration, is_available) values 
			(default, format('%s, основная ветка', conf_desc), conf_id, true) 
			returning id into branch_id;

		insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
			update_priority) values (default, branch_id, '3', '0', '12', '89', true, 0) 
			returning id into last_ver;

		insert into public.latest_versions_of_configurations (configuration, version) values 
			(conf_id, last_ver);

		insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
		
		insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
			update_priority) values 
				(default, branch_id, '3', '0', '12', '81', true, 0),
				(default, branch_id, '3', '0', '11', '169', true, 0),
				(default, branch_id, '3', '0', '11', '161', true, 0),
				(default, branch_id, '3', '0', '11', '142', true, 0),
				(default, branch_id, '3', '0', '11', '135', true, 0),
				(default, branch_id, '3', '0', '11', '119', true, 0),
				(default, branch_id, '3', '0', '11', '103', true, 0),
				(default, branch_id, '3', '0', '10', '235', true, 0),
				(default, branch_id, '3', '0', '10', '225', true, 0),
				(default, branch_id, '3', '0', '10', '210', true, 0),
				(default, branch_id, '3', '0', '10', '178', true, 0),
				(default, branch_id, '3', '0', '10', '172', true, 0),
				(default, branch_id, '3', '0', '10', '149', true, 0),
				(default, branch_id, '3', '0', '10', '143', true, 0),
				(default, branch_id, '3', '0', '10', '126', true, 0),
				(default, branch_id, '3', '0', '9', '191', true, 0),
				(default, branch_id, '3', '0', '9', '163', true, 0),
				(default, branch_id, '3', '0', '9', '150', true, 0),
				(default, branch_id, '3', '0', '9', '136', true, 0),
				(default, branch_id, '3', '0', '9', '123', true, 0),
				(default, branch_id, '3', '0', '9', '105', true, 0),
				(default, branch_id, '3', '0', '8', '109', true, 0),
				(default, branch_id, '3', '0', '8', '91', true, 0),
				(default, branch_id, '3', '0', '8', '73', true, 0),
				(default, branch_id, '3', '0', '8', '58', true, 0),
				(default, branch_id, '3', '0', '8', '40', true, 0),
				(default, branch_id, '3', '0', '7', '122', true, 0),
				(default, branch_id, '3', '0', '7', '113', true, 0),
				(default, branch_id, '3', '0', '7', '95', true, 0),
				(default, branch_id, '3', '0', '6', '210', true, 0),
				(default, branch_id, '3', '0', '6', '200', true, 0),
				(default, branch_id, '3', '0', '6', '172', true, 0),
				(default, branch_id, '3', '0', '6', '171', true, 0),
				(default, branch_id, '3', '0', '6', '160', true, 0),
				(default, branch_id, '3', '0', '6', '145', true, 0),
				(default, branch_id, '3', '0', '6', '126', true, 0),
				(default, branch_id, '3', '0', '6', '100', true, 0),
				(default, branch_id, '3', '0', '5', '211', true, 0),
				(default, branch_id, '3', '0', '5', '199', true, 0),
				(default, branch_id, '3', '0', '5', '191', true, 0),
				(default, branch_id, '3', '0', '5', '183', true, 0),
				(default, branch_id, '3', '0', '5', '164', true, 0),
				(default, branch_id, '3', '0', '5', '145', true, 0),
				(default, branch_id, '3', '0', '5', '132', true, 0),
				(default, branch_id, '3', '0', '4', '145', true, 0),
				(default, branch_id, '3', '0', '4', '144', true, 0),
				(default, branch_id, '3', '0', '4', '128', true, 0),
				(default, branch_id, '3', '0', '4', '117', true, 0),
				(default, branch_id, '3', '0', '4', '88', true, 0),
				(default, branch_id, '3', '0', '4', '65', true, 0),
				(default, branch_id, '3', '0', '3', '169', true, 0),
				(default, branch_id, '3', '0', '2', '215', true, 0);
	end if;
end$$;