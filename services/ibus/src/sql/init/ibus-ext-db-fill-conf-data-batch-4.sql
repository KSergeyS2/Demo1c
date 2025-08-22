DO 
$$declare
  branch_id int;
  last_version int;
  conf_id int;
begin
	insert into public.configurations (id, internal_name, name, is_available, update_priority) values 
		(default, 'ФитнесКлуб_КОРП', 'Фитнес клуб КОРП, редакция 4.0', true, default) 
		returning id into conf_id;
	insert into public.version_branches (id, name, configuration, is_available) values 
		(default, 'Фитнес клуб 4.0 КОРП, основная ветка', conf_id, true) 
		returning id into branch_id;

	insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
		update_priority) values (default, branch_id, '4', '0', '51', '1', true, 0) returning id into last_version;
	insert into public.latest_versions_of_configurations (configuration, version) values 
		(conf_id, last_version);
	insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_version);

	insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
		update_priority) values
		(default, branch_id, '4', '0', '50', '1', true, 0),
		(default, branch_id, '4', '0', '49', '1', true, 0),
		(default, branch_id, '4', '0', '48', '1', true, 0),
		(default, branch_id, '4', '0', '47', '2', true, 0),
		(default, branch_id, '4', '0', '47', '1', true, 0),
		(default, branch_id, '4', '0', '46', '1', true, 0),
		(default, branch_id, '4', '0', '45', '1', true, 0),
		(default, branch_id, '4', '0', '44', '1', true, 0),
		(default, branch_id, '4', '0', '43', '1', true, 0),
		(default, branch_id, '4', '0', '42', '2', true, 0),
		(default, branch_id, '4', '0', '41', '1', true, 0),
		(default, branch_id, '4', '0', '40', '1', true, 0),
		(default, branch_id, '4', '0', '39', '1', true, 0),
		(default, branch_id, '4', '0', '38', '2', true, 0),
		(default, branch_id, '4', '0', '38', '1', true, 0),
		(default, branch_id, '4', '0', '37', '1', true, 0),
		(default, branch_id, '4', '0', '36', '1', true, 0),
		(default, branch_id, '4', '0', '35', '1', true, 0),
		(default, branch_id, '4', '0', '34', '1', true, 0),
		(default, branch_id, '4', '0', '33', '1', true, 0),
		(default, branch_id, '4', '0', '32', '1', true, 0),
		(default, branch_id, '4', '0', '31', '2', true, 0),
		(default, branch_id, '4', '0', '31', '1', true, 0),
		(default, branch_id, '4', '0', '30', '1', true, 0),
		(default, branch_id, '4', '0', '29', '2', true, 0),
		(default, branch_id, '4', '0', '28', '3', true, 0),
		(default, branch_id, '4', '0', '28', '1', true, 0),
		(default, branch_id, '4', '0', '26', '1', true, 0),
		(default, branch_id, '4', '0', '25', '1', true, 0),
		(default, branch_id, '4', '0', '24', '1', true, 0),
		(default, branch_id, '4', '0', '23', '1', true, 0),
		(default, branch_id, '4', '0', '22', '1', true, 0),
		(default, branch_id, '4', '0', '21', '1', true, 0),
		(default, branch_id, '4', '0', '20', '1', true, 0),
		(default, branch_id, '4', '0', '19', '2', true, 0),
		(default, branch_id, '4', '0', '18', '1', true, 0),
		(default, branch_id, '4', '0', '17', '2', true, 0),
		(default, branch_id, '4', '0', '16', '9', true, 0),
		(default, branch_id, '4', '0', '15', '1', true, 0),
		(default, branch_id, '4', '0', '14', '15', true, 0),
		(default, branch_id, '4', '0', '13', '5', true, 0),
		(default, branch_id, '4', '0', '12', '4', true, 0),
		(default, branch_id, '4', '0', '11', '12', true, 0),
		(default, branch_id, '4', '0', '10', '5', true, 0),
		(default, branch_id, '4', '0', '9', '3', true, 0),
		(default, branch_id, '4', '0', '8', '5', true, 0),
		(default, branch_id, '4', '0', '7', '6', true, 0),
		(default, branch_id, '4', '0', '6', '11', true, 0),
		(default, branch_id, '4', '0', '5', '7', true, 0),
		(default, branch_id, '4', '0', '4', '1', true, 0),
		(default, branch_id, '4', '0', '3', '9', true, 0),
		(default, branch_id, '4', '0', '2', '5', true, 0),
		(default, branch_id, '4', '0', '1', '63', true, 0);
end$$;