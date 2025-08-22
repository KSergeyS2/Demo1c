alter table servers
add constraint fk_server_types_to_servers
	foreign key (server_type)
	references server_types (id) on delete restrict;

alter table infobases
add constraint fk_servers_to_infobases
	foreign key (application_server)
	references servers (id) on delete restrict;

alter table infobases
add constraint fk_servers_to_infobases1
	foreign key (database_server)
	references servers (id) on delete restrict;

alter table infobases
add constraint fk_configuration_versions_to_infobases
	foreign key (version)
	references configuration_versions (id) on delete restrict;

alter table infobases
add constraint fk_configurations_to_infobases
	foreign key (configuration)
	references configurations (id) on delete restrict;

alter table infobases
add constraint fk_clients_to_infobases
	foreign key (client)
	references clients (id) on delete restrict;

alter table version_branches
add constraint fk_configurations_to_version_branches
	foreign key (configuration)
	references configurations (id) on delete restrict;

alter table configuration_versions
add constraint fk_version_branches_to_configuration_versions
	foreign key (branch)
	references version_branches (id) on delete restrict;

alter table update_history_task_events
add constraint fk_event_types_to_update_history_task_events
	foreign key (event_type)
	references event_types (id) on delete restrict;

alter table update_history_task_events
add constraint fk_tasks_to_update_history_task_events
	foreign key (task)
	references tasks (id) on delete cascade;

alter table update_history_stage_events
add constraint fk_event_types_to_update_history_stage_events
	foreign key (event_type)
	references event_types (id) on delete restrict;

alter table update_history_stage_events
add constraint fk_update_history_stages_to_update_history_stage_events
	foreign key (stage)
	references update_history_stages (id) on delete cascade;

alter table update_history_step_events
add constraint fk_event_types_to_update_history_step_events
	foreign key (event_type)
	references event_types (id) on delete restrict;

alter table update_history_step_events
add constraint fk_update_history_stages_to_update_history_step_events
	foreign key (stage)
	references update_history_stages (id) on delete cascade;

alter table update_history_step_events
add constraint fk_tasks_to_update_history_step_events
	foreign key (task)
	references tasks (id) on delete cascade;

alter table update_history_errors
add constraint fk_infobases_to_update_history_errors
	foreign key (infobase)
	references infobases (id) on delete cascade;

alter table update_history_errors
add constraint fk_update_history_stages_to_update_history_errors
	foreign key (error_stage)
	references update_history_stages (id) on delete set null;

alter table update_history_errors
add constraint fk_update_history_step_events_to_update_history_errors
	foreign key (error_step)
	references update_history_step_events (id) on delete set null;

alter table update_history_errors
add constraint fk_tasks_to_update_history_errors
	foreign key (task)
	references tasks (id) on delete cascade;

alter table agents
add constraint fk_servers_to_agents
	foreign key (host)
	references servers (id) on delete restrict;

alter table latest_versions_of_configurations
add constraint fk_configurations_to_latest_versions_of_configurations
	foreign key (configuration)
	references configurations (id) on delete restrict;

alter table latest_versions_of_configurations
add constraint fk_configuration_versions_to_latest_versions_of_configurations
	foreign key (version)
	references configuration_versions (id) on delete restrict;

alter table latest_versions_of_branches
add constraint fk_version_branches_to_latest_versions_of_branches
	foreign key (branch)
	references version_branches (id) on delete restrict;

alter table latest_versions_of_branches
add constraint fk_configuration_versions_to_latest_versions_of_branches
	foreign key (version)
	references configuration_versions (id) on delete restrict;

alter table tasks
add constraint fk_infobases_to_tasks
	foreign key (infobase)
	references infobases (id) on delete cascade;

alter table tasks
add constraint fk_agents_to_tasks
	foreign key (agent)
	references agents (id) on delete restrict;

alter table tasks
add constraint fk_servers_to_tasks
	foreign key (application_server)
	references servers (id) on delete restrict;

alter table tasks
add constraint fk_servers_to_tasks1
	foreign key (database_server)
	references servers (id) on delete restrict;

alter table tasks
add constraint fk_servers_to_tasks2
	foreign key (agent_host)
	references servers (id) on delete restrict;

alter table update_history_stages
add constraint fk_tasks_to_update_history_stages
	foreign key (task)
	references tasks (id) on delete cascade;

alter table subscriptions
add constraint fk_clients_to_subscriptions
	foreign key (client)
	references clients (id) on delete restrict;

alter table subscriptions
add constraint fk_infobases_to_subscriptions
	foreign key (infobase)
	references infobases (id) on delete cascade;

alter table user_activity
add constraint fk_infobases_to_user_activity
	foreign key (infobase)
	references infobases (id) on delete cascade;

alter table tasks_in_progress
add constraint fk_tasks_to_tasks_in_progress
	foreign key (id)
	references tasks (id) on delete restrict;

alter table heartbeat
add constraint fk_tasks_in_progress_to_heartbeat
	foreign key (task)
	references tasks_in_progress (id) on delete cascade;

alter table tasks_in_progress
add constraint fk_infobases_to_tasks_in_progress
	foreign key (infobase)
	references infobases (id) on delete cascade;

alter table servers
add constraint fk_servers_to_servers
	foreign key (owner)
	references servers (id) on delete restrict;

alter table server_groups
add constraint fk_server_types_to_server_groups
	foreign key (group_type)
	references server_types (id) on delete restrict;

alter table server_groups
add constraint fk_namespaces_to_server_groups
	foreign key (namespace)
	references namespaces (id) on delete restrict;

alter table server_groups
add constraint fk_agent_groups_to_server_groups
	foreign key (agent_group)
	references agent_groups (id) on delete restrict;

alter table agents
add constraint fk_agent_groups_to_agents
	foreign key (agent_group)
	references agent_groups (id) on delete restrict;

alter table servers
add constraint fk_server_groups_to_servers
	foreign key (server_group)
	references server_groups (id) on delete restrict;

create or replace function check_application_db_servers_require_group_trigger()
	returns trigger
	language 'plpgsql'
	as $body$
		declare
			app_server_type_id int;
			db_server_type_id int;
		begin
			select id into app_server_type_id from server_types where name = 'application_server';
			select id into db_server_type_id from server_types where name = 'database_server';
			
			if new.server_type in (app_server_type_id, db_server_type_id) and new.server_group is null then
				raise exception 'Server constraint violation: Application servers and database servers must have ' 	
					'server_group assigned'
					using errcode = '23514'; -- check_violation
			end if;
			
			return new;
		end;
	$body$;

create trigger trg_check_application_db_servers_require_group
	before insert or update on servers
	for each row
	execute function check_application_db_servers_require_group_trigger();

create or replace function check_server_type_equals_server_group_type_trigger()
	returns trigger
	language 'plpgsql'
	as $body$
		declare
			expected_group_type int;
		begin
			if new.server_group is null then
				return new;
			end if;
			
			select group_type into expected_group_type 
			from server_groups 
			where id = new.server_group;
			
			if new.server_type <> expected_group_type then
				raise exception 'Server group constraint violation: Server type (%) does not match server group type (%)', 
					new.server_type, expected_group_type
					using errcode = '23514'; -- check_violation
			end if;
			
			return new;
		end;
	$body$;

create trigger trg_check_server_type_equals_server_group_type
	before insert or update on servers
	for each row
	execute function check_server_type_equals_server_group_type_trigger();

create or replace function check_application_server_groups_require_agent_group_trigger()
	returns trigger
	language 'plpgsql'
	as $body$
		declare
			app_server_type_id int;
		begin
			select id into app_server_type_id from server_types where name = 'application_server';
			
			if new.group_type = app_server_type_id and new.agent_group is null then
				raise exception 'Server group constraint violation: Application server groups must have '
					'agent_group assigned'
					using errcode = '23514'; -- check_violation
			end if;
			
			return new;
		end;
	$body$;

create trigger trg_check_application_server_groups_require_agent_group
	before insert or update on server_groups
	for each row
	execute function check_application_server_groups_require_agent_group_trigger();