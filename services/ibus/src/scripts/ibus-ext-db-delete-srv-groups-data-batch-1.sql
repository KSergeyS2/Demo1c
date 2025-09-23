do 
	$$
	declare
		ns_id_100 int;
		ns_number_100 int = 100;
		ns_number_777 int = 777;
		srv_type_id int;
		srv_type_arr int[] = array[server_type('database_server'), server_type('application_server')];
		update_srv_group_id int;
		delete_srv_group_id int;
		srv_group_name varchar(100);
		stage_number int = 0;
		rows_count int = 0;
		rec record;
	begin
		raise info 'Update summary:';
		raise info '================';

		select id into ns_id_100 from public.namespaces where number = ns_number_100;
		if ns_id_100 is null then 
			insert into public.namespaces (id, number, comment) values (default, ns_number_100, null) 
			returning id into ns_id_100;
		end if;

		foreach srv_type_id in array srv_type_arr loop
			stage_number = stage_number + 1;

			update_srv_group_id = null;
			select id into update_srv_group_id from public.server_groups 
			where group_type = srv_type_id and namespace = ns_id_100 order by id limit 1;

			delete_srv_group_id = null;
			select id into delete_srv_group_id from public.server_groups 
			where group_type = srv_type_id and namespace = ns_id_100 order by id limit 1 offset 1;

			if delete_srv_group_id is not null then
				if update_srv_group_id is null then
					update_srv_group_id = delete_srv_group_id;
					delete_srv_group_id = null;
				else
					create temp table server_updates as 
					with updated_rows as (
						update public.servers set server_group = update_srv_group_id where server_group = delete_srv_group_id
						returning id, name)
					select * from updated_rows order by id, name;

					select count(*) into rows_count from server_updates;
					raise info '';
					raise notice '%.1. Updated % rows of table "servers". Column "server_group id": % ==> %', stage_number, 
						rows_count, delete_srv_group_id, update_srv_group_id;
					raise info '--------------------------------------------------';
					for rec in select * from server_updates loop
						raise notice 'Updated row of table "servers" id: %; name: %.', rec.id, rec.name;
					end loop;
					drop table if exists server_updates;
				end if;
			end if;

			if delete_srv_group_id is not null then
				select count(*) into rows_count from public.servers where server_group = delete_srv_group_id;
				if rows_count = 0 then
					create temp table server_groups_deleted as 
					with deleted_rows as (
						delete from public.server_groups where id = delete_srv_group_id returning id, name)
					select * from deleted_rows order by id, name;
					
					select count(*) into rows_count from server_groups_deleted;
					raise info '';
					raise notice '%.2. Deleted % rows from table "server_groups"', stage_number, rows_count;
					raise info '--------------------------------------------------';
					for rec in select * from server_groups_deleted loop
						raise notice 'Deleted row "server_groups" id: %; name: %.', rec.id, rec.name;
					end loop;
					drop table if exists server_groups_deleted;
				else
					raise info '';
					raise warning '%.2. Rows not deleted from table "server_groups", % server(s) are in "server_group id" %', 
						stage_number, rows_count, delete_srv_group_id;
					raise info '--------------------------------------------------';
					for rec in select id, name from public.servers where server_group = delete_srv_group_id loop
						raise notice 'Row of table "servers" id: %; name: %.', rec.id, rec.name;
					end loop;
				end if;
			end if;

			if update_srv_group_id is not null then
				srv_group_name = null;
				select name into srv_group_name from public.server_groups 
				where id = update_srv_group_id and name ilike concat('%-srv-group-ns-', ns_number_777);
				if srv_group_name is not null then
					create temp table server_groups_updates as 
					with updated_rows as (
						update public.server_groups set name = replace(srv_group_name, concat('-srv-group-ns-', ns_number_777), 
							concat('-srv-group-ns-', ns_number_100))
						where id = update_srv_group_id returning id, name)
					select * from updated_rows order by id, name;

					select count(*) into rows_count from server_groups_updates;
					raise info '';
					raise notice '%.3. Updated % rows of table "server_groups"', stage_number, rows_count;
					raise info '--------------------------------------------------';
					for rec in select * from server_groups_updates loop
						raise notice 'Updated row of table "servers" id: %; name: % ==> %.', rec.id, srv_group_name, rec.name;
					end loop;
					drop table if exists server_groups_updates;
				end if;
			end if;
		end loop;

		raise info '';
		raise info '================';
		raise info 'Success.';
	exception 
		when others then
			raise exception 'Error: %', sqlerrm;
	end 
	$$;