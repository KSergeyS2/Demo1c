--------------------------------------------------
-- internal functions
--------------------------------------------------
create or replace function public.get_application_version()
	returns text
	language 'plpgsql'
	as $body$
		begin
			return jsonb_pretty(jsonb_build_object(
				'version_string', '1.1.2.1',
				'release', 1,
				'subrelease', 1,
				'version', 2,
				'build', 1
			));
		end;
	$body$;

create or replace function public.server_type(
		in type_name varchar(50))
	returns integer
	language 'plpgsql'
	as $body$
		declare
			type_id integer;
		begin
			select types.id into type_id from public.server_types as types where types.name = type_name;
			return type_id;
		end;
	$body$;

create or replace function public.default_update_thread_limit(
		in type_id integer)
	returns integer
	language 'plpgsql'
	as $body$
		declare
			thread_limit smallint;
		begin
			select types.default_update_thread_limit 
			into thread_limit 
			from public.server_types as types 
			where types.id = type_id;

			return thread_limit;
		end;
	$body$;

create or replace function public.create_server(
		in_server_name varchar(100),
		in_server_type integer,
		in_update_thread_limit smallint = null,
		in_is_available boolean = true,
		in_update_priority integer = 0)
	returns public.servers
	language 'plpgsql'
	as $body$
		declare
			res public.servers%rowtype;
		begin
			in_server_name = lower(in_server_name);
			if in_update_thread_limit is null then
				in_update_thread_limit = default_update_thread_limit(in_server_type);
			end if;

			insert into public.servers (id, name, server_type, update_thread_limit, is_available, update_priority, owner) 
			values (default, in_server_name, in_server_type, in_update_thread_limit, 
				in_is_available, in_update_priority, null) returning * into res;

			return res;
		end;
	$body$;

create or replace function public.setting_value(
		in s_name setting)
	returns public.settings
	language 'plpgsql'
	as $body$
		declare
			res public.settings%rowtype;
		begin
			select * into res from public.settings as settings where settings.name = s_name;
			return res;
		end;
	$body$;

create or replace function public.event_type(
		in type_name varchar(100))
	returns integer
	language 'plpgsql'
	as $body$
		declare
			type_id integer;
		begin
			select types.id into type_id from public.event_types as types where types.name = type_name;
			return type_id;
		end;
	$body$;

create or replace function public.terminate_failed_task(
		in_infobase int,
		in_task int,
		in_event_timestamp timestamp,
		in_description varchar,
		in_error_code int,
		in_error_description varchar,
		stage_id uuid = null,
		step_id uuid = null)
	returns void
	language 'plpgsql'
	as $body$
		declare
			timeout_till timestamp;
			stored_current_increment interval;
			current_increment interval;
			next_increment interval;
			timeout_start interval;
			timeout_max interval;
			timeout_multiplier int;
		begin
			insert into public.update_history_errors (infobase, task, date, description, error_code, error_description,
			error_stage, error_step) values (in_infobase, in_task, in_event_timestamp, in_description, in_error_code,
			in_error_description, stage_id, step_id);

			select backoff_next_increment into stored_current_increment from public.infobases where id = in_infobase;

			select value_inval into timeout_max from public.setting_value('backoff_timeout_max_value');
			select value_i into timeout_multiplier from public.setting_value('backoff_timeout_multiplier');

			if stored_current_increment is not null then
				current_increment = stored_current_increment;
			else
				select value_inval into current_increment from public.setting_value('backoff_timeout_start_value');
			end if;

			next_increment = least(current_increment * timeout_multiplier, timeout_max);
			timeout_till = current_timestamp + current_increment;

			update public.infobases set error_count = error_count + 1, backoff_till = timeout_till, 
				backoff_next_increment = next_increment where id = in_infobase;
			update public.tasks set has_failed = true where id = in_task;
			delete from public.tasks_in_progress where id = in_task;
		end;
	$body$;

-- TODO: после полного перехода на API v2 перенести код в функцию public.update_infobase_app_db_server()
create or replace function public.update_infobase_app_db_server_by_ib_id(
		in_ib_id int = null,
		in_new_app_server_name varchar(100) = null,
		in_new_db_server_name varchar(100) = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			app_srv_type int;
			db_srv_type int;
			server_id int;
			app_srv_id int;
			db_srv_id int;
			new_app_srv_ns_id int;
			old_app_srv_ns_id int;
			new_db_srv_ns_id int;
			old_db_srv_ns_id int;
			new_app_srv_ns_exclude_matching boolean;
			old_app_srv_ns_exclude_matching boolean;
			new_db_srv_ns_exclude_matching boolean;
			old_db_srv_ns_exclude_matching boolean;
		begin
			if in_ib_id is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Can''t find infobase, id is empty',
					'inner_error', null,
					'result', empty_array));
			end if;

			in_new_app_server_name = lower(in_new_app_server_name);
			in_new_db_server_name = lower(in_new_db_server_name);

			if in_new_app_server_name is null and in_new_db_server_name is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'At least one server should be specified',
					'inner_error', null,
					'result', empty_array));
			end if;
			app_srv_type = server_type('application_server');
			db_srv_type = server_type('database_server');

			if in_new_app_server_name is not null then 
				select s.id, ns.id, ns.exclude_from_ns_matching
				into app_srv_id, new_app_srv_ns_id, new_app_srv_ns_exclude_matching
				from public.servers as s
					inner join public.server_groups as g on s.server_group = g.id and s.server_type = app_srv_type
					inner join public.namespaces as ns on g.namespace = ns.id
				where s.name = in_new_app_server_name;

				if not found then
					return jsonb_pretty(jsonb_build_object(
						'code', 2204, -- НеНайденоОшибка
						'details', 'Application server not found', 
						'inner_error', null,
						'result', empty_array));
				end if;
			end if;

			if in_new_db_server_name is not null then 
				select s.id, ns.id, ns.exclude_from_ns_matching
				into db_srv_id, new_db_srv_ns_id, new_db_srv_ns_exclude_matching
				from public.servers as s
					inner join public.server_groups as g on s.server_group = g.id and s.server_type = db_srv_type
					inner join public.namespaces as ns on g.namespace = ns.id 
				where s.name = in_new_db_server_name;
				
				if not found then
					return jsonb_pretty(jsonb_build_object(
						'code', 2204, -- НеНайденоОшибка
						'details', 'Database server not found', 
						'inner_error', null,
						'result', empty_array));
				end if;
			end if;

			if in_new_app_server_name is null or in_new_db_server_name is null then
				select appns.id, dbns.id, appns.exclude_from_ns_matching, dbns.exclude_from_ns_matching
				into old_app_srv_ns_id, old_db_srv_ns_id, old_app_srv_ns_exclude_matching, old_db_srv_ns_exclude_matching
				from public.infobases as ib
					inner join public.servers as apps on ib.application_server = apps.id
					inner join public.servers as dbs on ib.database_server = dbs.id
					inner join public.server_groups as appsg on apps.server_group = appsg.id and apps.server_type = app_srv_type
					inner join public.namespaces as appns on appsg.namespace = appns.id
					inner join public.server_groups as dbsg on dbs.server_group = dbsg.id and dbs.server_type = db_srv_type
					inner join public.namespaces as dbns on dbsg.namespace = dbns.id
				where ib.id = in_ib_id;
			end if;

			if in_new_app_server_name is not null and in_new_db_server_name is not null then
				if (new_app_srv_ns_exclude_matching <> true and new_db_srv_ns_exclude_matching <> true 
					and new_app_srv_ns_id <> new_db_srv_ns_id) then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'The application server and the database server of an infobase must be in the same namespace',
						'inner_error', null,
						'result', empty_array));
				end if;

				update public.infobases 
				set application_server = app_srv_id, database_server = db_srv_id 
				where id = in_ib_id;
			elseif in_new_app_server_name is not null then
				if (new_app_srv_ns_exclude_matching <> true and old_db_srv_ns_exclude_matching <> true 
					and new_app_srv_ns_id <> old_db_srv_ns_id) then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'The application server and the database server of an infobase must be in the same namespace',
						'inner_error', null,
						'result', empty_array));
				end if;

				update public.infobases set application_server = app_srv_id where id = in_ib_id;
			elseif in_new_db_server_name is not null then
				if (new_db_srv_ns_exclude_matching <> true and old_app_srv_ns_exclude_matching <> true 
					and new_db_srv_ns_id <> old_app_srv_ns_id) then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'The application server and the database server of an infobase must be in the same namespace',
						'inner_error', null,
						'result', empty_array));
				end if;
				update public.infobases set database_server = db_srv_id where id = in_ib_id;
			end if;

			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', format('Can''t find infobase id %L', in_ib_id),
					'inner_error', null,
					'result', empty_array));
			end if;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, -- Обновлено
				'details', null, 
				'inner_error', null,
				'result', empty_array));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

--------------------------------------------------
-- API functions
--------------------------------------------------
create or replace function public.create_server_ext(
		in_server_name varchar(100),
		in_server_type varchar,
		in_server_group_id int = null,
		in_update_thread_limit int = null,
		in_is_available boolean = true,
		in_update_priority int = 0,
		in_owner int = null
		)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			s_type int;
			res record;
		begin
			in_server_name = lower(in_server_name);
			s_type = server_type(in_server_type);

			if in_update_thread_limit is null then
				in_update_thread_limit = default_update_thread_limit(s_type);
			end if;

			insert into public.servers (
				id, name, server_type, update_thread_limit, is_available, update_priority, owner, server_group)
			values (
				default, in_server_name, s_type, in_update_thread_limit, in_is_available, in_update_priority, in_owner,
				in_server_group_id) 
			returning * into res;

			return jsonb_pretty(jsonb_build_object(
				'code', 4301, -- Создано
				'details', null, 
				'inner_error', null,
				'result', row_to_json(res)));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.update_server(
		in_server_id int,
		in_update_thread_limit int = null, 
		in_is_available boolean = null,
		in_update_priority int = null,
		in_owner int = null,
		in_server_group_id int = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			query_text text = null;
			set_text text = '';
		begin
			if in_update_thread_limit is null and in_is_available is null and in_update_priority is null 
			and in_owner is null and in_server_group_id is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'No columns to update',
					'result', null));
			end if;

			if in_update_thread_limit is not null then 
				set_text = concat(set_text, ', update_thread_limit = ', in_update_thread_limit);
			end if;

			if in_is_available is not null then 
				set_text = concat(set_text, ', is_available = ', in_is_available::varchar);
			end if;

			if in_update_priority is not null then 
				set_text = concat(set_text, ', update_priority = ', in_update_priority);
			end if;

			if in_owner is not null then 
				if in_owner = 0 then 
					set_text = concat(set_text, ', owner = null');
				else
					set_text = concat(set_text, ', owner = ',  in_owner);
				end if;
			end if;

			if in_server_group_id is not null then 
				set_text = concat(set_text, ', server_group = ', in_server_group_id);
			end if;
			
			set_text = trim(leading ', ' from set_text);
			query_text = format('update public.servers set %s where id = %s', set_text, in_server_id);
			execute query_text;

			return jsonb_pretty(jsonb_build_object(
				'code', 4302, -- Обновлено
				'details', null, 
				'inner_error', null,
				'result', null));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.update_server_type(
		in_id int, 
		in_default_update_thread_limit int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
		begin
			update public.server_types set default_update_thread_limit = in_default_update_thread_limit where id = in_id;
			return jsonb_pretty(jsonb_build_object(
				'code', 4302, -- Обновлено
				'details', null, 
				'inner_error', null,
				'result', null));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.get_setting(
		in_name varchar)
	returns text
	language 'plpgsql'
	as $body$
		declare
			code smallint;
			error_message varchar = null;
			result varchar = null;
			setting_name setting = in_name::setting;
			res public.settings%rowtype;
		begin
			select * into res from public.settings as settings where settings.name = setting_name;
			
			if not found then
				code = 2204; -- НеНайденоОшибка
				return json_build_object('code', code, 'details', error_message, 'result', result);
			end if;

			code = 4300; -- УспешноеВыполнение
			if res.value_type = 0 then -- boolean
				return json_build_object('code', code, 'details', error_message, 'result', res.value_b);
			elseif res.value_type = 1 then -- integer
				return json_build_object('code', code, 'details', error_message, 'result', res.value_i);
			elseif res.value_type = 2 then -- interval
				return json_build_object('code', code, 'details', error_message, 'result', res.value_inval);
			end if;
		exception 
			when others then    
				get stacked diagnostics error_message = message_text;
				code = 2130; -- НеизвестнаяОшибкаСерверСУБД
				return json_build_object('code', code, 'details', error_message, 'result', result);
		end;
	$body$;

create or replace function public.set_setting(
		in_name varchar, 
		in_val_boolean boolean = null, 
		in_val_integer int = null, 
		in_val_interval varchar = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			setting_name setting = null;
			interval_value interval;
			value_count int = 0;
			existing_value_type int;
		begin
			begin 
				setting_name = in_name::setting;
			exception 
				when others then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'Unrecognised setting name',
						'inner_error', null,
						'result', null));
			end;

			if in_val_boolean is not null then
				value_count = value_count + 1;
			end if;
			if in_val_integer is not null then
				value_count = value_count + 1;
			end if;
			if in_val_interval is not null then
				value_count = value_count + 1;
				begin 
					interval_value = in_val_interval::interval;
				exception 
					when others then
						return jsonb_pretty(jsonb_build_object(
							'code', 2200, -- НекорректныйЗапрос
							'details', format('Not an interval: %s', in_val_interval),
							'inner_error', null,
							'result', null));
				end;
			end if;

			if value_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'No setting value provided',
					'inner_error', null,
					'result', null));
			elseif value_count > 1 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'More than one setting value provided',
					'inner_error', null,
					'result', null));
			end if;

			select value_type into existing_value_type from public.settings where name = setting_name;
			if existing_value_type is not null then
				if existing_value_type <> 0 and in_val_boolean is not null then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'Setting value type mismatch',
						'inner_error', null,
						'result', null));
				elseif existing_value_type <> 1 and in_val_integer is not null then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'Setting value type mismatch',
						'inner_error', null,
						'result', null));
				elseif existing_value_type <> 2 and in_val_interval is not null then
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'Setting value type mismatch',
						'inner_error', null,
						'result', null));
				end if;
			end if;

			if in_val_boolean is not null then
				insert into public.settings (name, value_type, value_b) 
					values (setting_name, 0, in_val_boolean) 
					on conflict (name) do update set value_type = 0, value_b = in_val_boolean;
			elseif in_val_integer is not null then
				insert into public.settings (name, value_type, value_i) 
					values (setting_name, 1, in_val_integer) 
					on conflict (name) do update set value_type = 1, value_i = in_val_integer;
			elseif in_val_interval is not null then
				insert into public.settings (name, value_type, value_inval) 
					values (setting_name, 2, interval_value) 
					on conflict (name) do update set value_type = 2, value_inval = interval_value;
			end if;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, -- УспешноеВыполнение
				'details', null, 
				'inner_error', null,
				'result', null));
		exception 
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.agent_heartbeat(
		in_task_id integer)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin
			-- TODO: rework using INSERT with exception on FK instead of select + insert
			if not exists(select id from public.tasks_in_progress as tip where tip.id = in_task_id) then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', concat('Can''t find task with id ', in_task_id), 
					'inner_error', null,
					'result', empty_array));
			end if;

			insert into public.heartbeat values (in_task_id, current_timestamp);
			return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноеВыполнение
					'details', null, 
					'inner_error', null,
					'result', empty_array));
		exception 
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.update_task_state(
		task_id integer,
		event_timestamp timestamp without time zone,
		in_event_type character varying,
		in_description text,
		in_current_version character varying default null::character varying,
		in_target_version character varying default null::character varying,
		number_of_stages_planned integer default null::integer,
		stage_id uuid default null::uuid,
		step_id uuid default null::uuid,
		in_error_code integer default null::integer,
		in_error_description text default null::text
)
returns text
language 'plpgsql'
cost 100
volatile parallel unsafe
as $body$
declare
		exception_message text;
		exception_sql_state text;
		event_type_id int;
		infobase_id int;
		h_stage_id uuid;
		nothing record;
		version_id int;
		version_parts varchar[];
		l_release smallint;
		l_subrelease smallint;
		l_version smallint;
		l_build smallint;
		l_target_version varchar;
		conf_id int;
begin
		event_type_id := public.event_type(in_event_type);
		if event_type_id is null then
				return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- некорректныйзапрос 
						'details', 'event type not found', 
						'inner_error', null,
						'result', null));
		end if;

		if not exists(select id from public.tasks_in_progress as tip where tip.id = task_id) then
				return jsonb_pretty(jsonb_build_object(
						'code', 2204, -- ненайденоошибка
						'details', concat('can''t find active task with id ', task_id),
						'inner_error', null,
						'result', null));
		end if;

		if in_event_type = 'TaskStart' or in_event_type = 'TaskFinish' then

				insert into public.update_history_task_events 
				(task, event_type, date, description, current_version, target_version, stages_planned) 
				values (task_id, event_type_id, event_timestamp, in_description, in_current_version, 
				in_target_version, number_of_stages_planned);
				
				if in_event_type = 'TaskFinish' then
						-- todo: atomic operation here might be a problem because conf version should be in ibus db, but if
						-- it's not for
						-- some reason then we'll lose info about taskfinish event, deletion from tasks_in_progress and the
						-- task 
						-- will be interrupted later by heartbeat inactivity. might want to do a separate transaction for 
						-- version update and write an internal error if version not found but execute everything else 
						-- regardless.

						delete from public.tasks_in_progress where id = task_id;

						-- todo: use in_current_version instead of in_target_version?
						begin
								version_parts := string_to_array(in_target_version, '.');
								l_release := version_parts[1]::smallint;
								l_subrelease := version_parts[2]::smallint;
								l_version := version_parts[3]::smallint;
								l_build := version_parts[4]::smallint;
						exception 
								when others then
										return jsonb_pretty(jsonb_build_object(
												'code', 2200, -- некорректныйзапрос 
												'details', 'can''t convert target version into numeric', 
												'inner_error', null,
												'result', null));
						end;

						select ib.configuration, ib.id 
						into conf_id, infobase_id 
						from public.tasks as tasks 
						inner join public.infobases as ib on ib.id = tasks.infobase
						where tasks.id = task_id;

						select cv.id 
						into version_id
						from public.configuration_versions as cv
								inner join version_branches as cb on cv.branch = cb.id
								inner join configurations as cf on cb.configuration = cf.id and cf.id = conf_id
						where release = l_release 
								and subrelease = l_subrelease 
								and version = l_version 
								and build = l_build
								and cv.representation = in_target_version;  -- changed: проверка строкового представления

						if not found then
								return jsonb_pretty(jsonb_build_object(
										'code', 2204, -- ненайденоошибка
										'details', concat('can''t find version ', in_target_version),
										'inner_error', null,
										'result', null));
						end if;

						update public.infobases 
						set version = version_id, backoff_till = null, backoff_next_increment = null 
						where id = infobase_id;
				end if;

		elseif in_event_type in ('StageStart', 'StageFinish') then

				if stage_id is null then
						return jsonb_pretty(jsonb_build_object(
								'code', 2200, -- некорректныйзапрос
								'details', 'stage id is required', 
								'inner_error', null,
								'result', null));
				end if;
				select id into h_stage_id from public.update_history_stages where id = stage_id;

				if not found then
						insert into public.update_history_stages (id, task, current_version, target_version)
								values (stage_id, task_id, in_current_version, in_target_version);
				end if;

				insert into public.update_history_stage_events (stage, event_type, date) 
				values (stage_id, event_type_id, event_timestamp);

		elseif in_event_type in ('InfobaseSessionsStartBanOn', 'InfobaseBackup', 'ConfigFileApplication', 
														 'ThinClientStartSSLHandlersActivation', 'InfobaseSessionsStartBanOff') then
				if stage_id is null then
						return jsonb_pretty(jsonb_build_object(
								'code', 2200, -- некорректныйзапрос
								'details', 'stage id is required',
								'inner_error', null, 
								'result', null));
				end if;

				insert into public.update_history_step_events 
						(id, task, event_type, stage, date, description)
				values 
						(step_id, task_id, event_type_id, stage_id, event_timestamp, in_description);

		elseif in_event_type = 'Error' then

				-- todo: this is not an error per se. i should think of a way to work with different codes
				if in_error_code is not null and in_error_code = 101 then -- conf version is up to date

						select ib.configuration, ib.id 
						into conf_id, infobase_id 
						from public.tasks as tasks 
								inner join public.infobases as ib on ib.id = tasks.infobase
						where tasks.id = task_id;

						insert into public.update_history_errors 
								(infobase, task, date, description, error_code, error_description, error_stage, error_step) 
						values 
								(infobase_id, task_id, event_timestamp, in_description, in_error_code, in_error_description, stage_id, step_id);

						delete from public.tasks_in_progress where id = task_id;

						-- todo: atomic operation here might be a problem because conf version should be in ibus db, but if
						-- it's not for
						-- some reason then we'll lose info about this event, deletion from tasks_in_progress and the task 
						-- will be interrupted later by heartbeat inactivity. might want to do a separate transaction for 
						-- version update and write an internal error if version not found but execute everything else
						-- regardless.
						select target_version into l_target_version from public.tasks where id = task_id;
						version_parts := string_to_array(l_target_version, '.');
						l_release := version_parts[1]::smallint;
						l_subrelease := version_parts[2]::smallint;
						l_version := version_parts[3]::smallint;
						l_build := version_parts[4]::smallint;

						select cv.id 
						into version_id
						from public.configuration_versions as cv
								inner join version_branches as cb on cv.branch = cb.id
								inner join configurations as cf on cb.configuration = cf.id and cf.id = conf_id
						where
								release = l_release 
								and subrelease = l_subrelease 
								and version = l_version 
								and build = l_build
								and cv.representation = l_target_version;  -- changed: проверка строкового представления
						
						if not found then
								return jsonb_pretty(jsonb_build_object(
										'code', 2204, -- ненайденоошибка
										'details', concat('can''t update infobase information: can''t find version ', in_target_version),
						   
										'inner_error', null,
										'result', null));
						end if;

						update public.infobases 
						set version = version_id, backoff_till = null, backoff_next_increment = null 
						where id = infobase_id;

				elseif in_error_code is not null and in_error_code in (202, 300, 301, 304, 305, 306) then -- unsubscribe

						select infobase into infobase_id from public.tasks where id = task_id;
						select * into nothing from public.terminate_failed_task(infobase_id, task_id, event_timestamp,
								in_description, in_error_code, in_error_description, stage_id, step_id);
						delete from public.subscriptions where infobase = infobase_id;
						-- todo: add a queue for site exchange. exchange itself shoud be done by the app as a scheduled task.
						-- logs should be written by the service, queue cleared. this db should not store exchange logs or
						-- results.
				else
						select infobase into infobase_id from public.tasks where id = task_id;
						select * into nothing from public.terminate_failed_task(infobase_id, task_id, event_timestamp,      
								in_description, in_error_code, in_error_description, stage_id, step_id);
				end if;
		else
				return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- некорректныйзапрос
						'details', concat('unknown event type: ', in_event_type), 
						'inner_error', null,
						'result', null));
		end if;

		return jsonb_pretty(jsonb_build_object(
				'code', 4300,
				'details', null, 
				'inner_error', null,
				'result', null));
exception
		when others then
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
						'code', 2130, -- неизвестнаяошибкасерверсубд
						'details', null,
						'inner_error', format('sql_state = %s; exception_message = %s;', 
								exception_sql_state, exception_message),
						'result', null));
end;
$body$;

create or replace function public.get_subscriptions(
		in client_sid varchar)
	returns text
	language 'plpgsql'
	as $body$
		declare
			code smallint;
			error_message varchar = null;
			result varchar = null;
			has_data boolean = null;
		begin
			create temp table subscriptions
			on commit drop
			as select 
				ib.name as infobase_name,
				sub.is_active
			from public.subscriptions as sub
				inner join public.clients as cl on sub.client = cl.id and cl.sid = client_sid
				inner join public.infobases as ib on sub.infobase = ib.id;

			select is_active
			into has_data
			from subscriptions
			fetch first 1 rows only;

			if has_data is null then
				code = 4304; -- НеНайденоОК
				return json_build_object('code', code, 'details', error_message, 'result', result);
			end if;

			code = 4300; -- УспешноеВыполнение
			return json_build_object('code', code, 'details', error_message, 'result', (select array_agg(subscriptions) from subscriptions));

		exception
			when others then    
				get stacked diagnostics error_message = message_text;
				code = 2130; -- НеизвестнаяОшибкаСерверСУБД
				return json_build_object('code', code, 'details', error_message, 'result', result);
		end;
	$body$;

create or replace function public.get_subscriptions_filter(
		in_client_sid varchar(60) = null,
		in_external_id uuid = null)
	returns text
	language 'plpgsql'
AS $BODY$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin

			if in_client_sid is not null and in_external_id is not null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2201,
					'details', null, 
					'inner_error', null,
					'result', empty_array));
			end if;
			
			create temp table result_rows on commit drop as 
			with all_rows as not materialized (
				select
					ib.name as infobase_name,
					ib.external_id as ib_id,
					cl.sid as client_id,
					srv_app.name as application_server,
					conf.internal_name as configuration_internal_name,
					conf.name as configuration_name,
					cv.representation as configuration_version,
					case sub.is_active
						when true then 'active'
						when false then 'not_active'
						else 'does_not_exist'
					end as subscription_state,
					to_char(sub.created, 'YYYY-MM-DD HH24:MI:SS') as subscription_created,
					to_char(sub.updated, 'YYYY-MM-DD HH24:MI:SS') as subscription_updated
				from public.infobases as ib
					inner join public.clients as cl on cl.id = ib.client
					left join public.servers as srv_app on srv_app.id = ib.application_server
					left join public.configurations as conf on conf.id = ib.configuration
					left join public.configuration_versions as cv on cv.id = ib.version
					left join public.subscriptions as sub on sub.infobase = ib.id
				)
			select * from all_rows where in_client_sid is null and in_external_id is null
			union all
			select * from all_rows where in_client_sid is not null and all_rows.client_id = in_client_sid
			union all
			select * from all_rows where in_external_id is not null and all_rows.ib_id = in_external_id;

			if exists(select 1 from result_rows limit 1) then
				return jsonb_pretty(jsonb_build_object(
					'code', 4300,
					'details', null, 
					'inner_error', null,
					'result', (select array_agg(result_rows) from result_rows)));
			else 
				return jsonb_pretty(jsonb_build_object(
					'code', 4300,
					'details', null, 
					'inner_error', null,
					'result', empty_array));
			end if;

		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	
$BODY$;

create or replace function public.get_last_update_state_filter(
		in_client_sid varchar(60) = null,
		in_external_id uuid = null,
		in_all_infobases boolean = false)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin

			if in_client_sid is not null and in_external_id is not null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2201,
					'details', null, 
					'inner_error', null,
					'result', empty_array));
			elseif in_client_sid is null and in_external_id is null then
				create temp table result_rows on commit drop as 
				with tasks_last as (
					select distinct on(t.infobase) t.id, t.infobase, t.created, t.has_failed 
					from public.tasks as t order by t.infobase, t.created desc
					), all_rows as not materialized (
					select
						sub.is_active,
						ib.external_id as ib_id,
						case sub.is_active
							when true then 'active'
							when false then 'not_active'
							else 'does_not_exist'
						end as subscription_state,
						tl.created as last_update_date,
						case 
							when tip.id is not null then null
							else not tl.has_failed
						end as last_update_successful
					from public.infobases as ib
						inner join public.clients as cl on cl.id = ib.client
						left join public.subscriptions as sub on sub.infobase = ib.id
						left join tasks_last as tl on tl.infobase = ib.id
						left join public.tasks_in_progress as tip on tip.id = tl.id
					)
				select ib_id, subscription_state, last_update_date, last_update_successful from all_rows 
				where in_all_infobases = true
				union all
				select ib_id, subscription_state, last_update_date, last_update_successful from all_rows 
				where in_all_infobases = false and all_rows.is_active = true;
			else
				create temp table result_rows on commit drop as 
				with ibases as not materialized (
					select ib.id, cl.sid, ib.external_id, sub.is_active
					from public.infobases as ib 
						inner join public.clients as cl on cl.id = ib.client
						left join public.subscriptions as sub on sub.infobase = ib.id
					), all_rows as (
					select * from ibases 
					where in_client_sid is not null and ibases.sid = in_client_sid and in_all_infobases = true
					union all
					select * from ibases 
					where in_client_sid is not null and ibases.sid = in_client_sid and in_all_infobases = false 
						and ibases.is_active = true
					union all
					select * from ibases 
					where in_external_id is not null and ibases.external_id = in_external_id and in_all_infobases = true
					union all
					select * from ibases 
					where in_external_id is not null and ibases.external_id = in_external_id and in_all_infobases = false 
						and ibases.is_active = true
					)
				select distinct on(ib.id)
					ib.external_id as ib_id,
					case ib.is_active
						when true then 'active'
						when false then 'not_active'
						else 'does_not_exist'
					end as subscription_state,
					to_char(tl.created, 'YYYY-MM-DD HH24:MI:SS') as last_update_date,
					case 
						when tip.id is not null then null
						else not tl.has_failed
					end as last_update_successful
				from all_rows as ib
					left join public.tasks as tl on tl.infobase = ib.id
					left join public.tasks_in_progress as tip on tip.id = tl.id
				order by 
					ib.id, tl.created desc;
			end if;

			if exists(select 1 from result_rows limit 1) then
				return jsonb_pretty(jsonb_build_object(
					'code', 4300,
					'details', null, 
					'inner_error', null,
					'result', (select array_agg(result_rows) from result_rows)));
			else 
				return jsonb_pretty(jsonb_build_object(
					'code', 4300,
					'details', null, 
					'inner_error', null,
					'result', empty_array));
			end if;

		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.get_update_history(
		in_external_id uuid)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			code smallint;
			ib_id int = null;
			history_date timestamp = null;
		begin
			select ib.id into ib_id 
			from public.infobases as ib 
				inner join public.subscriptions as sub on ib.external_id = in_external_id and ib.id = sub.infobase;

			if ib_id is null then
				code = 2206; -- ВладелецНеСуществует
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'Subscription not found', 'result', null));
			end if;

			create temp table history on commit drop as
			select
				to_char(date, 'YYYY-MM-DD HH24:MI:SS') as timestamp,
				task,
				et.name as event_type,
				description,
				current_version,
				taskev.target_version,
				stages_planned,
				null::uuid as stage,
				null::uuid as step,
				null::integer as infobase,
				null::integer as error_code,
				null as error_description
			from public.update_history_task_events as taskev
				inner join public.event_types as et on taskev.event_type = et.id
				inner join public.tasks as tasks on taskev.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				to_char(date, 'YYYY-MM-DD HH24:MI:SS'), 
				task, 
				'Error', 
				description, 
				null, 
				null, 
				null, 
				error_stage, 
				error_step, 
				errors.infobase, 
				error_code, 
				error_description
			from public.update_history_errors as errors
			where errors.infobase = ib_id
			order by timestamp asc;
			
			select timestamp
			into history_date
			from history
			fetch first 1 rows only;

			if history_date is null then
				code = 4304; -- НеНайденоОК
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'No update history', 'result', null));
			end if;

			code = 4300; -- УспешноеВыполнение
			return jsonb_pretty(jsonb_build_object(
			'code', code, 'details', null, 'result', (select array_agg(history) from history)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.get_update_history_full(
		in_external_id uuid)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			code smallint;
			ib_id int = null;
			history_date timestamp = null;
		begin
			select ib.id into ib_id
			from public.infobases as ib 
				inner join public.subscriptions as sub on ib.external_id = in_external_id and ib.id = sub.infobase;

			if ib_id is null then
				code = 2206; -- ВладелецНеСуществует
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'Subscription not found', 'result', null));
			end if;

			create temp table history on commit drop as
			select 
				to_char(taskev.date, 'YYYY-MM-DD HH24:MI:SS') as timestamp,
				taskev.task,
				et.name as event_type,
				taskev.description,
				taskev.current_version,
				taskev.target_version,
				taskev.stages_planned,
				null::uuid as stage,
				null::uuid as step,
				null::integer as infobase,
				null::integer as error_code,
				null as error_description
			from public.update_history_task_events as taskev
				inner join public.event_types as et on taskev.event_type = et.id
				inner join public.tasks as tasks on taskev.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				to_char(se.date, 'YYYY-MM-DD HH24:MI:SS'),
				st.task, 
				et.name, 
				case 
					when et.name = 'StageStart' then concat('Запущено обновление на версию ', st.target_version)
					when et.name = 'StageFinish' then concat('Завершено обновление на версию ', st.target_version)
				end, 
				st.current_version, 
				st.target_version, 
				null, 
				se.stage, 
				null, 
				null, 
				null, 
				null
			from public.update_history_stages as st
				left join public.update_history_stage_events as se on st.id = se.stage
				inner join public.event_types as et on se.event_type = et.id
				inner join public.tasks as tasks on st.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				to_char(se.date, 'YYYY-MM-DD HH24:MI:SS'),
				se.task,
				et.name, 
				se.description,
				null,
				null,
				null,
				se.stage,
				se.id,
				null,
				null,
				null 
			from public.update_history_step_events as se inner join public.event_types as et on se.event_type = et.id
				inner join public.tasks as tasks on se.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				to_char(errors.date, 'YYYY-MM-DD HH24:MI:SS'),
				errors.task, 
				'Error', 
				errors.description, 
				null, 
				null, 
				null, 
				errors.error_stage, 
				errors.error_step, 
				errors.infobase, 
				errors.error_code, 
				errors.error_description  
			from public.update_history_errors as errors
			where errors.infobase = ib_id
			order by timestamp asc;

			select timestamp
			into history_date
			from history
			fetch first 1 rows only;

			if history_date is null then
				code = 4304; -- НеНайденоОК
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'No update history', 'result', null));
			end if;
			
			code = 4300; -- УспешноеВыполнение
			return jsonb_pretty(jsonb_build_object(
				'code', code, 'details', null, 'result', (select array_agg(history) from history)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.get_update_history_by_site_id(
		in_site_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			code smallint;
			ib_id int = null;
			history_date timestamp = null;
		begin
			select ib.id 
			into ib_id
			from public.infobases as ib 
			inner join public.subscriptions as sub
				on sub.infobase = ib.id 
				and sub.site_id = in_site_id;

			if ib_id is null then
				code = 2206; -- ВладелецНеСуществует
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'Subscription not found', 'result', null));
			end if;

			create temp table history on commit drop as
			select
				date as timestamp,
				task,
				et.name as event_type,
				description,
				current_version,
				taskev.target_version,
				stages_planned,
				null::uuid as stage,
				null::uuid as step,
				null::integer as infobase,
				null::integer as error_code,
				null as error_description
			from public.update_history_task_events as taskev
				inner join public.event_types as et on taskev.event_type = et.id
				inner join public.tasks as tasks on taskev.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				date, 
				task, 
				'Error', 
				description, 
				null, 
				null, 
				null, 
				error_stage, 
				error_step, 
				errors.infobase, 
				error_code, 
				error_description
			from public.update_history_errors as errors
			where errors.infobase = ib_id
			order by timestamp asc;
			
			select timestamp
			into history_date
			from history
			fetch first 1 rows only;

			if history_date is null then
				code = 4304; -- НеНайденоОК
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'No update history', 'result', null));
			end if;

			code = 4300; -- УспешноеВыполнение
			return jsonb_pretty(jsonb_build_object(
			'code', code, 'details', null, 'result', (select array_agg(history) from history)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.get_update_history_full_by_site_id(
		in_site_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			code smallint;
			ib_id int = null;
			history_date timestamp = null;
		begin
			select ib.id 
			into ib_id
			from public.infobases as ib 
			inner join public.subscriptions as sub
				on sub.infobase = ib.id 
				and sub.site_id = in_site_id;

			if ib_id is null then
				code = 2206; -- ВладелецНеСуществует
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'Subscription not found', 'result', null));
			end if;

			create temp table history on commit drop as
			select 
				taskev.date as timestamp, 
				taskev.task,
				et.name as event_type,
				taskev.description,
				taskev.current_version,
				taskev.target_version,
				taskev.stages_planned,
				null::uuid as stage,
				null::uuid as step,
				null::integer as infobase,
				null::integer as error_code,
				null as error_description
			from public.update_history_task_events as taskev
				inner join public.event_types as et on taskev.event_type = et.id
				inner join public.tasks as tasks on taskev.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				se.date, 
				st.task, 
				et.name, 
				case 
					when et.name = 'StageStart' then concat('Запущено обновление на версию ', st.target_version)
					when et.name = 'StageFinish' then concat('Завершено обновление на версию ', st.target_version)
				end, 
				st.current_version, 
				st.target_version, 
				null, 
				se.stage, 
				null, 
				null, 
				null, 
				null
			from public.update_history_stages as st
				left join public.update_history_stage_events as se on st.id = se.stage
				inner join public.event_types as et on se.event_type = et.id
				inner join public.tasks as tasks on st.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				se.date,
				se.task,
				et.name, 
				se.description,
				null,
				null,
				null,
				se.stage,
				se.id,
				null,
				null,
				null 
			from public.update_history_step_events as se inner join public.event_types as et on se.event_type = et.id
				inner join public.tasks as tasks on se.task = tasks.id and tasks.infobase = ib_id
			union all
			select 
				errors.date, 
				errors.task, 
				'Error', 
				errors.description, 
				null, 
				null, 
				null, 
				errors.error_stage, 
				errors.error_step, 
				errors.infobase, 
				errors.error_code, 
				errors.error_description  
			from public.update_history_errors as errors
			where errors.infobase = ib_id
			order by timestamp asc;

			select timestamp
			into history_date
			from history
			fetch first 1 rows only;

			if history_date is null then
				code = 4304; -- НеНайденоОК
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'No update history', 'result', null));
			end if;
			
			code = 4300; -- УспешноеВыполнение
			return jsonb_pretty(jsonb_build_object(
				'code', code, 'details', null, 'result', (select array_agg(history) from history)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.subscribe(
		in_ib_name varchar, 
		in_client_sid varchar,
		in_conf_internal_name varchar, 
		in_release int, 
		in_subrelease int, 
		in_version int, 
		in_build int, 
		in_app_srv varchar,
		in_db_srv varchar, 
		in_external_id uuid = null, 
		in_vendor text = null, 
		in_conf_name text = null,
		in_site_id int = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			client_id int = null;
			ib_id int = null;
			conf_id int = null;
			version_id int = null;
			version_full varchar(20) = '0.0.0.0';
			app_srv_id int = null;
			db_srv_id int = null;
			srv_type int = null;
			new_subscription record = null;
			conf_count int;
			app_srv_ns_id int;
			db_srv_ns_id int;
			app_srv_ns_exclude_matching boolean;
			db_srv_ns_exclude_matching boolean;
		begin
			in_ib_name = lower(in_ib_name);
			in_app_srv = lower(in_app_srv);
			in_db_srv = lower(in_db_srv);

			select id, client into ib_id, client_id from public.infobases where name = in_ib_name;
			
			select id into client_id from public.clients where sid = in_client_sid;
			if not found then
				insert into public.clients (id, sid) values(default, in_client_sid) returning id into client_id;
			end if;

			-- find configuration by internal name
			create temp table conf_list on commit drop as 
			select id, name, vendor from public.configurations where internal_name = in_conf_internal_name;
				
			select count(*) into conf_count from conf_list;
			if conf_count < 1 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2253, -- КонфигурацияНеНайденаПоИдентификатору
					'details', format('Can''t find configuration with internal name "%s"', in_conf_internal_name),
					'inner_error', null,
					'result', null));
			elseif conf_count > 1 then
				-- find configuration by name
				if in_conf_name is not null then
					create temp table found_configurations on commit drop as 
					select * from conf_list where name = in_conf_name;

					select count(*) into conf_count from found_configurations;
					if conf_count = 1 then
						select id into strict conf_id from found_configurations;
					end if;
				end if;

				-- find configuration by vendor
				if (conf_id is null and in_vendor is not null) then
					if exists (select from information_schema.tables where table_name = 'found_configurations') then
						drop table found_configurations;
					end if;

					create temp table found_configurations on commit drop as 
					select * from conf_list where vendor = in_vendor;

					select count(*) into conf_count from found_configurations;
					if conf_count = 1 then
						select id into strict conf_id from found_configurations;
					end if;
				end if;

				-- find configuration by version and by vendor
				if conf_id is null then
					create temp table found_configurations_by_ver on commit drop as 
					select list.id, list.vendor
					from conf_list as list 
						inner join public.configurations as conf on list.id = conf.id
						inner join public.version_branches as branches on conf.id = branches.configuration
						inner join public.configuration_versions as ver on ver.branch = branches.id
					where ver.release = in_release and ver.subrelease = in_subrelease and ver.version = in_version 
						and ver.build = in_build;

					select count(*) into conf_count from found_configurations_by_ver;
					if conf_count = 1 then
						select id into strict conf_id from found_configurations_by_ver;
					elseif (conf_count > 1 and in_vendor is not null) then
						create temp table found_configurations_by_ver_and_vendor on commit drop as 
						select id from found_configurations_by_ver where vendor = in_vendor;

						select count(*) into conf_count from found_configurations_by_ver_and_vendor;
						if conf_count = 1 then
							select id into strict conf_id from found_configurations_by_ver_and_vendor;
						end if;
					end if;
				end if;
			else
				select id into strict conf_id from conf_list;
			end if;

			if conf_id is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2253, -- КонфигурацияНеНайденаПоИдентификатору
					'details', 'Can''t find configuration by internal name, public name, vendor or version',
					'inner_error', null,
					'result', null));
			end if;

			-- version
			select cv.id, cv.representation --Вместо склейки
			into version_id, version_full
			from public.configuration_versions as cv
				inner join public.version_branches as cb on cv.branch = cb.id
				inner join public.configurations as cf on cb.configuration = cf.id and cf.id = conf_id
			where release = in_release and subrelease = in_subrelease and version = in_version and build = in_build;
				
			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 2254, -- УслугаНеНайденаПоИдентификатору(не найдена версия конфигурации)
					'details', format('Can''t find version %s.%s.%s.%s of configuration "%s"', 
						in_release, in_subrelease, in_version, in_build, in_conf_internal_name),
					'inner_error', null,
					'result', null));
			end if;

			-- app server 
			srv_type = server_type('application_server');
			select s.id, ns.id, ns.exclude_from_ns_matching
			into app_srv_id, app_srv_ns_id, app_srv_ns_exclude_matching
			from public.servers as s
				inner join public.server_groups as g on s.server_group = g.id and s.server_type = srv_type
				inner join public.namespaces as ns on g.namespace = ns.id
			where s.name = in_app_srv;

			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Application server not found', 
					'inner_error', null,
					'result', null));
			end if;

			-- db server 
			srv_type = server_type('database_server');
			select s.id, ns.id, ns.exclude_from_ns_matching
			into db_srv_id, db_srv_ns_id, db_srv_ns_exclude_matching
			from public.servers as s
				inner join public.server_groups as g on s.server_group = g.id and s.server_type = srv_type
				inner join public.namespaces as ns on g.namespace = ns.id
			where s.name = in_db_srv;
			
			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Database server not found', 
					'inner_error', null,
					'result', null));
			end if;

			if (app_srv_ns_exclude_matching <> true and db_srv_ns_exclude_matching <> true 
				and app_srv_ns_id <> db_srv_ns_id) then
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'Application server and database server must be in the same namespace',
					'inner_error', null,
					'result', null));
			end if;

			if ib_id is null then
				insert into public.infobases (
						id, client, name, configuration, version, application_server, database_server, error_count, external_id) 
					values (
						default, client_id, in_ib_name, conf_id, version_id, app_srv_id, db_srv_id, default, in_external_id) 
					returning id into ib_id;
			else
				update public.infobases 
				set configuration = conf_id, version = version_id, application_server = app_srv_id, database_server = db_srv_id 
				where id = ib_id;
			end if;

			insert into subscriptions (id, client, infobase, is_active, created, updated, priority_update_ban_till, site_id)
				values (default, client_id, ib_id, default, current_timestamp, current_timestamp, null, in_site_id) 
				on conflict (infobase) do update set is_active = true, updated = current_timestamp
				returning 
					id, 
					client, 
					infobase, 
					is_active, 
					created as created_ts, 
					updated as updated_ts, 
					to_char(created, 'YYYY-MM-DD HH24:MI:SS') as created, 
					to_char(updated, 'YYYY-MM-DD HH24:MI:SS') as updated, 
					priority_update_ban_till, 
					site_id, 
					in_ib_name as ib_name, 
					version_full as configuration_version 
				into new_subscription;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300,
				'details', null, 
				'inner_error', null,
				'result', row_to_json(new_subscription)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.unsubscribe(
		in_external_id uuid)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			empty_array varchar[] = '{}';
			modified_subscription record = null;
		begin
			update public.subscriptions as sub set is_active = false, updated = current_timestamp 
			from public.infobases as ib where sub.infobase = ib.id and ib.external_id = in_external_id 
			returning 
				sub.id, in_external_id as ib_id, 
				sub.client, 
				sub.infobase, 
				to_char(sub.created, 'YYYY-MM-DD HH24:MI:SS') as created, 
				to_char(sub.updated, 'YYYY-MM-DD HH24:MI:SS') as updated, 
				sub.is_active, 
				sub.priority_update_ban_till 
			into modified_subscription;

			if not found then
			return jsonb_pretty(jsonb_build_object(
				'code', 2204, -- НеНайденоОшибка
				'details', format('Can''t find subscription with external id %L', in_external_id),
				'result', empty_array));
			end if;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300,  --УспешноеВыполнение
				'details', null, 
				'result', array_agg(row_to_json(modified_subscription))));
		exception
			when others then
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
					exception_detail = pg_exception_detail;
			return jsonb_pretty(jsonb_build_object(
				'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
				'details', jsonb_build_object(
					'sql_state', exception_sql_state,
					'exception_message', exception_message,
					'exception_detail', exception_detail),
				'result', empty_array));
		end;
	$body$;

create or replace function public.unsubscribe_by_site_id(
		in_site_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			modified_subscription record = null;
		begin
			update public.subscriptions 
			set is_active = false, updated = current_timestamp where site_id = in_site_id 
			returning * into modified_subscription;

			if not found then
			return jsonb_pretty(jsonb_build_object(
				'code', 2204, -- НеНайденоОшибка
				'details', format('Can''t find subscription with site id %L', in_site_id),
				'result', null));
			end if;

			return jsonb_pretty(jsonb_build_object(
				'code', 4302, -- Обновлено
				'details', null, 
				'result', row_to_json(modified_subscription)));
		exception
			when others then
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
					exception_detail = pg_exception_detail;
			return jsonb_pretty(jsonb_build_object(
				'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
				'details', jsonb_build_object(
					'sql_state', exception_sql_state,
					'exception_message', exception_message,
					'exception_detail', exception_detail),
				'result', null));
		end;
	$body$;

create or replace function public.get_task(
	in_agent_host character varying,
	in_agent_token character varying)
		RETURNS text
		LANGUAGE 'plpgsql'
as $body$
				declare
					exception_message text;
					exception_sql_state text;
					empty_array varchar[] = '{}';
					srv_type integer;
					agent_host_id integer;
					agent_host_thread_limit smallint;
					agent_host_is_available boolean;
					new_server record;
					agent_description record;
					block_all record;
					block_all_is_on boolean;
					agent_host_tasks_in_progress integer;
					priority_update_eligible_period interval;
					chosen_task record;
					created_task record; 
					row_count int;
					-- agent_group_id int;
				begin
					srv_type = server_type('agent_host');

					select id, update_thread_limit, is_available
					into agent_host_id, agent_host_thread_limit, agent_host_is_available
					from public.servers
					where name = in_agent_host and server_type = srv_type;
						
					if not found then
						return jsonb_pretty(jsonb_build_object(
							'code', 2204, -- НеНайденоОшибка
							'details', format('Agent host %s not registered', in_agent_host),
							'inner_error', null,
							'result', empty_array));
					end if;
					
					select id, host, token, agent_group
					into agent_description
					from public.agents
					where host = agent_host_id and token = in_agent_token;

					if not found then
						return jsonb_pretty(jsonb_build_object(
							'code', 2204, -- НеНайденоОшибка
							'details', 'Agent not registered',
							'inner_error', null,
							'result', empty_array));
					end if;

					select * into block_all from public.setting_value('all_servers_are_unavailable_for_updates');
					if block_all is null or block_all.value_b is null then
						block_all_is_on = false;
					else
						block_all_is_on = block_all.value_b;
					end if;

					if block_all_is_on = true then
						return jsonb_pretty(jsonb_build_object(
							'code', 3140, -- ВсеЦелевыеСервераНедоступны
							'details', 'All servers were made unaccessible for updates by an admin', 
							'inner_error', null,
							'result', empty_array));
					end if;

					if agent_host_is_available = false then
						return jsonb_pretty(jsonb_build_object(
							'code', 3141, -- ХостАгентаАвтообновленияИсключенИзДоступных
							'details', format('Agent host %s was made unaccessible by an admin', in_agent_host), 
							'inner_error', null,
							'result', empty_array));
					end if;
					
					select count(*) as count
					into agent_host_tasks_in_progress
					from public.tasks_in_progress as tip
						inner join public.tasks as tasks
							on tip.id = tasks.id and tasks.agent_host = agent_host_id;

					if agent_host_tasks_in_progress is null or agent_host_tasks_in_progress >= agent_host_thread_limit then
						return jsonb_pretty(jsonb_build_object(
							'code', 3142, -- ПревышеноДопустимоеКолвоПотоковНаХостАгента
							'details', format('Agent host %s max parallel updates limit (%s) exceeded',
								in_agent_host, agent_host_thread_limit), 
							'inner_error', null,
							'result', empty_array));
					end if;

					select value_inval 
					into priority_update_eligible_period 
					from public.setting_value('priority_update_eligible_period');

					-- get the set of app servers available to the current agent
					create temp table current_agent_available_app_servers
					on commit drop
					as 
					select s.id
					from public.servers as s
						inner join public.server_groups as sg 
							on s.server_group = sg.id and sg.agent_group = agent_description.agent_group;

					lock table public.infobases in access exclusive mode;
					
					select
						sub.id as sub_id,
						ib.id as ib_id,
						ib.name as ib_name,
						ib.configuration as ib_conf,
						ib.application_server as application_server,
						ib.database_server as database_server,
						case
							when sub.created < (current_timestamp - priority_update_eligible_period) then false
							else true
						end as sub_priority_update,
						app_srv.name as application_server_name,
						db_srv.name as database_server_name,
						conf.name as configuration_name,
						conf.vendor as vendor,
						latest_conf_version_data.representation as latest_conf_ver_representation,
						latest_branch_version_data.is_available as latest_branch_ver_is_available																 
					into
						chosen_task
					from
						public.subscriptions as sub
						inner join public.infobases as ib
							on sub.is_active = true and sub.infobase = ib.id
							and coalesce(ib.backoff_till, '0001-01-01 00:00:00') < current_timestamp
						inner join public.servers as app_srv
							on ib.application_server = app_srv.id and app_srv.is_available = true
						inner join public.servers as db_srv
							on ib.database_server = db_srv.id and db_srv.is_available = true
						left join public.servers as db_hyperv
							on db_srv.owner = db_hyperv.id
						inner join public.configurations as conf
							on ib.configuration = conf.id and conf.is_available = true
						inner join public.latest_versions_of_configurations as latest_conf_version
							on conf.id = latest_conf_version.configuration
						inner join public.configuration_versions as latest_conf_version_data
							on latest_conf_version.version = latest_conf_version_data.id
						inner join public.configuration_versions as versions
							on ib.version = versions.id
							and versions.full_version_sort_key < latest_conf_version_data.full_version_sort_key
						inner join public.version_branches as branches
							on versions.branch = branches.id and branches.is_available = true
						inner join public.latest_versions_of_branches as latest_branch_version
							on latest_branch_version.branch = branches.id
						inner join public.configuration_versions as latest_branch_version_data
							on latest_branch_version.version = latest_branch_version_data.id
						left join (
							select
								infobase,
								max(date) as last_activity
							from 
								public.user_activity
							where
								user_activity.has_user_activity = true
							group by infobase) as u_activity
							on ib.id = u_activity.infobase
						left join public.tasks_in_progress as ib_active_tasks
							on ib.id = ib_active_tasks.infobase
						left join (
							select
								tasks.application_server,
								sum(1) as count
							from public.tasks_in_progress as tip
							inner join public.tasks as tasks
								on tip.id = tasks.id and tasks.has_failed = false
							group by tasks.application_server) as app_srv_active_tasks
							on ib.application_server = app_srv_active_tasks.application_server
						left join (
							select
								tasks.database_server,
								sum(1) as count
							from public.tasks_in_progress as tip
							inner join public.tasks as tasks
								on tip.id = tasks.id and tasks.has_failed = false
							group by tasks.database_server) as db_srv_active_tasks
							on ib.database_server = db_srv_active_tasks.database_server
						left join (
							select
								servers.owner,
								sum(1) as count
							from public.tasks_in_progress as tip
							inner join public.tasks as tasks
								on tip.id = tasks.id
							inner join public.servers as servers
								on tasks.database_server = servers.id
								and servers.owner is not null
							group by servers.owner) as db_hyperv_active_tasks
							on db_srv.owner = db_hyperv_active_tasks.owner
					where
						ib_active_tasks.infobase is null
						and coalesce(app_srv_active_tasks.count, 0) < app_srv.update_thread_limit
						and coalesce(db_srv_active_tasks.count, 0) < db_srv.update_thread_limit
						and coalesce(db_hyperv_active_tasks.count, 0) < coalesce(db_hyperv.update_thread_limit, 1)
						and ib.application_server in (select id from current_agent_available_app_servers)
					order by 
						sub_priority_update desc, app_srv.update_priority desc, db_srv.update_priority desc, 
						conf.update_priority desc, versions.update_priority desc, ib.error_count asc, 
						coalesce(u_activity.last_activity, '0001-01-01') desc;

					if not found then
						return jsonb_pretty(jsonb_build_object(
							'code', 4304, -- НеНайденоОК
							'details', 'No infobases are eligible for updates', 
							'inner_error', null,
							'result', empty_array));
					end if;

					insert into public.tasks (
						id, 
						infobase, 
						agent, 
						created, 
						has_failed, 
						priority_update, 
						target_version, 
						application_server, 
						database_server, 
						agent_host) 
					values (
						default, 
						chosen_task.ib_id, 
						agent_description.id, 
						current_timestamp, 
						default, 
						chosen_task.sub_priority_update, 
						chosen_task.latest_conf_ver_representation, 
						chosen_task.application_server, 
						chosen_task.database_server, 
						agent_host_id) 
					returning * into created_task;

					begin
						insert into public.tasks_in_progress (id, infobase) values (created_task.id, created_task.infobase);
					exception
						when unique_violation then
						get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
						return jsonb_pretty(jsonb_build_object(
							'code', 2144, -- ДублирующееЗаданиеОбновленияИБ
							'details', 'Duplicate task due to concurrent requests. Repeat request to get a correct task.',
							'inner_error', format('sql_state = %s; exception_message = %s;', 
								exception_sql_state, exception_message),
							'result', empty_array));
					end;

					return jsonb_pretty(jsonb_build_object(
						'code', 4301, -- Создано
						'details', null, 
						'inner_error', null,
						'result', json_build_object(
							'task_id', created_task.id, 
							'target_version', created_task.target_version,
							'queryData', row_to_json(chosen_task))));
				exception
					when others then
						get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
						return jsonb_pretty(jsonb_build_object(
							'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
							'details', null,
							'inner_error', format('sql_state = %s; exception_message = %s;', 
								exception_sql_state, exception_message),
							'result', empty_array));
				end;			
$body$;

create or replace function public.create_configuration_version(
	in_branch_id integer,
	in_version_str varchar,
	in_is_is_available boolean default true,
	in_update_priority integer default 0,
	in_is_latest_version boolean default false
)
returns text
language 'plpgsql'
cost 100
volatile parallel unsafe
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	result record;
	version_parts varchar[];
	l_release smallint;
	l_subrelease smallint;
	l_version smallint;
	l_build smallint;
	configuration_id integer;
	is_latest_version boolean;
	final_result json;
	makeLatest  boolean;
begin
	begin
		is_latest_version = false;
		-- проверка существования ветки
		select configuration 
		from public.version_branches 
		where id = in_branch_id into configuration_id;
		
		if not found then 
			return jsonb_pretty(jsonb_build_object(
				'code', 2204, 
				'details', 'branch is not found', 
				'inner_error', null,
				'result', null));      
		end if;

		-- разбор версии
		version_parts := string_to_array(in_version_str, '.');

		if array_length(version_parts, 1) <> 4 then
			return jsonb_pretty(jsonb_build_object(
				'code', 2200, 
				'details', 'invalid version format, expected n.n.n.n', 
				'inner_error', null,
				'result', null));    
		end if;


		perform 1
		from latest_versions_of_configurations as lv
		where lv.configuration = configuration_id;

		if not found or in_is_latest_version = true then 
			
			makeLatest = true; 
			if in_is_is_available = false then 

				return jsonb_pretty(jsonb_build_object(
					'code', 2200, 
					'details', 'An unavailable version cannot be the current one.', 
					'inner_error', null,
					'result', null));    
		
			end if;
		
		end if;

		begin
			l_release := version_parts[1]::smallint;
			l_subrelease := version_parts[2]::smallint;
			l_version := version_parts[3]::smallint;
			l_build := version_parts[4]::smallint;
		exception
			when others then
						return jsonb_pretty(jsonb_build_object(
				'code', 2200, 
				'details', 'version format contains non-numeric parts', 
				'inner_error', null,
				'result', null));    
		end;

		-- вставка новой версии
		insert into public.configuration_versions
			(id, branch, release, subrelease, version, build, representation, is_available, update_priority)
		values
			(default, in_branch_id, l_release, l_subrelease, l_version, l_build, in_version_str, true, 0)
		returning * into result;

		if makeLatest = true then 
			insert into public.latest_versions_of_configurations (configuration, version)  values (configuration_id, result.id) 
			on conflict (configuration) do update set version = result.id;			
			is_latest_version = true;
		end if;

		final_result = (
    		select jsonb_build_object(
        'id', result.id,
        'branch', result.branch, 
        'release', result.release,
        'subrelease', result.subrelease,
        'version', result.version,
        'build', result.build,
        'representation', result.representation,
        'is_available', result.is_available,
        'update_priority', result.update_priority,
        'is_latest_version', is_latest_version
   				 )
		);

		return jsonb_pretty(jsonb_build_object(
			'code', 4300, 
			'details', null, 
			'inner_error', null,
			'result', final_result));

	exception
		when others then
 		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate, exception_detail = pg_exception_detail;
		
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- неизвестнаяошибкасервесубд
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
	end;
end;
$body$;

create or replace function public.delete_configuration_version(in_id integer, in_is_test boolean)
returns text
language plpgsql
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
begin
	
	delete from public.configuration_versions where id = in_id;	
	if not found then
		return jsonb_pretty(jsonb_build_object(
			'code', 2204, 
			'details', 'configuration_version is not found', 
			'inner_error', null,
			'result', null));    
	end if;

	if in_is_test = true then 
		raise exception 'TEST_FK_NOT_EXISTS';
	End if;

	return jsonb_pretty(jsonb_build_object(
		'code', 4300, 
		'details', null, 
		'inner_error', null,
		'result', jsonb_build_object('id', in_id, 'message', 'configuration_version deleted')));

exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;

		 if  exception_sql_state ='23503' then
		 	return jsonb_pretty(jsonb_build_object(
					'code', 2208, 
					'details', 'Cannot delete record: foreign key constraint violation', 
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', jsonb_build_object('id', in_id, 'message', 'configuration_version was not deleted')));
		 
		 elseif in_is_test = true and exception_message  LIKE '%TEST_FK_NOT_EXISTS%' then 
			 	return jsonb_pretty(jsonb_build_object(
					'code', 4300, 
					'details', null, 
					'inner_error', null,
					'result', jsonb_build_object('id', in_id, 'message', 'configuration_version was not deleted')));
		else 
					return jsonb_pretty(jsonb_build_object(
						'code', 2130, -- неизвестнаяошибкасервесубд
						'details', null,
						'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
						'result', null));

		end if;	 
end;
$body$;

	create or replace function public.create_configuration(
	in_internal_name varchar,
	in_name varchar,
	in_vendor varchar,
	in_is_available boolean default true,
	in_update_priority integer default 0
)
returns text
language plpgsql
as $body$
declare
	code smallint;
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	v_id integer;
	result record;
begin
	insert into public.configurations (internal_name, name, vendor, is_available, update_priority)
	values (in_internal_name, in_name, in_vendor, in_is_available, in_update_priority)
	returning * into result;

	return jsonb_pretty(jsonb_build_object(
	'code', 4300, -- Создано
	'details', null, 
	'inner_error', null,
	'result', row_to_json(result)));

exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
				exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
end;
$body$;

create or replace function public.update_configuration(
	in_id integer,
	in_internal_name varchar,
	in_name varchar,
	in_vendor varchar,
	in_is_available boolean,
	in_update_priority integer
)
returns text
language plpgsql
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	exists_flag boolean;
	fk_exists boolean;
	result record;
begin
	select exists(select 1 from public.configurations where id = in_id) into exists_flag;
	if not exists_flag then
		return jsonb_pretty(jsonb_build_object(
		'code', 2204, 
		'details', 'configuration is not found', 
		'inner_error', null,
		'result', null));
	end if;
	
	fk_exists = true;
	-- проверка: попытка удалить в savepoint, чтобы понять, есть ли внешние ссылки
	begin
	
		delete from public.configurations where id = in_id;
		-- удаление прошло — откатываем и разрешаем обновление
		fk_exists = false;
		raise exception 'FK_NOT_EXISTS';

	exception
		when foreign_key_violation then
			-- есть ссылки — откат и возвращаем код использования
			update public.configurations
	 		set  is_available = in_is_available,
		  		 update_priority = in_update_priority
	 		where id = in_id returning * into result;

			return jsonb_pretty(jsonb_build_object(
				'code', 4302, 
				'details', null, 
				'inner_error', null,
				'result', row_to_json(result)));	
		When others then 
			 get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
				exception_detail = pg_exception_detail;
			 if exception_message not LIKE '%FK_NOT_EXISTS%' then 
			 	raise; 
			 end if;	 
	end;

	update public.configurations
	set internal_name = in_internal_name,
		  name = in_name,
		  vendor = in_vendor,
		  is_available = in_is_available,
		  update_priority = in_update_priority
	 where id = in_id returning * into result;	
 
	return jsonb_pretty(jsonb_build_object(
	'code', 4300, 
	'details', null, 
	'inner_error', null,
	'result', row_to_json(result)));
			
exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
end;
$body$;

create or replace function public.delete_configuration(in_id integer)
returns text
language plpgsql
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
begin
	delete from public.configurations where id = in_id;
	if not found then
		return jsonb_pretty(jsonb_build_object(
			'code', 2204, 
			'details', 'configuration is not found', 
			'inner_error', null,
			'result', null));
	end if;

	return jsonb_pretty(jsonb_build_object(
	'code', 4300, 
	'details', null, 
	'inner_error', null,
	'result', jsonb_build_object('id', in_id, 'message', 'Configuration deleted')));

exception
	 when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
end;
$body$;

create or replace function public.create_branch(
	in_configuration integer,
	in_name varchar,
	in_is_available boolean default true
)
returns text
language plpgsql
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	result record;
begin

	insert into public.version_branches (configuration, name, is_available)
	values (in_configuration, in_name, in_is_available)
	returning * into result;

	return jsonb_pretty(jsonb_build_object(
		'code', 4300, 
		'details', null, 
		'inner_error', null,
		'result', row_to_json(result)));

exception
	 when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
end;
$body$;

create or replace function public.update_branch(
	in_id integer,
	in_id_configuration integer,
	in_name varchar,
	in_is_available boolean
)
returns text
language plpgsql
as $body$
declare
	code smallint;
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	exists_flag boolean;
	result record;
begin
	select exists(select 1 from public.version_branches where id = in_id) into exists_flag;
	if not exists_flag then
		return jsonb_pretty(jsonb_build_object(
			'code', 2204, 
			'details', 'branch is not found', 
			'inner_error', null,
			'result', null));    
	end if;

	begin 

		delete from public.version_branches where id = in_id;
		-- удаление прошло — откатываем и разрешаем обновление
		raise exception 'FK_NOT_EXISTS';
	
	exception
		when foreign_key_violation then
			-- есть ссылки — откат и возвращаем код использования
			update public.version_branches
			set is_available = in_is_available
			where id = in_id returning * into result;

			return jsonb_pretty(jsonb_build_object(
				'code', 4302, 
				'details', null, 
				'inner_error', null,
				'result', row_to_json(result)));    
		when others then 
			get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
				exception_detail = pg_exception_detail;
			if exception_message not like '%FK_NOT_EXISTS%' then 
				raise; 
			end if;    
	end;
	
	update public.version_branches
	set name = in_name,
		configuration = in_id_configuration,
		is_available = in_is_available
	where id = in_id returning * into result;    
	
	return jsonb_pretty(jsonb_build_object(
		'code', 4300, 
		'details', null, 
		'inner_error', null,
		'result', row_to_json(result)));
			
exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- неизвестнаяошибкасервесубд
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
end;
$body$;

create or replace function public.delete_branch(in_id integer, in_is_test boolean)
returns text
language plpgsql
as $body$
declare
	code smallint;
	exception_message text;
	exception_sql_state text;
	exception_detail text;
begin
	delete from public.version_branches where id = in_id;
	if not found then
		return jsonb_pretty(jsonb_build_object(
			'code', 2204, 
			'details', 'branch is not found', 
			'inner_error', null,
			'result', null));    
	end if;

	if in_is_test = true then 
		raise exception 'TEST_FK_NOT_EXISTS';
	End if;

	return jsonb_pretty(jsonb_build_object(
		'code', 4300, 
		'details', null, 
		'inner_error', null,
		'result', jsonb_build_object('id', in_id, 'message', 'Configuration deleted')));

exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		 if  exception_sql_state ='23503' then
		 	return jsonb_pretty(jsonb_build_object(
					'code', 2208, 
					'details', 'Cannot delete record: foreign key constraint violation', 
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', jsonb_build_object('id', in_id, 'message', 'configuration_version was not deleted')));
		 
		 elseif in_is_test = true and exception_message  LIKE '%TEST_FK_NOT_EXISTS%' then 
			 	return jsonb_pretty(jsonb_build_object(
					'code', 4300, 
					'details', null, 
					'inner_error', null,
					'result', jsonb_build_object('id', in_id, 'message', 'configuration_version was not deleted')));
		else 
					return jsonb_pretty(jsonb_build_object(
						'code', 2130, -- неизвестнаяошибкасервесубд
						'details', null,
						'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
						'result', null));

		end if;	 
end;
$body$;

create or replace function public.update_configuration_version(
	in_id integer,
	in_version_str varchar,
	in_update_priority   integer,
	in_is_available boolean
)
returns text
language plpgsql
as $body$
declare
	exception_message text;
	exception_sql_state text;
	exception_detail text;
	l_release smallint;
	l_subrelease smallint;
	l_version smallint;
	l_build smallint;
	version_parts varchar[];
	fk_exists boolean;
	result record;
	
begin
	
	perform 1 from public.configuration_versions where id = in_id;
	if not found then
		return jsonb_pretty(jsonb_build_object(
		'code', 2204, 
		'details', 'configuration_version is not found', 
		'inner_error', null,
		'result', null));
	end if;

	
	perform 1 
	from latest_versions_of_configurations as lv 
	where lv.version = in_id;

	if found then 
		if in_is_available = false then 
			return jsonb_pretty(jsonb_build_object(
				'code', 2200, 
				'details', 'An unavailable version cannot be the current one.', 
				'inner_error', null,
				'result', null));    
		end if;
	end if;
	
	fk_exists = true;
	-- проверка: попытка удалить в savepoint, чтобы понять, есть ли внешние ссылки
	begin
	
		delete from public.configuration_versions where id = in_id;
		-- удаление прошло — откатываем и разрешаем обновление
		fk_exists = false;
		raise exception 'FK_NOT_EXISTS';

	exception
		when foreign_key_violation then
			-- есть ссылки — откат и возвращаем код использования
			update public.configuration_versions
	 		set  is_available = in_is_available,
		  		 update_priority = in_update_priority
	 		where id = in_id returning * into result;

			return jsonb_pretty(jsonb_build_object(
				'code', 4302, 
				'details', null, 
				'inner_error', null,
				'result', row_to_json(result)));	
		When others then 
			 get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
				exception_detail = pg_exception_detail;
			 if exception_message not LIKE '%FK_NOT_EXISTS%' then 
			 	raise; 
			 end if;	 
	end;

		version_parts := string_to_array(in_version_str, '.');

		if array_length(version_parts, 1) <> 4 then
			return jsonb_pretty(jsonb_build_object(
				'code', 2200, 
				'details', 'invalid version format, expected n.n.n.n', 
				'inner_error', null,
				'result', null));    
		end if;

		begin
			l_release := version_parts[1]::smallint;
			l_subrelease := version_parts[2]::smallint;
			l_version := version_parts[3]::smallint;
			l_build := version_parts[4]::smallint;
		exception
			when others then
						return jsonb_pretty(jsonb_build_object(
				'code', 2200, 
				'details', 'version format contains non-numeric parts', 
				'inner_error', null,
				'result', null));    
		end;

	update public.configuration_versions
	set release    = l_release,
		  subrelease = l_subrelease,
		  version    = l_version,
			build      = l_build,
			representation  = in_version_str,
		  is_available    = in_is_available,
		  update_priority = in_update_priority
	 where id = in_id returning * into result;	
 
	return jsonb_pretty(jsonb_build_object(
	'code', 4300, 
	'details', null, 
	'inner_error', null,
	'result', row_to_json(result)));
			
exception
	when others then
		get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
			exception_detail = pg_exception_detail;
		return jsonb_pretty(jsonb_build_object(
			'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
			'details', null,
			'inner_error', format('sql_state = %s; exception_message = %s;', 
			exception_sql_state, exception_message),
			'result', null));
end;
$body$;

create or replace function public.get_latest_configuration_version(
	configuration_id integer)
		returns text
		language 'plpgsql'
AS $BODY$
				declare
					code smallint;
					exception_message text;
					exception_sql_state text;
					exception_detail text;
					result record;
				begin
					select
						ver.id as version_id,
						ver.branch as branch_id,
						ver.release as release,
						ver.subrelease as subrelease,
						ver.version as version,
						ver.build as build,
						ver.representation
					into result
					from public.latest_versions_of_configurations as lv 
						inner join public.configuration_versions as ver on ver.id = lv.version
					where lv.configuration = configuration_id;

					if not found then
						code = 2204; -- НеНайденоОшибка
						return jsonb_pretty(jsonb_build_object('code', code, 'details', null, 'result', null));
					end if;

					code = 4300;
					return jsonb_pretty(jsonb_build_object('code', code, 'details', null, 'result', row_to_json(result)));
				exception 
					when others then    
						get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
							exception_detail = pg_exception_detail;
						code = 2130; -- НеизвестнаяОшибкаСерверСУБД
						return jsonb_pretty(jsonb_build_object(
							'code', code, 
							'details', jsonb_build_object(
								'sql_state', exception_sql_state ,
								'exception_message', exception_message ,
								'exception_detail', exception_detail), 
							'result', null));
				end;
			
$BODY$;

create or replace function public.get_task_history(
		start_date timestamp, 
		end_date timestamp) 
	returns table (
		task_id int,
		task_failed boolean,
		created timestamp,
		priority_update boolean,
		infobase_name varchar,
		infobase_internal_id int,
		agent_host varchar,
		application_server varchar,
		database_server varchar,
		error_code int,
		site_id int,
		configuration_version varchar
	)
	language 'plpgsql'
	as $body$
		begin
			return query
			select
				tasks.id as task_id,
				tasks.has_failed as task_failed,
				tasks.created as created,
				tasks.priority_update as priority_update,
				ib.name as infobase_name,
				ib.id as infobase_internal_id,
				srv_ag.name as agent_host,
				srv_app.name as application_server,
				srv_db.name as database_server,
				coalesce(err.error_code, 0) as error_code,
				coalesce(subs.site_id, 0) as site_id,
				representation as configuration_version
			from
				public.tasks as tasks
				inner join public.servers as srv_ag 
					on tasks.agent_host = srv_ag.id
					and tasks.created >= start_date
					and tasks.created <= end_date
				inner join public.servers as srv_app 
					on tasks.application_server = srv_app.id
				inner join public.servers as srv_db 
					on tasks.database_server = srv_db.id
				inner join public.infobases as ib 
					on tasks.infobase = ib.id
				inner join public.configuration_versions as ver 
					on ib.version = ver.id
				left join public.update_history_errors as err 
					on err.task = tasks.id
				left join public.subscriptions as subs 
					on ib.id = subs.infobase;
		end;
	$body$;

create or replace function public.set_latest_configuration_version(
		configuration_id int, 
		version_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			code smallint;
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			result record;
			configuration_version record;
		begin
			
			select ver.id, ver.is_available
			into configuration_version
			from 
				public.configuration_versions as ver
				inner join public.version_branches as br
					on br.id = ver.branch
					and ver.id = version_id
				inner join public.configurations as conf
					on conf.id = br.configuration
					and conf.id = configuration_id;

			if not found then
				code = 2204; -- НеНайденоОшибка
				return jsonb_pretty(jsonb_build_object(
					'code', code, 
					'details', 'Configuration or version not found or version does not belong to specified configuration', 
					'result', null));
			end if;

			if configuration_version.is_available = false then 
				code = 2200; -- НеКорректныйЗапрос
				return jsonb_pretty(jsonb_build_object(
					'code', code, 
					'details', 'An unavailable version cannot be the current one.', 
					'result', null));
			end if;

			insert into public.latest_versions_of_configurations (configuration, version) values (configuration_id, version_id) 
				on conflict (configuration) do update set version = version_id returning * into result;
			code = 4300;
			return jsonb_pretty(jsonb_build_object('code', code, 'details', null, 'result', row_to_json(result)));
		exception 
				when others then    
					get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate,
						exception_detail = pg_exception_detail;
					code = 2130; -- НеизвестнаяОшибкаСерверСУБД
					return jsonb_pretty(jsonb_build_object(
						'code', code, 
						'details', jsonb_build_object('sql_state', exception_sql_state ,'exception_message', exception_message , 
						'exception_detail', exception_detail), 
						'result', null));
	end;
	$body$;

create or replace function public.clear_failed_tasks()
	returns text
	language 'plpgsql'
	as $body$
		declare
			code smallint;
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			time_limit record;
			time_boundary timestamp;
			nothing record;
			has_data int = null;
			dead_task record;
		begin
			select * into time_limit from public.setting_value('heartbeat_absence_time_limit');
			if time_limit is null or time_limit.value_inval is null then
			code = 2204; -- НеНайденоОшибка
			return jsonb_pretty(jsonb_build_object(
				'code', code, 
				'details', 'No value for heartbeat absence time limit is set. Can''t clear failed tasks.', 
				'result', null));
			else
				time_boundary = localtimestamp - time_limit.value_inval;
			end if;

			create temp table failed_tasks
			on commit drop
			as select 
				tip.infobase as infobase,
				tip.id as task,
				max(heartbeat.timestamp) as date
			from public.heartbeat as heartbeat
				inner join public.tasks_in_progress as tip on tip.id = heartbeat.task
			group by tip.infobase, tip.id
			having max(heartbeat.timestamp) < time_boundary
			union all
			select
				tip.infobase,
				tip.id,
				tasks.created
			from public.tasks_in_progress as tip
				left join public.heartbeat as heartbeat on tip.id = heartbeat.task
				inner join public.tasks as tasks on tip.id = tasks.id and tasks.created < time_boundary
			where heartbeat.task is null;

			select infobase
			into has_data
			from failed_tasks
			fetch first 1 rows only;

			if has_data is null then
				code = 4304; -- НеНайденоОК
				return jsonb_pretty(jsonb_build_object('code', code, 'details', 'No tasks without heartbeat', 'result', null));
			end if;

			for dead_task in
			select infobase, task, date
			from failed_tasks
			loop
				select * into nothing 
				from public.terminate_failed_task(
					dead_task.infobase, dead_task.task, localtimestamp, 'Heartbeat timeout', 900, 
					concat('Last heartbeat for task ', dead_task.task, ' was at ', dead_task.date, '. Marking task as failed.'),
					null, null);
			end loop;
			
			code = 4300; --УспешноеВыполнение
			return jsonb_pretty(jsonb_build_object('code', code, 'details', null, 'result', null));
		exception 
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate, 
					exception_detail = pg_exception_detail;
				code = 2130; -- НеизвестнаяОшибкаСерверСУБД
				return jsonb_pretty(jsonb_build_object(
					'code', code,
					'details', jsonb_build_object(
						'sql_state', exception_sql_state ,
						'exception_message', exception_message,
						'exception_detail', exception_detail), 
					'result', null));
		end;
	$body$;

create or replace function public.update_infobase_app_db_server(
		in_external_id uuid,
		in_new_app_server_name varchar(100) = null,
		in_new_db_server_name varchar(100) = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			ib_id int;
		begin
			select id into ib_id from public.infobases where external_id = in_external_id;
			
			return public.update_infobase_app_db_server_by_ib_id(ib_id, in_new_app_server_name, in_new_db_server_name);

		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.update_infobase_app_db_server_by_name(
		in_infobase_name varchar(100), 
		in_new_app_server_name varchar(100) = null,
		in_new_db_server_name varchar(100) = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			ib_id int;
		begin
			select id into ib_id from public.infobases where name = in_infobase_name;
			
			return public.update_infobase_app_db_server_by_ib_id(ib_id, in_new_app_server_name, in_new_db_server_name);
			
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.get_server(
		in_server_name varchar(100), 
		in_server_type varchar(50))
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			found_server record;
		begin
			select 
				id, 
				name, 
				in_server_type as server_type, 
				update_thread_limit, 
				is_available, 
				update_priority, 
				owner,
				server_group
			into found_server 
			from public.servers 
			where 
				name = in_server_name 
				and server_type = server_type(in_server_type);

			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 4304, -- НеНайденоОК
					'details', null,
					'inner_error', null,
					'result', null));
			end if;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, -- УспешноеВыполнение
				'details', null, 
				'inner_error', null,
				'result', row_to_json(found_server)));
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;

create or replace function public.create_agent_group(
		in_group_name varchar(200), 
		in_comment text = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			results record;
		begin
			in_group_name = lower(in_group_name);
			insert into public.agent_groups (id, name, comment) values (default, in_group_name, in_comment) returning * into results;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, --УспешноВыполнено
				'details', null,
				'inner_error', null,
				'result', array_agg(row_to_json(results))));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.update_agent_group(
		in_group_id int, 
		in_group_name varchar(200), 
		in_comment text = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
			results record;
		begin
			update public.agent_groups set name = in_group_name, comment = in_comment where id = in_group_id returning * into results;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Agent group not found',
					'inner_error', format('Agent group with id = %s not found', in_group_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено добавил комментарий к строке
					'details', null,
					'inner_error', null,
					'result', array_agg(row_to_json(results))));
			end if;
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.delete_agent_group(
		in_group_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
		begin
			delete from public.agent_groups where id = in_group_id;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Agent group not found',
					'inner_error', format('Agent group with id = %s not found', in_group_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено
					'details', null,
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when foreign_key_violation then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'The agent group you are trying to delete is referenced by records in other tables',
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.add_agent_to_agent_group(
		in_group_id int, 
		in_agent_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin
			update public.agents set agent_group = in_group_id where id = in_agent_id;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, -- УспешноВыполнено
				'details', null,
				'inner_error', null,
				'result', empty_array));
		exception
			when foreign_key_violation then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'Agent group not found',
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.get_additional_data_for_callback(
		in_task_id integer)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			exception_detail text;
			empty_array varchar[] = '{}';
			result_rec record;
		begin
			select 
				sub.id as sub_id, 
				sub.site_id as site_id,
				ib.name as ib_name, 
				ib.external_id as ib_id_ext, 
				conf.name as conf_desc
			into result_rec
			from public.tasks as tasks
				left join public.subscriptions as sub
					on tasks.infobase = sub.infobase
				left join public.infobases as ib
					on tasks.infobase = ib.id
				left join public.configurations as conf
					on ib.configuration = conf.id
			where tasks.id = in_task_id;
			
			if not found then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204,  -- НеНайденоОшибка
					'details', null, 
					'inner_error', null,
					'result', empty_array));
			else 
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, --УспешноеВыполнение
					'details', null, 
					'inner_error', null,
					'result', json_build_array(row_to_json(result_rec))));
			end if;
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null, 
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.clear_history_tasks()
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			error_record record;
			error_ts timestamp;
			step_record record;
			step_ts timestamp;
			stage_record record;
			stage_ts timestamp;
			task_record record;
			task_ts timestamp;
			local_ts timestamp = localtimestamp;
		begin
			select * into error_record from public.setting_value('update_history_error_storage_period');
			if error_record is null or error_record.value_inval is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204,  -- НеНайденоОшибка
					'details', 'The "update history error storage period" setting value is not set.', 
					'inner_error', null,
					'result', empty_array));
			else
				error_ts = local_ts - error_record.value_inval;
				delete from public.update_history_errors where date < error_ts;
			end if;
			
			select * into step_record from public.setting_value('update_history_step_storage_period');
			if step_record is null or step_record.value_inval is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204,  -- НеНайденоОшибка
					'details', 'The "update history step storage period" setting value is not set.', 
					'inner_error', null,
					'result', empty_array));
			else
				step_ts = local_ts - step_record.value_inval;
				delete from public.update_history_step_events where date < step_ts;
			end if;
			
			select * into stage_record from public.setting_value('update_history_stage_storage_period');
			if stage_record is null or stage_record.value_inval is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204,  -- НеНайденоОшибка
					'details', 'The "update history stage storage period" setting value is not set.', 
					'inner_error', null,
					'result', empty_array));
			else
				stage_ts = local_ts - stage_record.value_inval;
				delete from public.update_history_stages as stages 
				using public.update_history_stage_events as stage_events
				where stages.id = stage_events.stage and stage_events.date < stage_ts;
			end if;
			
			select * into task_record from public.setting_value('update_history_task_storage_period');
			if task_record is null or task_record.value_inval is null then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204,  -- НеНайденоОшибка
					'details', 'The "update history task storage period" setting value is not set.', 
					'inner_error', null,
					'result', empty_array));
			else
				task_ts = local_ts - task_record.value_inval;
				with outdated_tasks as (
					select tasks.id as task_id
					from public.tasks as tasks
					left join public.update_history_task_events as task_events on tasks.id = task_events.task
					group by tasks.id
					having max(greatest(tasks.created, task_events.date)) < task_ts)
				delete from public.tasks as tasks where tasks.id in (select task_id from outdated_tasks);
			end if;
			
			return jsonb_pretty(jsonb_build_object(
				'code', 4300, --УспешноеВыполнение
				'details', null, 
				'inner_error', null,
				'result', empty_array));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null, 
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.delete_subscription_by_site_id(
		in_site_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin
			delete from public.subscriptions where site_id = in_site_id;
			if found then
				return jsonb_pretty(jsonb_build_object(
					'code', 4300,
					'details', 'Subscription deleted successfully', 
					'inner_error', null,
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Subscription not found', 
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when others then    
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.create_agent(
		in_agent_host varchar(100),
		in_agent_token varchar,
		in_group_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			agent_host_id int;
			new_server record;
			srv_type int;
		begin
			in_agent_host = lower(in_agent_host);
			srv_type = server_type('agent_host');
			select id
			into agent_host_id
			from public.servers
			where name = in_agent_host and server_type = srv_type;
				
			if not found then
				select * into new_server from public.create_server(in_agent_host, srv_type);
				agent_host_id = new_server.id;
			end if;
			
			begin
				insert into public.agents (id, host, token, agent_group) 
				values (default, agent_host_id, in_agent_token, in_group_id);
			exception
				when unique_violation then
					get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
					return jsonb_pretty(jsonb_build_object(
						'code', 2200, -- НекорректныйЗапрос
						'details', 'Token not unique or the specified agent host has a different token',
						'inner_error', format('sql_state = %s; exception_message = %s;', 
							exception_sql_state, exception_message),
						'result', empty_array));
			end;

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, --УспешноВыполнено
				'details', null,
				'inner_error', null,
				'result', empty_array));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.create_server_group(
		in_group_name varchar(200), 
		in_group_type varchar(50),
		in_namespace_id int,
		in_agent_group_id int = null,
		in_comment text = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			server_type int;
		begin
			in_group_name = lower(in_group_name);
			server_type = server_type(in_group_type);
			insert into public.server_groups (id, name, group_type, namespace, agent_group, comment) 
			values (default, in_group_name, server_type, in_namespace_id, in_agent_group_id, in_comment);

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, --УспешноВыполнено
				'details', null,
				'inner_error', null,
				'result', empty_array));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.update_server_group(
		in_group_id int, 
		in_group_name varchar(200), 
		in_agent_group_id int = null,
		in_comment text = null)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
		begin
			update public.server_groups set name = in_group_name, agent_group = in_agent_group_id,
				comment = in_comment where id = in_group_id;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Server group not found',
					'inner_error', format('Server group with id = %s not found', in_group_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено
					'details', null,
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.delete_server_group(
		in_group_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
		begin
			delete from public.server_groups where id = in_group_id;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Server group not found',
					'inner_error', format('Server group with id = %s not found', in_group_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено
					'details', null,
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when foreign_key_violation then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'The server group you are trying to delete is referenced by records in other tables',
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.create_namespace(
		in_number int, 
		in_comment text = null,
		in_exclude_from_ns_matching boolean = false)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
		begin
			insert into public.namespaces (id, number, comment, exclude_from_ns_matching) 
			values (default, in_number, in_comment, in_exclude_from_ns_matching);

			return jsonb_pretty(jsonb_build_object(
				'code', 4300, --УспешноВыполнено
				'details', null,
				'inner_error', null,
				'result', empty_array));
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.update_namespace(
		in_namespace_id int, 
		in_number int, 
		in_comment text = null,
		in_exclude_from_ns_matching boolean = false)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
		begin
			update public.namespaces set number = in_number, comment = in_comment, 
				exclude_from_ns_matching = in_exclude_from_ns_matching where id = in_namespace_id;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Namespace not found',
					'inner_error', format('Namespace with id = %s not found', in_namespace_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено
					'details', null,
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.delete_namespace(
		in_namespace_id int)
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
			empty_array varchar[] = '{}';
			row_count int;
		begin
			delete from public.namespaces where id = in_namespace_id;
			get diagnostics row_count = row_count;

			if row_count = 0 then
				return jsonb_pretty(jsonb_build_object(
					'code', 2204, -- НеНайденоОшибка
					'details', 'Namespace not found',
					'inner_error', format('Namespace with id = %s not found', in_namespace_id),
					'result', empty_array));
			else
				return jsonb_pretty(jsonb_build_object(
					'code', 4300, -- УспешноВыполнено
					'details', null,
					'inner_error', null,
					'result', empty_array));
			end if;
		exception
			when foreign_key_violation then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2200, -- НекорректныйЗапрос
					'details', 'The namespace you are trying to delete is referenced by records in other tables',
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
			when others then 
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', empty_array));
		end;
	$body$;

create or replace function public.get_configuration_statistics()
	returns text
	language 'plpgsql'
	as $body$
		declare
			exception_message text;
			exception_sql_state text;
		begin
			create temp table conf_stats
			on commit drop
			as
			select
			    conf.name as configuration_name,
    			conf.internal_name as configuration_internal_name,
    			conf.vendor as vendor,
    			count(1) as count
			from
    			subscriptions as sub
    		inner join infobases as ib on ib.id = sub.infobase and sub.is_active = true
    		inner join configurations as conf on conf.id = ib.configuration
		group by
			conf.name,
    		conf.internal_name,
    		conf.vendor;

		return jsonb_pretty(jsonb_build_object(
				'code', 4300, -- УспешноеВыполнение
				'details', null,
				'inner_error', null,
				'result', coalesce((select jsonb_agg(conf_stats) from conf_stats), '[]'::jsonb)
			));
		
		exception
			when others then
				get stacked diagnostics exception_message = message_text, exception_sql_state = returned_sqlstate;
				return jsonb_pretty(jsonb_build_object(
					'code', 2130, -- НеизвестнаяОшибкаСерверСУБД
					'details', null,
					'inner_error', format('sql_state = %s; exception_message = %s;', 
						exception_sql_state, exception_message),
					'result', null));
		end;
	$body$;